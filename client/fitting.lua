-- RM Ped Scale | Author: https://redmorrow.com/
-- (c) 2026 RedMorrow. All rights reserved.

local Settings = RMScale.Settings
local Measure  = RMScale.Measure
local Engine   = RMScale.Engine
local Adapter  = RMScale.Adapter
local yes      = RMScale.yes

local Fitting = {}
RMScale.Fitting = Fitting

local session  = nil
local asking   = false
local unitPref = GetResourceKvpString('unit') or Settings.DefaultUnit or 'imperial'

local function cannotStand(ped)
    return yes(IsEntityDead(ped))
        or yes(IsPedOnMount(ped))
        or yes(IsPedInAnyVehicle(ped, false))
        or yes(IsPedRagdoll(ped))
        or yes(IsPedSwimming(ped))
        or yes(IsPedFalling(ped))
        or yes(IsPedHogtied(ped))
        or yes(IsPedCuffed(ped))
        or yes(IsPedInMeleeCombat(ped))
end

-- Camera

local function lerp(a, b, t) return a + (b - a) * t end
local function lerpVec(a, b, t) return vector3(lerp(a.x, b.x, t), lerp(a.y, b.y, t), lerp(a.z, b.z, t)) end

-- Full-body shot, panned so the ped stays left of the panel
local function desiredShot()
    local ped = PlayerPedId()
    local pos = GetEntityCoords(ped)
    local ground = pos.z - GetEntityHeightAboveGround(ped)
    local tall = Measure.toCm(session.value, session.male) / 100.0

    local fwd = session.forward
    local side = vector3(-fwd.y, fwd.x, 0.0)
    local dist = (Settings.Fitting.distance or 2.9) * math.max(1.0, session.value) * session.zoom
    local pan = side * (dist * 0.24)

    local eye  = vector3(pos.x, pos.y, ground + tall * 0.62) + fwd * dist + pan
    local look = vector3(pos.x, pos.y, ground + tall * 0.50) + pan
    return eye, look, ground, tall, side, pos
end

local function openCamera()
    if not Settings.Fitting.camera then return end
    local eye, look = desiredShot()
    local cam = CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', eye.x, eye.y, eye.z, 0.0, 0.0, 0.0,
        Settings.Fitting.fov or 38.0, false, 0)
    PointCamAtCoord(cam, look.x, look.y, look.z)
    SetCamActive(cam, true)
    RenderScriptCams(true, true, 650, true, true, 0)
    session.cam, session.eye, session.look = cam, eye, look
end

local function closeCamera()
    if not session or not session.cam then return end
    RenderScriptCams(false, true, 500, true, true, 0)
    SetCamActive(session.cam, false)
    DestroyCam(session.cam, false)
    session.cam = nil
end

-- Ruler: project the ped's height to screen for the UI

local lastRuler = 0
local function pushRuler(ground, tall, side, pos)
    if not Settings.Fitting.ruler then return end
    local now = GetGameTimer()
    if now - lastRuler < 33 then return end
    lastRuler = now

    local foot = vector3(pos.x, pos.y, ground) + side * 0.55
    local okB, bx, by = GetScreenCoordFromWorldCoord(foot.x, foot.y, foot.z)
    local okT, tx, ty = GetScreenCoordFromWorldCoord(foot.x, foot.y, foot.z + tall)
    SendNUIMessage({
        action = 'ruler',
        data = { visible = yes(okB) and yes(okT), bx = bx, by = by, tx = tx, ty = ty },
    })
end

-- Session

local function stage(ped)
    ClearPedTasks(ped, true, true)
    TaskStandStill(ped, -1)
    FreezeEntityPosition(ped, true)
end

local function unstage(ped)
    FreezeEntityPosition(ped, false)
    ClearPedTasks(ped, true, true)
end

-- keep = the stature just saved; otherwise the ped returns to what it wore before
local function finish(tellServer, keep)
    if not session then return end
    local ped = PlayerPedId()
    local before = session.saved
    closeCamera()
    session = nil

    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })

    Engine.preview(nil)
    SetPedScale(ped, (keep or (Engine.has() and Engine.mine()) or before) + 0.0)
    unstage(ped)

    if tellServer then TriggerServerEvent('rm_pedscale:sv:leave') end
end

local function tick()
    while session do
        local ped = PlayerPedId()
        if yes(IsEntityDead(ped)) then finish(true) break end

        DisableAllControlActions(0)
        DisableAllControlActions(1)
        DisableAllControlActions(2)
        if Settings.Fitting.hideHud then HideHudAndRadarThisFrame() end

        local eye, look, ground, tall, side, pos = desiredShot()
        if session.cam then
            session.eye  = lerpVec(session.eye, eye, 0.12)
            session.look = lerpVec(session.look, look, 0.12)
            SetCamCoord(session.cam, session.eye.x, session.eye.y, session.eye.z)
            PointCamAtCoord(session.cam, session.look.x, session.look.y, session.look.z)
        end
        pushRuler(ground, tall, side, pos)
        Wait(0)
    end
