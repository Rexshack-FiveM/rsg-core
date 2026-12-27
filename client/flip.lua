-- A car on its roof or side: anybody on foot can push it back onto its wheels. The server checks everything again (server/flip.lua).
local F = Config.Flip
if not F or not F.Enabled then return end
local PUSH = { 'missfinale_c2ig_11', 'pushcar_offcliff_m' }
local HOLD = { 21, 22, 23, 24, 25, 30, 31, 32, 33, 34, 35, 36, 38, 44, 73, 75, 140, 141, 142, 257, 263, 264 } -- moving, jumping, entering, fighting
local busy = false

-- On its roof or side. Boats, aircraft and trains have no wheels to land on, and the game itself lifts a bike when somebody gets on.
local function flipped(veh)
    if IsEntityUpright(veh, F.Angle + 0.0) then return false end
    local model = GetEntityModel(veh)
    return not (IsThisModelABike(model) or IsThisModelABicycle(model) or IsThisModelABoat(model) or IsThisModelAHeli(model)
        or IsThisModelAPlane(model) or IsThisModelATrain(model))
end

local function canPush(veh)
    local ped = PlayerPedId()
    return not busy and DoesEntityExist(veh) and flipped(veh) and NetworkGetEntityIsNetworked(veh) and not IsEntityAttached(veh)
        and GetEntitySpeed(veh) < F.MaxSpeed and GetEntitySubmergedLevel(veh) < 0.6 and not IsPedInAnyVehicle(ped, true) and not IsEntityDead(ped)
        and not LocalPlayer.state.rsg_cuffed
end

local function bar(part)
    local x, y, w, h = 0.5, 0.86, 0.18, 0.014
    DrawRect(x, y, w + 0.006, h + 0.01, 12, 16, 24, 220)
    DrawRect(x, y, w, h, 51, 57, 69, 255)
    DrawRect(x - w / 2 + w * part / 2, y, w * part, h, 45, 212, 191, 255)
    SetTextFont(4)
    SetTextScale(0.0, 0.42)
    SetTextColour(255, 255, 255, 230)
    SetTextOutline()
    SetTextCentre(true)
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(L('flip_pushing'))
    EndTextCommandDisplayText(x, y - 0.045)
end

-- true when the player kept pushing until the end.
local function work(veh)
    local ped, start, total = PlayerPedId(), GetGameTimer(), F.Seconds * 1000
    local from = GetEntityCoords(ped)
    while GetGameTimer() - start < total do
        Wait(0)
        for _, c in ipairs(HOLD) do DisableControlAction(0, c, true) end
        if not DoesEntityExist(veh) or IsEntityDead(ped) or IsPedRagdoll(ped) or LocalPlayer.state.rsg_cuffed
            or not flipped(veh) or #(GetEntityCoords(ped) - from) > 1.5 then return false end
        if IsDisabledControlJustPressed(0, 73) then return false end
        bar((GetGameTimer() - start) / total)
    end
    return true
end

local function push(veh)
    local net = NetworkGetNetworkIdFromEntity(veh)
    local res = Callback.await('flipStart', net)
    if not res or not res.ok then return RSGNotify(L(res and res.err or 'err_generic'), 'error') end
    local ped = PlayerPedId()
    TaskTurnPedToFaceEntity(ped, veh, 600)
    Wait(600)
    RequestAnimDict(PUSH[1])
    local limit = GetGameTimer() + 2000
    while not HasAnimDictLoaded(PUSH[1]) and GetGameTimer() < limit do Wait(10) end
    if HasAnimDictLoaded(PUSH[1]) then
        TaskPlayAnim(ped, PUSH[1], PUSH[2], 2.0, -4.0, -1, 35, 0.0, false, false, false)
        RemoveAnimDict(PUSH[1])
    end
    local done = work(veh)
    StopAnimTask(ped, PUSH[1], PUSH[2], 2.0)
    if not done then return RSGNotify(L('flip_stopped'), 'warn') end
    res = Callback.await('flipDone', net)
    if not res or not res.ok then return RSGNotify(L(res and res.err or 'err_generic'), 'error') end
    -- The game that controls the car turns it over; wait until that can be seen here.
    limit = GetGameTimer() + 4000
    while DoesEntityExist(veh) and flipped(veh) and GetGameTimer() < limit do Wait(100) end
    if DoesEntityExist(veh) and not flipped(veh) then RSGNotify(L('flip_done'), 'success') else RSGNotify(L('flip_failed'), 'error') end
end

local function start(veh)
    if not canPush(veh) then return end
    busy = true
    CreateThread(function()
        local ok, err = pcall(push, veh)
        busy = false
        if not ok then print(('^1[rsg-core] flip: %s^0'):format(err)) end
    end)
end

-- Sent by the server to the player whose game controls the car.
RegisterNetEvent('rsg-core:client:flip', function(net)
    if not NetworkDoesNetworkIdExist(net) then return end
    local veh = NetworkGetEntityFromNetworkId(net)
    if veh == 0 or not DoesEntityExist(veh) or GetEntityType(veh) ~= 2 then return end
    local limit = GetGameTimer() + 2000
    while not NetworkHasControlOfEntity(veh) and GetGameTimer() < limit do
        NetworkRequestControlOfEntity(veh)
        Wait(50)
        if not DoesEntityExist(veh) then return end
    end
    if not NetworkHasControlOfEntity(veh) or not flipped(veh) then return end
    -- The heading of a car on its roof is not reliable, so it comes from where the nose points.
    local nose, pos = GetEntityForwardVector(veh), GetEntityCoords(veh)
    local flat = math.sqrt(nose.x * nose.x + nose.y * nose.y)
    local heading = flat > 0.2 and GetHeadingFromVector_2d(nose.x, nose.y) or GetEntityHeading(veh)
    SetEntityVelocity(veh, 0.0, 0.0, 0.0)
    SetEntityCoordsNoOffset(veh, pos.x, pos.y, pos.z + 0.8, false, false, false)
    SetEntityRotation(veh, 0.0, 0.0, heading, 2, true)
    SetVehicleOnGroundProperly(veh)
    ActivatePhysics(veh)
end)

---------------------------------------------------------------- rsg-target, or E when it is not running
local function useTarget() return F.UseTarget and GetResourceState('rsg-target') == 'started' end
local function register()
    if not useTarget() then return end
    exports['rsg-target']:addGlobalVehicle({ { name = 'core_flip', label = L('flip_target'), icon = 'fa-solid fa-rotate', distance = F.Distance,
        canInteract = function(ent) return canPush(ent) end, onSelect = function(d) start(d.entity) end } })
end
AddEventHandler('onClientResourceStart', function(res)
    if res == 'rsg-target' or res == GetCurrentResourceName() then register() end
end)

local function nearest()
    local pos, best, gap = GetEntityCoords(PlayerPedId()), nil, F.Distance + 1.5 -- to the middle of the car
    for _, veh in ipairs(GetGamePool('CVehicle')) do
        local d = #(GetEntityCoords(veh) - pos)
        if d < gap and canPush(veh) then best, gap = veh, d end
    end
    return best
end
CreateThread(function()
    while true do
        local veh = not useTarget() and not busy and nearest()
        if veh then
            local limit = GetGameTimer() + 500
            while GetGameTimer() < limit and not busy do
                Wait(0)
                BeginTextCommandDisplayHelp('STRING')
                AddTextComponentSubstringPlayerName(L('flip_prompt'))
                EndTextCommandDisplayHelp(0, false, false, -1)
                if IsControlJustPressed(0, 38) then start(veh) end
            end
        else
            Wait(useTarget() and 3000 or 700)
        end
    end
end)
