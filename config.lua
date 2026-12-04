-- RM Ped Scale | Author: https://redmorrow.com/
-- (c) 2026 RedMorrow. All rights reserved.

RMScale = RMScale or {}
local Settings = {}
RMScale.Settings = Settings

-- General

Settings.Framework = 'auto'     -- 'auto' | 'vorp' | 'rsg' | 'redemrp' | 'standalone'
Settings.Language  = 'en'       -- en | es | fr | de | pt  (locales/<code>.lua)
Settings.Debug     = false      -- extra console prints

-- Stature (SetPedScale multiplier, 1.00 = default; clamped server-side)

Settings.Stature = {
    min  = 0.88,        -- player minimum
    max  = 1.12,        -- player maximum
    step = 0.005,       -- tape step

    staffMin = 0.30,    -- staff range (fitting and staff commands)
    staffMax = 2.50,

    -- height shown for 1.00, display only
    baseCm = { male = 180, female = 170 },
}

-- 'imperial' (ft/in) or 'metric' (cm); players can switch in the fitting
Settings.DefaultUnit = 'imperial'

-- Preset buttons: label = locales presets.<key>, scale clamped to the player range
Settings.Presets = {
    { key = 'slight',   scale = 0.92 },
    { key = 'modest',   scale = 0.96 },
    { key = 'natural',  scale = 1.00 },
    { key = 'rangy',    scale = 1.04 },
    { key = 'lanky',    scale = 1.08 },
    { key = 'towering', scale = 1.12 },
}

-- Access

Settings.Access = {
    mode = 'everyone',          -- 'everyone' | 'ace' | 'job' | 'staff'
    ace  = 'rm_pedscale.use',   -- mode 'ace'
    jobs = {                    -- mode 'job': job name = minimum grade
        -- tailor = 0,
    },
    staffBypass = true,         -- staff can always open the fitting
}

-- Staff: wider range, staff commands, no fee or cooldown
--   add_ace group.admin rm_pedscale.staff allow
Settings.StaffAce = 'rm_pedscale.staff'

-- Framework groups / permissions that count as staff
Settings.StaffGroups = {
    admin      = true,
    superadmin = true,
    god        = true,
}

-- Commands

Settings.Command = {
    enabled = true,
    name    = 'pedscale',
}

-- /scaleset <id> <1.05 | 178 | 5'10>   /scalereset <id>   /scalepost
Settings.StaffCommands = {
    set   = 'scaleset',
    reset = 'scalereset',
    post  = 'scalepost',
}

-- Tailor posts (blip + hold prompt). Off by default because clothing stores
-- often have their own prompt on the same spot; /scalepost prints a new spot.
Settings.Posts = {
    enabled  = false,
    required = false,           -- true = players can only use a post
    radius   = 1.6,             -- metres
    key      = 0xCEFD9220,      -- E
    holdMs   = 700,

    blip = {
        enabled = true,
        sprite  = 1195729388,   -- blip_shop_tailor
        scale   = 0.2,
    },

    list = {
        { id = 'valentine',  coords = vector3(-326.10,   774.48,  117.46) },
        { id = 'blackwater', coords = vector3(-761.61, -1291.98,   43.85) },
        { id = 'rhodes',     coords = vector3(1324.66, -1291.59,   77.08) },
        { id = 'saintdenis', coords = vector3(2552.40, -1165.22,   53.73) },
        { id = 'strawberry', coords = vector3(-1791.07, -392.71,  160.29) },
        { id = 'tumbleweed', coords = vector3(-5483.24, -2933.42,  -0.35) },
    },
}

-- Fee & cooldown

Settings.Fee = {                -- cash per new stature (ignored on standalone)
    enabled   = false,
    amount    = 5.00,
    staffPays = false,
}

Settings.Cooldown = 60          -- seconds between saves (staff exempt)

-- Fitting view

Settings.Fitting = {
    camera   = true,            -- full-body camera
    fov      = 38.0,
    distance = 2.9,             -- metres from the ped
    ruler    = true,            -- on-screen ruler
    hideHud  = true,            -- hide HUD while measuring
}

-- Notifications: 'auto' | 'ui' | 'vorp' | 'rsg' | 'redemrp' | 'custom'
Settings.Notify = 'auto'

-- Used when Notify = 'custom'. kind: 'success' | 'error' | 'info'
Settings.CustomNotify = function(message, kind)
    -- TriggerEvent('your_notify:show', message, kind)
end

-- Integrations

Settings.Integrations = {
    vorpSkinScale = true,       -- also save into the vorp_character skin (keep on with VORP)
}

Settings.Sync = {
    interval = 200,             -- ms between re-applying other players' statures
}
