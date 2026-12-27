-- Players can hurt each other or not (server/pvp.lua). The game forgets this with a new ped, so it is set again every second.
local default = not Config.Pvp or Config.Pvp.Enabled ~= false

CreateThread(function()
    while true do
        local on = GlobalState.rsg_pvp
        if on == nil then on = default end
        NetworkSetFriendlyFireOption(on)
        SetCanAttackFriendly(PlayerPedId(), on, false)
        Wait(1000)
    end
end)
