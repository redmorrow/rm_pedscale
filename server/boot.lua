-- RM Ped Scale | Author: https://redmorrow.com/
-- (c) 2026 RedMorrow. All rights reserved.

-- The server owns every stature: it validates, saves and replicates them.

local Settings = RMScale.Settings
local Measure  = RMScale.Measure
local Adapter  = RMScale.Adapter
local Ledger   = RMScale.Ledger

local worn      = {} -- [src] = stature worn (non-natural only)
local ownerKey  = {} -- [src] = ledger key of the active character
local fittings  = {} -- [src] = open fitting session
local lastAsk   = {} -- [src] = GetGameTimer() of the last fitting request
local lastSaved = {} -- [ledger key] = os.time() of the last saved change

-- Helpers

local function tell(src, key, kind, ...)
    if src == 0 then
        print(('[rm_pedscale] %s'):format(RMScale.Say(key, ...)))
        return
    end
    TriggerClientEvent('rm_pedscale:cl:notify', src, key, kind or 'info', { ... })
end

local function isStaff(src)
    if src == 0 then return true end
    if IsPlayerAceAllowed(src, Settings.StaffAce) then return true end
    return Adapter.inGroup(src, Settings.StaffGroups)
end

local function mayFit(src)
    local access = Settings.Access or {}
    if access.staffBypass ~= false and isStaff(src) then return true end

    local mode = access.mode or 'everyone'
    if mode == 'everyone' then return true end
    if mode == 'ace' then return IsPlayerAceAllowed(src, access.ace or 'rm_pedscale.use') end
    if mode == 'staff' then return isStaff(src) end
    if mode == 'job' then
        local job, grade = Adapter.job(src)
        local need = job and (access.jobs or {})[job]
        return need ~= nil and grade >= need
    end
    return false
end

local function money(n)
    return ('%.2f'):format(n)
end

-- Our stature, else the framework skin height (VORP), else natural
local function wearing(src)
    return worn[src] or Adapter.skinScale(src) or 1.0
end

