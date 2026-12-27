-- Pushing a flipped car back onto its wheels (client/flip.lua). The server checks the player and the car, and then lets the game that
-- controls the car turn it over, so it also works when that is another player's.
local F = Config.Flip
if not F or not F.Enabled then return end
local NOT = { bike = true, boat = true, heli = true, plane = true, submarine = true, train = true }
local pushing, rested = {}, {} -- by player: { net, at }; by network id: when the car may be pushed again

local function fail(err) return { ok = false, err = err } end

-- The car, or nil and why not.
local function check(src, net)
    if math.type(net) ~= 'integer' or net < 1 then return nil, 'err_generic' end
    if exports['rsg-core']:IsDead(src) ~= false or Player(src).state.rsg_cuffed then return nil, 'flip_not_now' end
    local ped, veh = GetPlayerPed(src), NetworkGetEntityFromNetworkId(net)
    if ped == 0 or not veh or veh == 0 or not DoesEntityExist(veh) or GetEntityType(veh) ~= 2 or NOT[GetVehicleType(veh)] then return nil, 'err_generic' end
    if GetVehiclePedIsIn(ped, false) ~= 0 then return nil, 'flip_not_now' end
    if GetPlayerRoutingBucket(src) ~= GetEntityRoutingBucket(veh) or #(GetEntityCoords(ped) - GetEntityCoords(veh)) > F.ServerDistance then return nil, 'flip_far' end
    local rot = GetEntityRotation(veh)
    -- How far the roof still points up: 1 is level, 0 is on its side, -1 is upside down. Some room, as the server sees it a little later.
    if math.cos(math.rad(rot.x)) * math.cos(math.rad(rot.y)) > math.cos(math.rad(F.Angle - 10)) then return nil, 'flip_upright' end
    if #GetEntityVelocity(veh) > F.MaxSpeed + 1.0 then return nil, 'flip_moving' end
    if (rested[net] or 0) > GetGameTimer() then return nil, 'flip_wait' end
    return veh
end

Callback.register('flipStart', function(src, net)
    local veh, err = check(src, net)
    if not veh then return fail(err) end
    pushing[src] = { net = net, at = GetGameTimer() }
    return { ok = true }
end)

Callback.register('flipDone', function(src, net)
    local p = pushing[src]
    pushing[src] = nil
    if not p or p.net ~= net or GetGameTimer() - p.at < F.Seconds * 1000 - 500 then return fail('err_generic') end
    local veh, err = check(src, net)
    if not veh then return fail(err) end
    local now = GetGameTimer()
    for id, at in pairs(rested) do if at < now then rested[id] = nil end end
    rested[net] = now + F.Cooldown * 1000
    local owner = NetworkGetEntityOwner(veh)
    TriggerClientEvent('rsg-core:client:flip', owner and owner > 0 and owner or src, net)
    if F.Log then
        exports['rsg-core']:Log('core', 'flip', { src = src, title = 'Flipped car put back on its wheels', level = 'info',
            fields = { { name = 'Plate', value = GetVehicleNumberPlateText(veh) or '?' } } })
    end
    return { ok = true }
end)

AddEventHandler('playerDropped', function() pushing[source] = nil end)
AddEventHandler('rsg-core:server:playerUnloaded', function(src) pushing[src] = nil end)
