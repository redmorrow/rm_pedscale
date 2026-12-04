-- RM Ped Scale | Author: https://redmorrow.com/
-- (c) 2026 RedMorrow. All rights reserved.

-- SetPedScale is local to each client and can be reset by the game or other
-- scripts, so every client keeps the server roster and re-applies it.

local Settings = RMScale.Settings
local Measure  = RMScale.Measure

local Engine = {}
RMScale.Engine = Engine

local roster     = {}   -- [server id] = stature (natural statures are absent)
local fitting    = nil  -- previewed stature while the fitting is open
local canRead    = type(GetPedScale) == 'function'
local myServerId = GetPlayerServerId(PlayerId())

local function wear(ped, scale)
    if canRead then
        local now = GetPedScale(ped)
        if now and math.abs(now - scale) < 0.0005 then return end
    end
    SetPedScale(ped, scale + 0.0)
end

local function pedOfServerId(sid)
    if sid == myServerId then return PlayerPedId() end
    local player = GetPlayerFromServerId(sid)
    if player == -1 then return 0 end
    return GetPlayerPed(player)
end

local function release(sid)
    local ped = pedOfServerId(sid)
    if ped ~= 0 and RMScale.yes(DoesEntityExist(ped)) then SetPedScale(ped, 1.0) end
end

-- VORP skin mirror: vorp_character re-applies its skin Scale every second, so a
-- saved stature is written there too. Sent only once fully in session, because
-- vorp_character saves the whole skin and outfit on this event.

local mirrorQueued = nil

local function mirrorReady()
    if RMScale.Adapter.name ~= 'vorp' then return false end
    if not Settings.Integrations.vorpSkinScale then return false end
    return GetResourceState('vorp_character') == 'started'
end

local function mirror(scale)
    if not mirrorReady() then return end
    local first = mirrorQueued == nil
    mirrorQueued = scale or 1.0
    if not first then return end -- already waiting, the latest value is sent

    CreateThread(function()
        local deadline = GetGameTimer() + 120000
        while not LocalPlayer.state.IsInSession and GetGameTimer() < deadline do Wait(1000) end
        if not LocalPlayer.state.IsInSession then mirrorQueued = nil return end
        while RMScale.yes(IsScreenFadedOut()) or RMScale.yes(IsLoadingScreenVisible()) do Wait(500) end
        Wait(3000) -- let vorp_character finish dressing the ped
        local value = mirrorQueued
        mirrorQueued = nil
        TriggerEvent('vorpcharacter:savenew', nil, { Scale = value })
        RMScale.trace('mirrored stature %.3f into vorp skin', value)
    end)
end

-- Roster events

RegisterNetEvent('rm_pedscale:cl:roster', function(list)
    for sid in pairs(roster) do
        if sid ~= myServerId then release(sid) end
    end
    roster = {}
    for sid, scale in pairs(list or {}) do
        sid = tonumber(sid)
        if sid and tonumber(scale) then roster[sid] = tonumber(scale) end
    end
end)

RegisterNetEvent('rm_pedscale:cl:stature', function(sid, scale, mirrorIt)
    sid = tonumber(sid)
    if not sid then return end
    scale = tonumber(scale)

    local had = roster[sid]
    roster[sid] = scale
    if not scale and had then release(sid) end

    if sid == myServerId then
        if mirrorIt then mirror(scale) end
        TriggerEvent('rm_pedscale:statureChanged', scale or 1.0)
    end
end)

-- Engine API

function Engine.of(sid)
    return roster[tonumber(sid)] or 1.0
end

function Engine.mine()
    return roster[myServerId] or 1.0
end

function Engine.has()
    return roster[myServerId] ~= nil
end

function Engine.preview(scale)
    fitting = scale and (scale + 0.0) or nil
    if fitting then wear(PlayerPedId(), fitting) end
end

function Engine.releaseAll()
    for sid in pairs(roster) do release(sid) end
    if fitting then SetPedScale(PlayerPedId(), 1.0) end
end

-- Loops

-- Own ped every frame. A pending VORP skin write is held too, otherwise
-- vorp_character shows the old height until the write goes out.
CreateThread(function()
    while true do
        local target = fitting or roster[myServerId] or mirrorQueued
        if target then
            local ped = PlayerPedId()
            if ped ~= 0 then wear(ped, target) end
            Wait(0)
        else
            Wait(250)
        end
    end
end)

-- Other players on an interval
CreateThread(function()
    while true do
        local interval = math.max(50, tonumber(Settings.Sync.interval) or 200)
        if next(roster) then
            for _, player in ipairs(GetActivePlayers()) do
                local sid = GetPlayerServerId(player)
                local scale = sid ~= myServerId and roster[sid]
                if scale then
                    local ped = GetPlayerPed(player)
                    if ped ~= 0 and RMScale.yes(DoesEntityExist(ped)) then wear(ped, scale) end
                end
            end
        end
        Wait(interval)
    end
end)

-- Exports

exports('GetStature', function(sid)
    return Engine.of(sid or myServerId)
end)

exports('GetStatureCm', function(sid)
    sid = sid or myServerId
    local ped = pedOfServerId(sid)
    local male = ped == 0 or RMScale.yes(IsPedMale(ped))
    return Measure.toCm(Engine.of(sid), male)
end)
