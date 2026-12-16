fx_version 'cerulean'
game 'gta5'
name 'rsg-core'
version '2.0.0'
description 'RSG core for FiveM for GTA V Enhanced'
shared_scripts { 'shared/config.lua', 'shared/locale.lua', 'shared/callback.lua' }
client_script 'client/main.lua'
server_scripts { '@oxmysql/lib/MySQL.lua', 'server/main.lua' }
files { 'locales/*.json', 'shared/locale.lua', 'shared/callback.lua' }
dependency 'oxmysql'