end

local function presetList()
    local out = {}
    for _, p in ipairs(Settings.Presets or {}) do
        out[#out + 1] = { key = p.key, scale = p.scale, label = RMScale.Say('presets.' .. p.key) }
    end
    return out
end

RegisterNetEvent('rm_pedscale:cl:fit', function(grant)
    asking = false
    if session or type(grant) ~= 'table' then return end

    local ped = PlayerPedId()
    if cannotStand(ped) then
        TriggerServerEvent('rm_pedscale:sv:leave')
        return Adapter.notify(RMScale.Say('notify.not_now'), 'error')
    end

    local male = yes(IsPedMale(ped))
    session = {
        lo = grant.lo, hi = grant.hi, step = grant.step,
        saved = grant.current, value = grant.current,
        staff = grant.staff, fee = grant.fee,
        male = male,
        heading = GetEntityHeading(ped),
        forward = GetEntityForwardVector(ped),
        zoom = 1.0,
        busy = false,
    }

    stage(ped)
    Engine.preview(session.value)
    openCamera()

    SetNuiFocus(true, true)
    SendNUIMessage({
        action = 'open',
        data = {
            lo = grant.lo, hi = grant.hi, step = grant.step,
            saved = grant.current, value = grant.current,
            staff = grant.staff, fee = grant.fee, cooldown = grant.cooldown,
            baseCm = Measure.baseCm(male),
            unit = unitPref,
            ruler = Settings.Fitting.ruler,
            presets = presetList(),
            phrases = RMScale.PhraseBook(),
        },
    })
    CreateThread(tick)
end)

RegisterNetEvent('rm_pedscale:cl:committed', function(ok, scale, key, args)
    if not session then return end
    session.busy = false
    if ok then
        local male = session.male
        finish(false, tonumber(scale))
        if key then
            Adapter.notify(RMScale.Say(key, table.unpack(args or {})), 'info')
        else
            Adapter.notify(RMScale.Say('notify.saved', Measure.describe(scale, male, unitPref)), 'success')
        end
    else
        SendNUIMessage({
            action = 'refused',
            data = { text = RMScale.Say(key or 'notify.denied', table.unpack(args or {})) },
        })
        if key == 'notify.denied' or key == 'notify.no_character' then finish(false) end
    end
end)

-- NUI callbacks

RegisterNUICallback('preview', function(body, cb)
    if session and not session.busy then
        local v = Measure.bound(body and body.value, session.lo, session.hi, session.value)
        session.value = v
        Engine.preview(v)
    end
    cb({ ok = true })
end)

RegisterNUICallback('turn', function(body, cb)
    if session then
        session.heading = (session.heading + (tonumber(body and body.delta) or 0)) % 360.0
        SetEntityHeading(PlayerPedId(), session.heading)
    end
    cb({ ok = true })
end)

RegisterNUICallback('zoom', function(body, cb)
    if session then
        local step = (tonumber(body and body.delta) or 0) * 0.08
        session.zoom = Measure.bound(session.zoom + step, 0.55, 1.4, 1.0)
    end
    cb({ ok = true })
end)

RegisterNUICallback('unit', function(body, cb)
    local unit = body and body.unit
    if unit == 'metric' or unit == 'imperial' then
        unitPref = unit
        SetResourceKvp('unit', unit)
    end
    cb({ ok = true })
end)

RegisterNUICallback('commit', function(body, cb)
    if session and not session.busy then
        local v = Measure.bound(body and body.value, session.lo, session.hi, session.value)
        session.busy = true
        TriggerServerEvent('rm_pedscale:sv:commit', v)
        -- no answer from the server: unlock the save button again
        SetTimeout(8000, function()
            if session and session.busy then
                session.busy = false
                SendNUIMessage({ action = 'refused', data = { text = '' } })
            end
        end)
    end
    cb({ ok = true })
end)

RegisterNUICallback('leave', function(_, cb)
    finish(true)
    cb({ ok = true })
end)

-- API

function Fitting.request(fromPost)
    if session or asking then return end
    if cannotStand(PlayerPedId()) then
        return Adapter.notify(RMScale.Say('notify.not_now'), 'error')
    end
    asking = true
    SetTimeout(6000, function() asking = false end)
    TriggerServerEvent('rm_pedscale:sv:fit', fromPost == true)
end

function Fitting.isOpen()
    return session ~= nil
end

function Fitting.close()
    finish(true)
end

exports('OpenFitting', function() Fitting.request(false) end)
exports('CloseFitting', function() Fitting.close() end)
exports('IsFittingOpen', function() return Fitting.isOpen() end)

AddEventHandler('onResourceStop', function(res)
    if res ~= RMScale.RESOURCE then return end
    if session then
        local ped = PlayerPedId()
        closeCamera()
        session = nil
        SetNuiFocus(false, false)
        unstage(ped)
    end
    Engine.releaseAll()
end)
