-- RM Ped Scale | Author: https://redmorrow.com/
-- (c) 2026 RedMorrow. All rights reserved.

-- Framework adapter: characterKey, job, inGroup, cash, charge, skinScale, isMale

local Settings = RMScale.Settings
local Adapter = {}
RMScale.Adapter = Adapter

local CORE_RESOURCE = {
    vorp    = 'vorp_core',
    rsg     = 'rsg-core',
    redemrp = 'redem_roleplay',
}

local function running(res)
    local state = GetResourceState(res)
    return state == 'started' or state == 'starting'
end

local function pick()
    local forced = Settings.Framework
    if forced and forced ~= 'auto' then return forced end
    for _, name in ipairs({ 'vorp', 'rsg', 'redemrp' }) do
        if running(CORE_RESOURCE[name]) then return name end
    end
    return 'standalone'
end

Adapter.name = pick()

-- Core objects are fetched lazily (the core may restart after us)
local cores = {}
local function core(name)
    if cores[name] then return cores[name] end
    local ok, obj = pcall(function()
        if name == 'vorp' then return exports.vorp_core:GetCore() end
        if name == 'rsg' then return exports['rsg-core']:GetCoreObject() end
        if name == 'redemrp' then return exports['redem_roleplay']:RedEM() end
    end)
    if ok and obj then cores[name] = obj end
    return cores[name]
end

AddEventHandler('onResourceStart', function(res)
    for name, coreRes in pairs(CORE_RESOURCE) do
        if res == coreRes then cores[name] = nil end
    end
end)

-- Per-framework handles

local function vorpCharacter(src)
    local c = core('vorp')
    local user = c and c.getUser and c.getUser(src)
    if not user then return nil, nil end
    return user.getUsedCharacter, user
end

local function rsgPlayer(src)
    local c = core('rsg')
    return c and c.Functions and c.Functions.GetPlayer(src) or nil
end

local function redemPlayer(src)
    local c = core('redemrp')
    return c and c.GetPlayer and c.GetPlayer(src) or nil
end

local function license(src)
    local id = GetPlayerIdentifierByType(src, 'license')
    if id then return id end
    for _, v in ipairs(GetPlayerIdentifiers(src) or {}) do
        if v:sub(1, 8) == 'license:' then return v end
    end
    return nil
end

-- Framework queries

function Adapter.characterKey(src)
    local fw = Adapter.name
    local ok, key = pcall(function()
        if fw == 'vorp' then
            local char = vorpCharacter(src)
            local id = char and char.charIdentifier
            if id and tonumber(id) and tonumber(id) > 0 then return 'vorp:' .. id end
            return nil
        elseif fw == 'rsg' then
            local p = rsgPlayer(src)
            local cid = p and p.PlayerData and p.PlayerData.citizenid
            return cid and ('rsg:' .. cid) or nil
        elseif fw == 'redemrp' then
            local p = redemPlayer(src)
            if not p then return nil end
            local ident = p.GetIdentifier and p.GetIdentifier() or p.identifier
            local charid = p.GetActiveCharacter and p.GetActiveCharacter() or p.charid
            if ident and charid then return ('redemrp:%s:%s'):format(ident, charid) end
            return nil
        end
        local lic = license(src)
        return lic and ('standalone:' .. lic) or nil
    end)
    if ok then return key end
    RMScale.warn('characterKey(%s) failed on %s: %s', src, fw, tostring(key))
    return nil
end

function Adapter.job(src)
    local fw = Adapter.name
    local ok, name, grade = pcall(function()
        if fw == 'vorp' then
            local char = vorpCharacter(src)
            if char then return char.job, tonumber(char.jobGrade) or 0 end
        elseif fw == 'rsg' then
            local p = rsgPlayer(src)
            local job = p and p.PlayerData and p.PlayerData.job
            if job then return job.name, tonumber(job.grade and job.grade.level) or 0 end
        elseif fw == 'redemrp' then
            local p = redemPlayer(src)
            if p then
                local j = p.GetJob and p.GetJob() or p.job
                local g = p.GetJobGrade and p.GetJobGrade() or p.jobgrade
                return j, tonumber(g) or 0
            end
        end
        return nil, 0
    end)
    if ok then return name, grade or 0 end
    return nil, 0
end

function Adapter.inGroup(src, set)
    if type(set) ~= 'table' then return false end
    local fw = Adapter.name
    local ok, result = pcall(function()
        if fw == 'vorp' then
            local char, user = vorpCharacter(src)
            local g1 = user and user.getGroup
            local g2 = char and char.group
            return (g1 and set[g1]) or (g2 and set[g2]) or false
        elseif fw == 'rsg' then
            local c = core('rsg')
            if not (c and c.Functions and c.Functions.HasPermission) then return false end
            for perm, allowed in pairs(set) do
                if allowed and c.Functions.HasPermission(src, perm) then return true end
            end
            return false
        elseif fw == 'redemrp' then
            local p = redemPlayer(src)
            local g = p and (p.GetGroup and p.GetGroup() or p.group)
            return g and set[g] or false
        end
        return false
    end)
    return ok and result == true
end

function Adapter.cash(src)
    local fw = Adapter.name
    local ok, amount = pcall(function()
        if fw == 'vorp' then
            local char = vorpCharacter(src)
            return char and tonumber(char.money)
        elseif fw == 'rsg' then
            local p = rsgPlayer(src)
            return p and tonumber(p.Functions.GetMoney('cash'))
        elseif fw == 'redemrp' then
            local p = redemPlayer(src)
            return p and tonumber(p.GetMoney and p.GetMoney() or p.money)
        end
        return nil
    end)
    return ok and amount or nil
end

function Adapter.charge(src, amount)
    if amount <= 0 then return true end
    local fw = Adapter.name
    if fw == 'standalone' then return true end

    local have = Adapter.cash(src)
    if not have or have + 1e-6 < amount then return false end

    local ok, done = pcall(function()
        if fw == 'vorp' then
            local char = vorpCharacter(src)
            char.removeCurrency(0, amount)
            return true
        elseif fw == 'rsg' then
            local p = rsgPlayer(src)
            local res = p.Functions.RemoveMoney('cash', amount, 'rm-pedscale-fitting')
            return res ~= false
        elseif fw == 'redemrp' then
            local p = redemPlayer(src)
            p.RemoveMoney(amount)
            return true
        end
        return false
    end)
    return ok and done == true
end

-- Scale stored in the vorp_character skin (nil off VORP)
function Adapter.skinScale(src)
    if Adapter.name ~= 'vorp' then return nil end
    local ok, scale = pcall(function()
        local char = vorpCharacter(src)
        local skin = char and char.skin
        if type(skin) == 'string' then skin = json.decode(skin) end
        return type(skin) == 'table' and tonumber(skin.Scale) or nil
    end)
    return ok and scale or nil
end

-- Body type for staff command readouts (no IsPedMale on the server)
local FEMALE_MODEL = joaat('mp_female')
function Adapter.isMale(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return true end
    return GetEntityModel(ped) ~= FEMALE_MODEL
end
