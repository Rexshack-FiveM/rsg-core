local PlayerData = nil

exports('GetPlayerData', function() return PlayerData end)

-- Notifications live in client/notify.lua (RSGNotify is a global from there).
local function notify(msg, kind, duration) return RSGNotify(msg, kind, duration) end

RegisterNetEvent('rsg-core:client:playerData', function(data)
    local first = PlayerData == nil
    PlayerData = data
    TriggerEvent('rsg-core:client:dataChanged', data)
    if first then TriggerEvent('rsg-core:client:playerLoaded', data) end
end)

-- One part of the record changed (items or money): update it in place and tell listeners as usual.
RegisterNetEvent('rsg-core:client:patch', function(key, value)
    if not PlayerData or (key ~= 'items' and key ~= 'money') then return end
    PlayerData[key] = value
    TriggerEvent('rsg-core:client:dataChanged', PlayerData)
end)

-- Hunger and thirst ticks update the record in place (everyone holding PlayerData sees it) instead of resending all of it.
RegisterNetEvent('rsg-core:client:needs', function(hunger, thirst)
    if not PlayerData or not PlayerData.metadata then return end
    PlayerData.metadata.hunger, PlayerData.metadata.thirst = tonumber(hunger) or 0, tonumber(thirst) or 0
end)

local spawned, dead, respawnAt = false, false, 0
local unheardAt, reports = nil, 0 -- a death the server has not confirmed yet

local function setHealth(value)
    local ped = PlayerPedId()
    -- Freemode models have different default maximums.
    SetPedMaxHealth(ped, Config.MaxHealth)
    SetEntityMaxHealth(ped, Config.MaxHealth)
    SetEntityHealth(ped, value)
end

-- Tells the server about the death, with what this game knows about it: the weapon hash and the server ID of the killer.
local function reportDeath()
    local ped = PlayerPedId()
    local by, killer = GetPedSourceOfDeath(ped), nil
    if by ~= 0 and IsEntityAVehicle(by) then by = GetPedInVehicleSeat(by, -1) end
    if by ~= 0 and by ~= ped and IsEntityAPed(by) and IsPedAPlayer(by) then
        killer = GetPlayerServerId(NetworkGetPlayerIndexFromPed(by))
    end
    TriggerServerEvent('rsg-core:server:died', GetPedCauseOfDeath(ped), killer)
end

local function goDown()
    dead = true
    respawnAt = GetGameTimer() + Config.RespawnSeconds * 1000
    unheardAt, reports = nil, 0
end

-- The server did not accept the death (or something else stood the ped up again): without this the player stays on the respawn
-- screen for good. After 4 seconds a dead ped is reported again, up to three times, and a living one is simply let go.
local function confirmDeath()
    if not PlayerData or PlayerData.metadata.dead then unheardAt = nil return end
    unheardAt = unheardAt or GetGameTimer()
    if GetGameTimer() - unheardAt < 4000 then return end
    unheardAt = nil
    if not IsEntityDead(PlayerPedId()) then
        dead = false
    elseif reports < 3 then
        reports = reports + 1
        reportDeath()
    end
end

-- Fired by the character resource once the player is standing in the world.
AddEventHandler('rsg-core:client:spawned', function()
    if not PlayerData then return end
    local m = PlayerData.metadata
    if m.dead then
        setHealth(0)
        goDown()
    else
        dead = false
        setHealth(math.max(101, m.health or Config.MaxHealth))
    end
    spawned = true
    TriggerServerEvent('rsg-core:server:spawned')
end)

AddEventHandler('rsg-core:client:dataChanged', function(data)
    if not data then
        spawned, dead = false, false
        RSGDeathCam.Stop() -- before the character screen puts its own camera up
    end
end)

RegisterNetEvent('rsg-core:client:revive', function(health, coords)
    local ped = PlayerPedId()
    local c = coords or GetEntityCoords(ped)
    NetworkResurrectLocalPlayer(c.x, c.y, c.z, coords and coords.w or GetEntityHeading(ped), 0, false)
    ClearPedTasksImmediately(PlayerPedId())
    ClearPedBloodDamage(PlayerPedId())
    setHealth(health)
    dead = false
    RSGDeathCam.Stop()
end)

