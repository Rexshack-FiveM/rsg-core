-- One switch for the whole server: can players hurt each other? The global state "rsg_pvp" carries it to every client, also to late joiners.
local C = Config.Pvp or { Enabled = true, Persist = true, Announce = true, Log = true } -- a config from before 2.28.0
local RUN_OVER = { [joaat('WEAPON_RUN_OVER_BY_CAR') & 0xFFFFFFFF] = true, [joaat('WEAPON_RAMMED_BY_CAR') & 0xFFFFFFFF] = true }
local MELEE_RANGE = 6.0 -- metres
local on, changed = C.Enabled ~= false, false

local function publish() GlobalState:set('rsg_pvp', on, true) end
publish()

MySQL.ready(function()
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS rsg_core_settings (
        name VARCHAR(40) NOT NULL PRIMARY KEY,
        value TEXT NOT NULL
    )]])
    if not C.Persist then return end
    local saved = MySQL.scalar.await('SELECT value FROM rsg_core_settings WHERE name = ?', { 'pvp' })
    if changed or (saved ~= 'on' and saved ~= 'off') then return end -- changed: somebody used the switch while this was loading
    on = saved == 'on'
    publish()
end)

exports('GetPvp', function() return on end)

-- True when the value is valid. Players are only told when something changed.
local function setPvp(value)
    if type(value) ~= 'boolean' then return false end
    if value == on then return true end
    on, changed = value, true
    publish()
    if C.Persist then
        MySQL.update('INSERT INTO rsg_core_settings (name, value) VALUES (?, ?) ON DUPLICATE KEY UPDATE value = VALUES(value)', { 'pvp', on and 'on' or 'off' })
    end
    if C.Announce then exports['rsg-core']:NotifyAll({ description = L(on and 'pvp_on' or 'pvp_off'), type = on and 'warn' or 'info', icon = 'shield', duration = 8000 }) end
    return true
end
exports('SetPvp', setPvp)

---------------------------------------------------------------- second line of defence
-- The clients switch friendly fire off themselves (client/pvp.lua). Hits that still arrive, for example from a changed client, are dropped here.
local function playerPeds()
    local peds = {}
    for _, id in ipairs(GetPlayers()) do
        local ped = GetPlayerPed(id)
        if ped ~= 0 then peds[ped] = true end
    end
    return peds
end

-- A hit on another player, or on a vehicle with another player in it that the attacker is not in.
local function hitsPlayer(ent, mine, peds)
    if ent == mine then return false end
    if peds[ent] then return true end
    if GetEntityType(ent) ~= 2 or GetVehiclePedIsIn(mine, false) == ent then return false end
    for ped in pairs(peds) do if ped ~= mine and GetVehiclePedIsIn(ped, false) == ent then return true end end
    return false
end

-- The game of a player also sends the hits of the NPCs it looks after; those have to keep working.
local function byPlayer(data, mine, victim)
    local parent = data.damageType ~= 3 and tonumber(data.parentGlobalId) or 0 -- melee hits (3) do not name the attacker
    local from = parent ~= 0 and NetworkGetEntityFromNetworkId(parent) or 0
    if from ~= 0 and DoesEntityExist(from) then
        return from == mine or (GetEntityType(from) == 2 and GetPedInVehicleSeat(from, -1) == mine)
    end
    local weapon = (math.tointeger(tonumber(data.weaponType)) or 0) & 0xFFFFFFFF
    local veh = GetVehiclePedIsIn(mine, false)
    if RUN_OVER[weapon] then return veh ~= 0 and GetPedInVehicleSeat(veh, -1) == mine end
    if weapon ~= GetSelectedPedWeapon(mine) & 0xFFFFFFFF then return false end
    return data.damageType ~= 3 or #(GetEntityCoords(mine) - GetEntityCoords(victim)) < MELEE_RANGE
end

AddEventHandler('weaponDamageEvent', function(sender, data)
    if on or type(data) ~= 'table' then return end
    local mine = GetPlayerPed(sender)
    if not mine or mine == 0 then return end
    local hit, peds = { data.hitGlobalId }, playerPeds()
    for _, net in ipairs(type(data.hitGlobalIds) == 'table' and data.hitGlobalIds or {}) do hit[#hit + 1] = net end
    for _, net in ipairs(hit) do
        local ent = tonumber(net) and net ~= 0 and NetworkGetEntityFromNetworkId(net) or 0
        if ent ~= 0 and DoesEntityExist(ent) and hitsPlayer(ent, mine, peds) and byPlayer(data, mine, ent) then return CancelEvent() end
    end
end)

---------------------------------------------------------------- command
-- Admin: /pvp shows the state, /pvp on and /pvp off change it.
RegisterCommand('pvp', function(src, a)
    local function reply(msg, kind)
        if src == 0 then print(msg) else TriggerClientEvent('rsg-core:client:notify', src, msg, kind) end
    end
    local want = a[1] and a[1]:lower()
    if want and want ~= 'on' and want ~= 'off' then return reply(L('usage', '/pvp [on|off]'), 'warn') end
    local before = on
    if want then setPvp(want == 'on') end
    if on ~= before and C.Log then
        RSGLog('core', 'pvp', { src = src > 0 and src or nil, title = on and 'PVP turned on' or 'PVP turned off', level = 'admin' })
    end
    if on == before or not C.Announce or src == 0 then reply(L(on and 'pvp_on' or 'pvp_off'), 'info') end
end, true)
