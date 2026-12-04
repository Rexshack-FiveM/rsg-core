local Players = {}
local Callbacks = {}
local Useable = {}
RSGPlayers = Players

local F = RSGCore.Functions

function F.GetLicense(src)
    return GetPlayerIdentifierByType(src, 'license')
end

function F.GetPlayer(src) return Players[tonumber(src)] end

function F.GetPlayers()
    local list = {}
    for src in pairs(Players) do list[#list + 1] = src end
    return list
end

function F.GetPlayerByCitizenId(citizenid)
    for _, player in pairs(Players) do
        if player.PlayerData.citizenid == citizenid then return player end
    end
end

function F.Notify(src, message, kind)
    TriggerClientEvent('rsg-core:client:notify', src, message, kind)
end

function F.CreateCallback(name, handler) Callbacks[name] = handler end

RegisterNetEvent('rsg-core:server:callback', function(name, id, ...)
    local src = source
    local handler = Callbacks[name]
    if not handler or type(id) ~= 'number' then return end
    handler(src, function(...)
        TriggerClientEvent('rsg-core:client:callback', src, id, ...)
    end, ...)
end)

function F.CreateUseableItem(name, handler) Useable[name] = handler end

function F.UseItem(src, item)
    local handler = Useable[item.name]
    if not handler then return false end
    handler(src, item)
    return true
end

function F.HasPermission(src)
    return src == 0 or IsPlayerAceAllowed(src, 'rsg.admin')
end