RegisterNetEvent('rsg-core:client:heal', setHealth)
RegisterNetEvent('rsg-core:client:kill', function() SetEntityHealth(PlayerPedId(), 0) end)

local teleporting = false
RegisterNetEvent('rsg-core:client:tpm', function()
    if teleporting then return end
    local blip = GetFirstBlipInfoId(8) -- 8 is the map waypoint
    if not DoesBlipExist(blip) then return notify(L('no_waypoint'), 'warn') end
    teleporting = true
    local target = GetBlipInfoIdCoord(blip)
    local ped = PlayerPedId()
    local vehicle = GetVehiclePedIsIn(ped, false)
    local entity = (vehicle ~= 0 and GetPedInVehicleSeat(vehicle, -1) == ped) and vehicle or ped
    local start = GetEntityCoords(entity)

    DoScreenFadeOut(250)
    while not IsScreenFadedOut() do Wait(0) end
    FreezeEntityPosition(entity, true)

    -- Ground height is only known once the area is loaded, so step down until it is found.
    local ground
    for height = 1000.0, 0.0, -50.0 do
        SetEntityCoordsNoOffset(entity, target.x, target.y, height, false, false, false)
        RequestCollisionAtCoord(target.x, target.y, height)
        Wait(100)
        local found, z = GetGroundZFor_3dCoord(target.x, target.y, height, false)
        if found then ground = z break end
    end
    if not ground then
        local water, z = GetWaterHeight(target.x, target.y, 1000.0)
        if water then ground = z end
    end

    if ground then
        SetEntityCoordsNoOffset(entity, target.x, target.y, ground + 1.0, false, false, false)
        if entity == vehicle then SetVehicleOnGroundProperly(vehicle) end
    else
        SetEntityCoordsNoOffset(entity, start.x, start.y, start.z, false, false, false)
        notify(L('no_ground'), 'error')
    end
    FreezeEntityPosition(entity, false)
    DoScreenFadeIn(250)
    teleporting = false
end)

local starving = false
RegisterNetEvent('rsg-core:client:starve', function(damage)
    if not spawned or dead then return end
    if not starving then
        starving = true
        notify(L('starving'), 'warn')
        SetTimeout(60000, function() starving = false end)
    end
    local ped = PlayerPedId()
    SetEntityHealth(ped, math.max(0, GetEntityHealth(ped) - damage))
end)

-- GTA's own health regeneration refills the ped up to about half health. While starving or dehydrated it is switched off, so the
-- damage from the empty need is not undone; it comes back as soon as both needs are above zero.
CreateThread(function()
    local off = false
    while true do
        Wait(1000)
        local m = PlayerData and PlayerData.metadata
        local empty = spawned and not dead and m and ((tonumber(m.hunger) or 100) <= 0 or (tonumber(m.thirst) or 100) <= 0) or false
        if empty ~= off then
            off = empty
            SetPlayerHealthRechargeMultiplier(PlayerId(), off and 0.0 or 1.0)
        end
    end
end)

local function helpText(msg)
    BeginTextCommandDisplayHelp('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandDisplayHelp(0, false, false, -1)
end

CreateThread(function()
    while true do
        Wait(dead and 0 or 500)
        if spawned and not dead and IsEntityDead(PlayerPedId()) then
            goDown()
            reportDeath()
        elseif spawned and dead then
            confirmDeath()
            RSGDeathCam.Update(PlayerPedId())
            local left = math.ceil((respawnAt - GetGameTimer()) / 1000)
            if left > 0 then
                helpText(L('respawning', left))
            else
                helpText(L('respawn_prompt'))
                if IsControlJustReleased(0, 38) then TriggerServerEvent('rsg-core:server:respawn') end
            end
        end
    end
end)
