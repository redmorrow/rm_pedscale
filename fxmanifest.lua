-- RM Ped Scale | Author: https://redmorrow.com/
-- (c) 2026 RedMorrow. All rights reserved.

fx_version 'cerulean'
game 'rdr3'
rdr3_warning 'I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships.'

name 'rm_pedscale'
author 'https://redmorrow.com/'
description 'RM Ped Scale - character height fitting for RedM (VORP / RSG / RedEM:RP / standalone)'
version '1.0.0'
lua54 'yes'

shared_scripts {
    'config.lua',
    'shared/core.lua',
    'locales/*.lua',
}

client_scripts {
    'client/bridge.lua',
    'client/apply.lua',
    'client/fitting.lua',
    'client/posts.lua',
    'client/boot.lua',
}

server_scripts {
    'server/bridge.lua',
    'server/ledger.lua',
    'server/boot.lua',
}

ui_page 'web/dist/index.html'

files {
    'web/dist/index.html',
    'web/dist/assets/*.js',
    'web/dist/assets/*.css',
    'web/dist/assets/*.png',
    'web/dist/assets/*.ttf',
    'web/dist/assets/*.mp3',
}
