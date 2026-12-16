local PlayerData = nil

exports('GetPlayerData', function() return PlayerData end)

local function notify(msg)
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandThefeedPostTicker(false, false)
end
exports('Notify', notify)
RegisterNetEvent('rsg-core:client:notify', notify)

RegisterNetEvent('rsg-core:client:playerData', function(data)
    local first = PlayerData == nil
    PlayerData = data
    TriggerEvent('rsg-core:client:dataChanged', data)
    if first then TriggerEvent('rsg-core:client:playerLoaded', data) end
end)

CreateThread(function()
    while true do
        Wait(500)
        if PlayerData and IsEntityDead(PlayerPedId()) then
            notify(L('respawning', Config.RespawnSeconds))
            Wait(Config.RespawnSeconds * 1000)
            local h = Config.Hospital
            NetworkResurrectLocalPlayer(h.x, h.y, h.z, h.w, 0, false)
            ClearPedBloodDamage(PlayerPedId())
        end
    end
end)
