fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'rsg-core'
author 'RexShack'
description 'RSG Framework core for FiveM'
version '0.1.0'

shared_scripts {
    'shared/locale.lua',
    'locales/*.lua',
    'config.lua',
    'shared/items.lua',
    'shared/jobs.lua',
    'shared/main.lua',
}
client_scripts { 'client/main.lua' }
server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/database.lua',
    'server/main.lua',
    'server/player.lua',
    'server/commands.lua',
}
files { 'shared/locale.lua' }
dependency 'oxmysql'
