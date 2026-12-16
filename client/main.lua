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

local spawned, dead, respawnAt = false, false, 0

local function setHealth(value)
    local ped = PlayerPedId()
    -- Freemode models have different default maximums.
    SetPedMaxHealth(ped, Config.MaxHealth)
    SetEntityMaxHealth(ped, Config.MaxHealth)
    SetEntityHealth(ped, value)
end

local function goDown()
    dead = true
    respawnAt = GetGameTimer() + Config.RespawnSeconds * 1000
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
    if not data then spawned, dead = false, false end
end)

RegisterNetEvent('rsg-core:client:revive', function(health, coords)
    local ped = PlayerPedId()
    local c = coords or GetEntityCoords(ped)
    NetworkResurrectLocalPlayer(c.x, c.y, c.z, coords and coords.w or GetEntityHeading(ped), 0, false)
    ClearPedTasksImmediately(PlayerPedId())
    ClearPedBloodDamage(PlayerPedId())
    setHealth(health)
    dead = false
end)

RegisterNetEvent('rsg-core:client:heal', setHealth)
RegisterNetEvent('rsg-core:client:kill', function() SetEntityHealth(PlayerPedId(), 0) end)

local starving = false
RegisterNetEvent('rsg-core:client:starve', function(damage)
    if not spawned or dead then return end
    if not starving then
        starving = true
        notify(L('starving'))
        SetTimeout(60000, function() starving = false end)
    end
    local ped = PlayerPedId()
    SetEntityHealth(ped, math.max(0, GetEntityHealth(ped) - damage))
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
            TriggerServerEvent('rsg-core:server:died')
        elseif spawned and dead then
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
