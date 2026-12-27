-- The death cam: while the player is down, the camera turns around their own body with the mouse or the right stick.
-- client/main.lua calls Update every frame of the respawn screen and Stop on revive, respawn and logout.
RSGDeathCam = {}
local D = Config.DeathCam
local PELVIS = 11816
local HIT = 17 -- walls, ground and objects; not vehicles, or a body next to a car would push the camera into itself
local cam, shownAt, yaw, pitch, wanted, dist, centre

local function clamp(v, low, high) return math.max(low, math.min(high, v)) end

function RSGDeathCam.Stop()
    if not cam then return end
    -- When another script has put its own camera on the screen, that one stays.
    local other = GetRenderingCam()
    if other == cam or other == -1 then
        RenderScriptCams(false, false, 0, true, true)
        SetGameplayCamRelativeHeading(0.0)
    end
    DestroyCam(cam, false)
    cam = nil
end

local function start()
    local rot = GetGameplayCamRot(2)
    yaw, pitch = rot.z, clamp(rot.x, D.MinPitch, D.MaxPitch)
    wanted, dist, centre = D.Distance, D.Distance, nil
    cam = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
    SetCamFov(cam, 50.0)
    SetCamNearClip(cam, 0.05)
    shownAt = nil
end

local function look()
    DisableControlAction(0, 1, true)
    DisableControlAction(0, 2, true)
    if IsNuiFocused() or IsPauseMenuActive() then return end -- typing in the chat or using a menu
    local x, y = GetDisabledControlNormal(0, 1), GetDisabledControlNormal(0, 2)
    if IsUsingKeyboard(0) then -- how far the mouse moved since the last frame
        x, y = x * D.MouseSpeed, y * D.MouseSpeed
    else -- how far the stick is pushed
        local turn = D.StickSpeed * GetFrameTime()
        x, y = x * turn, y * turn
        if IsLookInverted() then y = -y end
    end
    yaw = (yaw - x) % 360.0
    pitch = clamp(pitch - y, D.MinPitch, D.MaxPitch)
    if IsDisabledControlJustPressed(0, 241) then wanted = wanted - 0.5 end -- mouse wheel up
    if IsDisabledControlJustPressed(0, 242) then wanted = wanted + 0.5 end -- mouse wheel down
    wanted = clamp(wanted, D.MinDistance, D.MaxDistance)
end

local function place(ped)
    local vehicle = GetVehiclePedIsIn(ped, false)
    local body = GetPedBoneCoords(ped, PELVIS, 0.0, 0.0, 0.0) + vector3(0.0, 0.0, 0.4)
    -- Follows a body that is still falling or rolling without shaking along with it.
    if not centre or #(body - centre) > 5.0 then centre = body
    else centre = centre + (body - centre) * math.min(1.0, GetFrameTime() * 10.0) end

    local p, r = math.rad(pitch), math.rad(yaw)
    local back = -vector3(-math.sin(r) * math.cos(p), math.cos(r) * math.cos(p), math.sin(p))
    local full = wanted + (vehicle ~= 0 and D.VehicleExtra or 0.0)
    local to = centre + back * (full + 0.3)
    local ray = StartExpensiveSynchronousShapeTestLosProbe(centre.x, centre.y, centre.z, to.x, to.y, to.z, HIT, ped, 4)
    local _, hit, at = GetShapeTestResult(ray)
    local free = (hit == 1 or hit == true) and clamp(#(at - centre) - 0.3, 0.2, full) or full
    -- In front of a wall at once, back out again smoothly.
    dist = free < dist and free or dist + (free - dist) * math.min(1.0, GetFrameTime() * 6.0)

    local pos = centre + back * dist
    SetCamCoord(cam, pos.x, pos.y, pos.z)
    SetCamRot(cam, pitch, 0.0, yaw, 2)
end

function RSGDeathCam.Update(ped)
    if not D or not D.Enabled then return end
    if not IsEntityDead(ped) or NetworkIsInSpectatorMode() then return RSGDeathCam.Stop() end
    local now, rendering = GetGameTimer(), GetRenderingCam()
    if cam then
        -- Another script switched its camera on, or switched all of them off: let go, and start again when the screen is free.
        if rendering ~= cam and now - shownAt > 500 then return RSGDeathCam.Stop() end
    elseif rendering ~= -1 then
        return
    else
        start()
    end
    look()
    place(ped)
    if not shownAt then
        shownAt = now
        RenderScriptCams(true, false, 0, true, true)
    end
end

AddEventHandler('onResourceStop', function(res) if res == GetCurrentResourceName() then RSGDeathCam.Stop() end end)