-- true when the position can't be checked (no OneSync)
local function atPost(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return true end
    local pos = GetEntityCoords(ped)
    if pos.x == 0.0 and pos.y == 0.0 and pos.z == 0.0 then return true end
    local reach = (Settings.Posts.radius or 1.6) + 2.0
    for _, post in ipairs(Settings.Posts.list or {}) do
        if #(pos - post.coords) <= reach then return true end
    end
    return false
end

-- mirror = the owner's client also writes it into the VORP skin
local function publish(src, scale, mirror)
    if scale and Measure.same(scale, 1.0) then scale = nil end
    worn[src] = scale
    TriggerClientEvent('rm_pedscale:cl:stature', -1, src, scale, mirror == true)
end

local function hydrate(src)
    local key = Adapter.characterKey(src)
    if not key then return end
    ownerKey[src] = key

    local entry = Ledger.read(key)
    local scale = entry and Measure.settle(entry.s, true, nil) or nil

    -- only saved statures go into the VORP skin; creator heights stay untouched
    local mirror = false
    if scale and Settings.Integrations.vorpSkinScale and Adapter.name == 'vorp' then
        local skin = Adapter.skinScale(src)
        mirror = skin ~= nil and not Measure.same(skin, scale)
    end

    if scale or worn[src] or mirror then
        publish(src, scale, mirror)
    end
    RMScale.trace('hydrate %s (%s) -> %s', src, key, tostring(scale))
end

local function forget(src)
    fittings[src] = nil
    ownerKey[src] = nil
    lastAsk[src] = nil
    if worn[src] then
        worn[src] = nil
        TriggerClientEvent('rm_pedscale:cl:stature', -1, src, nil, false)
    end
end

-- Character lifecycle

RegisterNetEvent('rm_pedscale:sv:hello', function()
    local src = source
    -- string keys: sparse id tables don't survive msgpack
    local roster = {}
    for id, scale in pairs(worn) do roster[tostring(id)] = scale end
    TriggerClientEvent('rm_pedscale:cl:roster', src, roster)
    hydrate(src)
end)

if Adapter.name == 'vorp' then
    AddEventHandler('vorp:SelectedCharacter', function(src)
        ownerKey[src] = nil
        SetTimeout(500, function() hydrate(src) end)
    end)
elseif Adapter.name == 'rsg' then
    RegisterNetEvent('RSGCore:Server:OnPlayerLoaded', function()
        local src = source
        SetTimeout(500, function() hydrate(src) end)
    end)
    RegisterNetEvent('RSGCore:Server:OnPlayerUnload', function()
        forget(source)
    end)
elseif Adapter.name == 'redemrp' then
    AddEventHandler('redemrp:playerLoaded', function(src)
        SetTimeout(500, function() hydrate(src) end)
    end)
end

AddEventHandler('playerDropped', function()
    forget(source)
end)

-- Fitting

-- Always answer a refusal so the client can retry straight away
local function refuse(src, key)
    TriggerClientEvent('rm_pedscale:cl:fit', src, false)
    return tell(src, key, 'error')
end

RegisterNetEvent('rm_pedscale:sv:fit', function(fromPost)
    local src = source
    local now = GetGameTimer()
    if lastAsk[src] and now - lastAsk[src] < 500 then return end
    lastAsk[src] = now

    local key = Adapter.characterKey(src)
    if not key then return refuse(src, 'notify.no_character') end
    ownerKey[src] = key

    if not mayFit(src) then return refuse(src, 'notify.denied') end

    local staff = isStaff(src)
    if Settings.Posts.enabled and Settings.Posts.required and not staff then
        if not fromPost or not atPost(src) then return refuse(src, 'notify.post_only') end
    end

    local lo, hi = Measure.window(staff)
    local fee = 0
    if Settings.Fee.enabled and Adapter.name ~= 'standalone' and (not staff or Settings.Fee.staffPays) then
        fee = tonumber(Settings.Fee.amount) or 0
    end

    local wait = 0
    if not staff and lastSaved[key] then
        wait = math.max(0, (Settings.Cooldown or 0) - (os.time() - lastSaved[key]))
    end

    fittings[src] = { lo = lo, hi = hi, staff = staff, fee = fee }

    TriggerClientEvent('rm_pedscale:cl:fit', src, {
        lo       = lo,
        hi       = hi,
        step     = Settings.Stature.step,
        current  = Measure.bound(wearing(src), lo, hi, 1.0),
        staff    = staff,
        fee      = fee,
        cooldown = wait,
    })
end)

RegisterNetEvent('rm_pedscale:sv:leave', function()
    fittings[source] = nil
end)

local function answer(src, ok, scale, key, ...)
    TriggerClientEvent('rm_pedscale:cl:committed', src, ok, scale, key, { ... })
end

RegisterNetEvent('rm_pedscale:sv:commit', function(requested)
    local src = source
    local session = fittings[src]
    if not session then return end

    local key = ownerKey[src] or Adapter.characterKey(src)
    if not key then return answer(src, false, nil, 'notify.no_character') end

    -- access may have changed while the fitting was open
    if not mayFit(src) then
        fittings[src] = nil
        return answer(src, false, nil, 'notify.denied')
    end

    local scale = Measure.bound(requested, session.lo, session.hi, nil)
    if not scale then return end
    scale = Measure.bound(Measure.snap(scale), session.lo, session.hi, scale)

    local current = wearing(src)
    if Measure.same(scale, current) then
        fittings[src] = nil
        return answer(src, true, current, 'notify.unchanged')
    end

    if not session.staff and lastSaved[key] then
        local wait = (Settings.Cooldown or 0) - (os.time() - lastSaved[key])
        if wait > 0 then return answer(src, false, nil, 'notify.cooldown', wait) end
    end

    if session.fee > 0 and not Adapter.charge(src, session.fee) then
        return answer(src, false, nil, 'notify.funds', money(session.fee))
    end

    if Measure.same(scale, 1.0) then
        Ledger.erase(key)
    else
        Ledger.write(key, scale, session.staff and 'staff' or 'self')
    end
    lastSaved[key] = os.time()
    fittings[src] = nil

    publish(src, scale, true)
    answer(src, true, scale, nil)
    if session.fee > 0 then tell(src, 'notify.charged', 'info', money(session.fee)) end
    RMScale.trace('commit %s (%s) -> %.3f', src, key, scale)
end)

-- Staff commands

-- "1.05" multiplier, "178" / "178cm" centimetres, "5'10" feet and inches
local function parseStature(text, isMale)
    if not text then return nil end
    text = tostring(text):lower():gsub('%s', '')

    local ft, inch = text:match("^(%d+)'(%d*)")
    if ft then
        local cm = (tonumber(ft) * 12 + (tonumber(inch) or 0)) * 2.54
        return Measure.fromCm(cm, isMale)
    end

    local n = tonumber((text:gsub('cm$', '')))
    if not n or n <= 0 then return nil end
    if n <= 3.0 then return n end
    if n < 30 then return nil end -- neither a multiplier nor a real height
    return Measure.fromCm(n, isMale)
end

local function validTarget(id)
    id = tonumber(id)
    if not id or id <= 0 or not GetPlayerName(id) then return nil end
    return id
end

local function setStature(target, scale, by)
    local key = ownerKey[target] or Adapter.characterKey(target)
    if not key then return false end
    ownerKey[target] = key
    scale = Measure.settle(scale, true, nil)
    if not scale then return false end
    if Measure.same(scale, 1.0) then Ledger.erase(key) else Ledger.write(key, scale, by or 'staff') end
    publish(target, scale, true)
    return true, scale
end

local function clearStature(target)
    local key = ownerKey[target] or Adapter.characterKey(target)
    if key then Ledger.erase(key) end
    publish(target, nil, true)
end

RegisterCommand(Settings.StaffCommands.set, function(src, args)
    if not isStaff(src) then return tell(src, 'notify.no_permission', 'error') end
    local target = validTarget(args[1])
    if not target or not args[2] then
        if not target and args[1] then return tell(src, 'notify.bad_target', 'error') end
        return tell(src, 'notify.usage_set', 'info', Settings.StaffCommands.set)
    end

    local male = Adapter.isMale(target)
    local wanted = parseStature(args[2], male)
    if not wanted then return tell(src, 'notify.usage_set', 'info', Settings.StaffCommands.set) end

    local ok, scale = setStature(target, wanted, 'staff')
    if not ok then return tell(src, 'notify.no_character', 'error') end

    local label = Measure.describe(scale, male, Settings.DefaultUnit)
    tell(src, 'notify.staff_set', 'success', GetPlayerName(target), label)
    if target ~= src then tell(target, 'notify.staff_set_you', 'info', label) end
end, false)

RegisterCommand(Settings.StaffCommands.reset, function(src, args)
    if not isStaff(src) then return tell(src, 'notify.no_permission', 'error') end
    local target = validTarget(args[1])
    if not target then
        if args[1] then return tell(src, 'notify.bad_target', 'error') end
        return tell(src, 'notify.usage_reset', 'info', Settings.StaffCommands.reset)
    end
    clearStature(target)
    tell(src, 'notify.staff_reset', 'success', GetPlayerName(target))
    if target ~= src then tell(target, 'notify.restored', 'info') end
end, false)

RegisterNetEvent('rm_pedscale:sv:postHelper', function()
    local src = source
    if not isStaff(src) then return tell(src, 'notify.no_permission', 'error') end
    TriggerClientEvent('rm_pedscale:cl:postHelper', src)
end)

-- Exports

-- SetStature(src, 1.06) -> true, applied (staff range, saved)
exports('SetStature', function(src, scale)
    src = validTarget(src)
    if not src then return false end
    return setStature(src, tonumber(scale), 'export')
end)

exports('GetStature', function(src)
    return worn[tonumber(src)] or 1.0
end)

exports('GetStatureCm', function(src)
    src = tonumber(src)
    return Measure.toCm(worn[src] or 1.0, Adapter.isMale(src))
end)

exports('ClearStature', function(src)
    src = validTarget(src)
    if src then clearStature(src) end
end)

CreateThread(function()
    local lo, hi = Measure.window(false)
    print(('^2[rm_pedscale]^7 ready - framework ^3%s^7, player range ^3%.2f-%.2f^7, %d characters in the ledger')
        :format(Adapter.name, lo, hi, Ledger.count()))
end)
