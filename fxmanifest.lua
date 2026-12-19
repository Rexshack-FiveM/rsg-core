fx_version 'cerulean'
game 'gta5'
name 'rsg-core'
version '2.5.0'
repository 'https://github.com/Rexshack-FiveM/rsg-core'
description 'RSG core for FiveM for GTA V Enhanced'
shared_scripts { 'shared/config.lua', 'shared/locale.lua' }
client_scripts { 'client/main.lua', 'client/density.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server/webhook.lua', 'server/main.lua', 'server/density.lua', 'server/version.lua' }
files { 'locales/*.json', 'shared/locale.lua', 'shared/callback.lua', 'shared/economy.lua' }
dependency 'oxmysql'
