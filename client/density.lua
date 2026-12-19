local KEYS = { 'traffic', 'parked', 'pedestrians', 'scenario', 'animals' }
local m = {} -- multipliers, 0.0 to 1.0
for _, k in ipairs(KEYS) do m[k] = (tonumber(Config.Density[k]) or 100.0) / 100.0 end

local function applyExtras()
    local e = Config.AmbientExtras
    local cops = e.cops ~= false
    SetCreateRandomCops(cops)
    SetCreateRandomCopsNotOnScenarios(cops)
    SetCreateRandomCopsOnScenarios(cops)
    SetRandomBoats(e.boats ~= false)
    SetRandomTrains(e.trains ~= false)
    SetGarbageTrucks(e.garbageTrucks ~= false)
end

RegisterNetEvent('rsg-core:client:density', function(values)
    for _, k in ipairs(KEYS) do
        local v = tonumber(values[k])
        if v then m[k] = math.max(0.0, math.min(100.0, v)) / 100.0 end
    end
end)

CreateThread(function()
    applyExtras()
    TriggerServerEvent('rsg-core:server:requestDensity')
    while true do
        Wait(0)
        SetVehicleDensityMultiplierThisFrame(m.traffic)
        SetRandomVehicleDensityMultiplierThisFrame(m.traffic)
        SetParkedVehicleDensityMultiplierThisFrame(m.parked)
        SetPedDensityMultiplierThisFrame(m.pedestrians)
        SetScenarioPedDensityMultiplierThisFrame(m.scenario, m.scenario)
    end
end)

-- There is no animal density native, so ambient animals are thinned out here. Each animal keeps or loses
-- its place by its handle, so the same share stays and nothing flickers. Pets and script animals are mission entities and are skipped.
CreateThread(function()
    while true do
        Wait(1000)
        if m.animals < 1.0 then
            local keep = m.animals * 100
            for _, ped in ipairs(GetGamePool('CPed')) do
                if GetPedType(ped) == 28 and not IsPedAPlayer(ped) and not IsEntityAMissionEntity(ped)
                    and ped % 100 >= keep and (not NetworkGetEntityIsNetworked(ped) or NetworkHasControlOfEntity(ped)) then
                    SetEntityAsMissionEntity(ped, true, true)
                    DeleteEntity(ped)
                end
            end
        end
    end
end)
