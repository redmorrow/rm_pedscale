-- RM Ped Scale | Author: https://redmorrow.com/
-- (c) 2026 RedMorrow. All rights reserved.

local Settings = RMScale.Settings
local Adapter  = RMScale.Adapter

-- Ask the server for the roster and our own stature (on start and character load)

local lastHello = 0
local function hello()
    local now = GetGameTimer()
    if now - lastHello < 1500 then return end
    lastHello = now
    TriggerServerEvent('rm_pedscale:sv:hello')
end

CreateThread(function()
    while not RMScale.yes(NetworkIsSessionStarted()) do Wait(500) end
    Wait(1000)
    hello()
end)

if Adapter.name == 'vorp' then
    RegisterNetEvent('vorp:SelectedCharacter', function() SetTimeout(1500, hello) end)
elseif Adapter.name == 'rsg' then
    RegisterNetEvent('RSGCore:Client:OnPlayerLoaded', function() SetTimeout(1500, hello) end)
elseif Adapter.name == 'redemrp' then
    RegisterNetEvent('redemrp:receivePlayerData', function() SetTimeout(1500, hello) end)
else
    AddEventHandler('playerSpawned', function() SetTimeout(1000, hello) end)
end

-- Commands

if Settings.Command.enabled then
    RegisterCommand(Settings.Command.name, function()
        RMScale.Fitting.request(false)
    end, false)
end

RegisterCommand(Settings.StaffCommands.post, function()
    TriggerServerEvent('rm_pedscale:sv:postHelper')
end, false)

CreateThread(function()
    Wait(2000)
    local function hint(name, help, params)
        TriggerEvent('chat:addSuggestion', '/' .. name, help, params or {})
    end
    if Settings.Command.enabled then
        hint(Settings.Command.name, RMScale.Say('ui.title'))
    end
    hint(Settings.StaffCommands.set, 'Staff: set a stature', {
        { name = 'id', help = 'server id' },
        { name = 'value', help = '1.05  |  178  |  5\'10' },
    })
    hint(Settings.StaffCommands.reset, 'Staff: back to as born', { { name = 'id', help = 'server id' } })
    hint(Settings.StaffCommands.post, 'Staff: print a tailor post entry for this spot')
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= RMScale.RESOURCE then return end
    for _, name in ipairs({ Settings.Command.name, Settings.StaffCommands.set,
                            Settings.StaffCommands.reset, Settings.StaffCommands.post }) do
        TriggerEvent('chat:removeSuggestion', '/' .. name)
    end
end)
