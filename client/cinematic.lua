-- No cinematic view: not with the key in a vehicle, and not by itself after standing or riding along without moving.
if Config.BlockCinematicView == false then return end

CreateThread(function()
    SetCinematicModeActive(false) -- ends one that is already on when the resource starts
    while true do
        SetCinematicButtonActive(false)
        InvalidateIdleCam()        -- the game starts these after about 30 seconds, so once a second is enough
        InvalidateVehicleIdleCam()
        Wait(1000)
    end
end)

CreateThread(function()
    while true do
        DisableControlAction(0, 80, true) -- INPUT_VEH_CIN_CAM; scripts can still read it with IsDisabledControlJustPressed
        Wait(0)
    end
end)
