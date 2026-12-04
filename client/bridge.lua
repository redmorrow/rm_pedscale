-- RM Ped Scale | Author: https://redmorrow.com/
-- (c) 2026 RedMorrow. All rights reserved.

local Settings = RMScale.Settings
local Adapter = {}
RMScale.Adapter = Adapter

local function running(res)
    local state = GetResourceState(res)
    return state == 'started' or state == 'starting'
end

local function pick()
    local forced = Settings.Framework
    if forced and forced ~= 'auto' then return forced end
    if running('vorp_core') then return 'vorp' end
    if running('rsg-core') then return 'rsg' end
    if running('redem_roleplay') then return 'redemrp' end
    return 'standalone'
end

Adapter.name = pick()

local function panelToast(message, kind)
    SendNUIMessage({ action = 'toast', data = { text = message, kind = kind or 'info' } })
end

local senders = {
    vorp = function(message)
        TriggerEvent('vorp:TipRight', message, 4000)
    end,
    rsg = function(message, kind)
        if running('ox_lib') then
            TriggerEvent('ox_lib:notify', {
                title       = RMScale.Say('ui.title'),
                description = message,
                type        = kind == 'info' and 'inform' or kind,
                duration    = 4000,
            })
        else
            TriggerEvent('RSGCore:Notify', message, kind == 'error' and 'error' or 'primary', 4000)
        end
    end,
    redemrp = function(message)
        TriggerEvent('redem_roleplay:Tip', message, 4000)
    end,
    ui = panelToast,
    custom = function(message, kind)
        if type(Settings.CustomNotify) == 'function' then
            Settings.CustomNotify(message, kind)
        else
            panelToast(message, kind)
        end
    end,
}

-- kind: 'success' | 'error' | 'info'
function Adapter.notify(message, kind)
    local mode = Settings.Notify or 'auto'
    if mode == 'auto' then
        mode = senders[Adapter.name] and Adapter.name or 'ui'
    end
    local send = senders[mode] or panelToast
    send(message, kind or 'info')
end

-- Server sends phrase keys; the client's locale does the wording
RegisterNetEvent('rm_pedscale:cl:notify', function(key, kind, args)
    Adapter.notify(RMScale.Say(key, table.unpack(args or {})), kind)
end)
