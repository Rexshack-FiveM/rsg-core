local F = RSGCore.Functions
local playerData = {}
local pending, nextId = {}, 0

function F.GetPlayerData() return playerData end

function F.TriggerCallback(name, cb, ...)
    nextId = nextId + 1
    pending[nextId] = cb
    TriggerServerEvent('rsg-core:server:callback', name, nextId, ...)
end

function F.Notify(message, kind)
    BeginTextCommandThefeedPost('STRING')
    local colour = kind == 'error' and '~r~' or kind == 'success' and '~g~' or ''
    AddTextComponentSubstringPlayerName(colour .. tostring(message))
    EndTextCommandThefeedPostTicker(false, false)
end

RegisterNetEvent('rsg-core:client:callback', function(id, ...)
    local cb = pending[id]
    pending[id] = nil
    if cb then cb(...) end
end)

RegisterNetEvent('rsg-core:client:notify', F.Notify)
RegisterNetEvent('rsg-core:client:playerData', function(data) playerData = data end)
RegisterNetEvent('rsg-core:client:playerUnloaded', function() playerData = {} end)
