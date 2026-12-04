-- RM Ped Scale | Author: https://redmorrow.com/
-- (c) 2026 RedMorrow. All rights reserved.

local Settings = RMScale.Settings
local Posts = Settings.Posts or {}

-- Blip natives by hash (no stable Lua names on every client build)
local BLIP_ADD_FOR_COORDS = 0x554D9D53F696D002
local SET_BLIP_SPRITE     = 0x74F74D3207ED525C
local SET_BLIP_SCALE      = 0xD38744167B2FA257
local SET_BLIP_NAME       = 0x9CB1A1623062F402
local BLIP_STYLE          = 1664425300

local prompt, groupId
local blips = {}

local function label(text)
    return CreateVarString(10, 'LITERAL_STRING', text)
end

local function buildPrompt()
    groupId = GetRandomIntInRange(0, 0xFFFFFF)
    prompt = PromptRegisterBegin()
    PromptSetControlAction(prompt, Posts.key or 0xCEFD9220)
    PromptSetText(prompt, label(RMScale.Say('posts.prompt')))
    PromptSetEnabled(prompt, true)
    PromptSetVisible(prompt, true)
    PromptSetHoldMode(prompt, Posts.holdMs or 700)
    PromptSetGroup(prompt, groupId, 0)
    PromptRegisterEnd(prompt)
end

local function buildBlips()
    local b = Posts.blip or {}
    if b.enabled == false then return end
    for _, post in ipairs(Posts.list or {}) do
        local c = post.coords
        local blip = Citizen.InvokeNative(BLIP_ADD_FOR_COORDS, BLIP_STYLE, c.x, c.y, c.z)
        Citizen.InvokeNative(SET_BLIP_SPRITE, blip, b.sprite or 1195729388, true)
        Citizen.InvokeNative(SET_BLIP_SCALE, blip, b.scale or 0.2)
        Citizen.InvokeNative(SET_BLIP_NAME, blip, label(post.label or RMScale.Say('posts.blip')))
        blips[#blips + 1] = blip
    end
    RMScale.trace('placed %d tailor post blip(s)', #blips)
end

local function nearestPost(pos)
    local best, bestDist = nil, (Posts.radius or 1.6)
    for _, post in ipairs(Posts.list or {}) do
        local d = #(pos - post.coords)
        if d <= bestDist then best, bestDist = post, d end
    end
    return best
end

-- Slow check far away, per-frame prompt only at a post
local function watch()
    local reach = (Posts.radius or 1.6) + 25.0
    while true do
        local pos = GetEntityCoords(PlayerPedId())
        local nearAny = false
        for _, post in ipairs(Posts.list or {}) do
            if #(pos - post.coords) < reach then nearAny = true break end
        end

        if not nearAny or RMScale.Fitting.isOpen() then
            Wait(1000)
        elseif nearestPost(pos) then
            PromptSetActiveGroupThisFrame(groupId, label(RMScale.Say('posts.group')), 0, 0, 0, 0)
            if RMScale.yes(PromptHasHoldModeCompleted(prompt)) then
                RMScale.Fitting.request(true)
                Wait(1500)
            end
            Wait(0)
        else
            Wait(250)
        end
    end
end

CreateThread(function()
    if not Posts.enabled or not Posts.list or #Posts.list == 0 then return end
    buildPrompt()
    buildBlips()
    watch()
end)

-- /scalepost: print a post entry for the current spot
RegisterNetEvent('rm_pedscale:cl:postHelper', function()
    local pos = GetEntityCoords(PlayerPedId())
    local line = ("{ id = 'my_post', coords = vector3(%.2f, %.2f, %.2f) },"):format(pos.x, pos.y, pos.z)
    print('^3[rm_pedscale]^7 paste into Settings.Posts.list:')
    print(line)
    RMScale.Adapter.notify(RMScale.Say('notify.post_printed'), 'info')
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= RMScale.RESOURCE then return end
    if prompt then PromptDelete(prompt) end
    for _, blip in ipairs(blips) do
        RemoveBlip(blip)
    end
end)
