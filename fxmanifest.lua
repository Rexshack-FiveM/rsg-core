fx_version 'cerulean'
game 'gta5'
name 'rsg-core'
version '2.29.1'
repository 'https://github.com/Rexshack-FiveM/rsg-core'
description 'RSG core for FiveM for GTA V Enhanced'
shared_scripts { 'shared/config.lua', 'shared/locale.lua', 'shared/callback.lua', 'shared/notify.lua' }
client_scripts { 'client/notify.lua', 'client/deathcam.lua', 'client/cinematic.lua', 'client/main.lua', 'client/density.lua', 'client/pvp.lua', 'client/jobs.lua', 'client/flip.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server/webhook.lua', 'server/deaths.lua', 'server/main.lua', 'server/notify.lua', 'server/jobs.lua', 'server/offline.lua', 'server/density.lua', 'server/pvp.lua', 'server/flip.lua', 'server/version.lua' }
ui_page 'html/index.html'
files { 'html/*', 'locales/*.json', 'shared/locale.lua', 'shared/callback.lua', 'shared/economy.lua' }
dependency 'oxmysql'
