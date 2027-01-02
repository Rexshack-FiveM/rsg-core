Config = {}
Config.VersionOwner = 'Rexshack-FiveM' -- GitHub account the version check reads from
Config.StartMoney = { cash = 500, bank = 5000 }
Config.StartMoneyOnce = true -- once per character slot of a player: a new character in a slot that was used before starts with $0
Config.MaxBalance = 2000000000 -- the most any single account may hold; AddMoney is refused above this (database columns are 32 bit)
Config.DefaultJob = { name = 'unemployed', label = 'Civilian', grade = 0 }
Config.Jobs = {
    unemployed = { label = 'Civilian', grades = { [0] = 'Freelancer' } },
    police = { label = 'Police', grades = { [0] = 'Recruit', [1] = 'Officer', [2] = 'Chief' } },
    ambulance = { label = 'EMS', grades = { [0] = 'Trainee', [1] = 'Paramedic', [2] = 'Chief' } }, -- rsg-medic
    fire = { label = 'Fire Department', grades = { [0] = 'Recruit', [1] = 'Firefighter', [2] = 'Captain' } }, -- rsg-firefighter
    taxi = { label = 'Taxi Driver', grades = { [0] = 'Junior Driver', [1] = 'Driver', [2] = 'Senior Driver' } }, -- rsg-taxi
    pizza = { label = 'Pizza Rider', grades = { [0] = 'Junior Rider', [1] = 'Rider', [2] = 'Senior Rider' } }, -- rsg-pizza
    newspaper = { label = 'Newspaper Rider', grades = { [0] = 'Junior Rider', [1] = 'Rider', [2] = 'Senior Rider' } }, -- rsg-newspaper
    forklift = { label = 'Forklift Driver', grades = { [0] = 'Trainee', [1] = 'Driver', [2] = 'Senior Driver' } }, -- rsg-forklift
    armouredvan = { label = 'Armoured Van Driver', grades = { [0] = 'Junior Guard', [1] = 'Guard', [2] = 'Senior Guard' } }, -- rsg-armouredvan
    medcourier = { label = 'Medicine Courier', grades = { [0] = 'Junior Courier', [1] = 'Courier', [2] = 'Senior Courier' } }, -- rsg-medcourier
    bountyhunter = { label = 'Bounty Hunter', grades = { [0] = 'Junior Agent', [1] = 'Bail Agent', [2] = 'Senior Agent' } }, -- rsg-bounty
    tow = { label = 'Tow Truck Driver', grades = { [0] = 'Junior Driver', [1] = 'Driver', [2] = 'Senior Driver' } }, -- rsg-tow
    salvage = { label = 'Salvage Diver', grades = { [0] = 'Junior Diver', [1] = 'Diver', [2] = 'Senior Diver' } }, -- rsg-salvage
    garbage = { label = 'Garbage Collector', grades = { [0] = 'Junior Collector', [1] = 'Collector', [2] = 'Senior Collector' } }, -- rsg-garbage
    mechanic = { label = 'Mechanic', grades = { [0] = 'Junior Mechanic', [1] = 'Mechanic', [2] = 'Senior Mechanic' } }, -- rsg-mechanic
    realestate = { label = 'Estate Agent', grades = { [0] = 'Junior Agent', [1] = 'Agent', [2] = 'Senior Agent' } }, -- rsg-realestate
}
-- Dirty money: crimes pay it, and no shop, bank, dealership or estate agent takes it. It has to be washed first (rsg-carwash).
-- It is an account like cash ('dirty'), and rsg-inventory shows it as an item that can be given away, hidden and taken by the police.
Config.DirtyMoney = {
    Enabled = true,             -- the one switch. false: crimes pay ordinary cash again, and dirty money players still have turns into cash
    Reasons = { 'crime:' },     -- payments whose reason starts with one of these are dirty
    Except = {},                -- reasons that stay clean, for example ['crime:streetdealer'] = true
    NotifyMinutes = 15,         -- tell a player that their money is dirty at most once in this many minutes (0: never)
}
-- Players may hold several jobs at once and switch between them. The job they are working is player.job (everything
-- else in the framework keeps reading that); player.jobs lists every job held with its grade. The default job
-- (unemployed) is always available and does not count towards MaxJobs.
Config.MultiJob = {
    MaxJobs = 3,
    SwitchCooldown = 30, -- seconds between switches
    AllowQuit = true,    -- players may give up a job themselves
    Command = 'jobs',    -- opens the job panel (false for no command)
    Key = false,         -- default key to open it, for example 'F6' (players can rebind it)
}
-- Notifications (exports['rsg-core']:Notify). Players choose their own position, sound and do-not-disturb in /notifications.
Config.Notify = {
    Mode = 'nui',                 -- 'nui' (stacked toasts and history) or 'feed' (the plain GTA feed at the map)
    Position = 'top-right',       -- default: top-right, top-left, top, bottom-right, bottom-left, bottom
    MaxVisible = 5,               -- per corner; the oldest goes when a new one arrives
    History = 50,                 -- notifications kept in the /notifications list
    Duration = { info = 5000, success = 5000, warn = 7000, error = 8000 }, -- ms; a notification can set its own, 0 stays until dismissed
    Progress = true,              -- show the time-left bar
    Stack = true,                 -- identical notifications are merged into one with a x2, x3 counter
    Sound = true,                 -- default for new players; false removes the sound for everyone via Sounds = false
    Sounds = {                    -- { sound name, sound set }; check them in game
        info = { 'NAV_UP_DOWN', 'HUD_FRONTEND_DEFAULT_SOUNDSET' },
        success = { 'CHECKPOINT_PERFECT', 'HUD_MINI_GAME_SOUNDSET' },
        warn = { 'TIMER_STOP', 'HUD_MINI_GAME_SOUNDSET' },
        error = { 'ERROR', 'HUD_FRONTEND_DEFAULT_SOUNDSET' },
    },
    HideInPauseMenu = true,
    Command = 'notifications',    -- opens the history and settings panel (false for no command)
    Key = false,                  -- default key for it, for example 'F7'
    DndCommand = 'dnd',           -- toggles do not disturb (false for no command)
    AdminCommand = 'notify',      -- staff: /notify [id|all] [type] [text] (ace restricted; false for no command)
    LogAdmin = true,              -- Discord log (channel core) for /notify
}
Config.LogMedic = true -- Discord log (channel core) for /medrevive and /medheal
Config.NeedsInterval = 60000 -- ms between hunger/thirst ticks
Config.HungerRate = 1
Config.ThirstRate = 1.5
Config.SaveInterval = 300000
Config.RespawnSeconds = 60 -- wait before a downed player may respawn
-- While a player is down the camera turns around their own body. It never leaves the body, so nobody can scout with it.
Config.DeathCam = {
    Enabled = true,       -- false: the game's own fixed camera
    Distance = 3.0,       -- metres from the body at the start
    MinDistance = 1.5,    -- closest with the mouse wheel
    MaxDistance = 5.0,    -- farthest with the mouse wheel
    VehicleExtra = 2.5,   -- metres added when the body is inside a vehicle
    MouseSpeed = 8.0,     -- how fast the mouse turns it
    StickSpeed = 150.0,   -- degrees per second with the right stick pushed all the way
    MinPitch = -80.0,     -- looking down from above the body
    MaxPitch = 35.0,      -- looking up from low down
}
-- Cinematic view: true stops the cinematic camera key in vehicles and the camera that starts by itself when a player does nothing.
Config.BlockCinematicView = true

-- Death log: every death goes into the database (Deaths tab of rsg-admin) and to Discord (channel deaths: set rsg_webhook_deaths).
Config.DeathLog = {
    Enabled = true,  -- false: deaths are not logged anywhere
    Discord = true,  -- false: only in the database
    KeepDays = 90,   -- older deaths are deleted when the resource starts (0 keeps them forever)
}
Config.RespawnNeeds = 50 -- hunger/thirst are raised to at least this on respawn
Config.MaxHealth = 200 -- a ped dies at 100
Config.ReviveHealth = 150
Config.StarveInterval = 10000 -- ms between damage while hunger or thirst is 0
Config.StarveDamage = 5 -- per empty need
Config.MedicJobs = { ambulance = true }
Config.MedicDistance = 3.0
Config.MedicDutyOnly = true -- /medrevive and /medheal: with rsg-medic running, only for medics who are on duty there
Config.MedicCooldown = 30 -- seconds between two uses of /medrevive or /medheal by the same medic
Config.Hospital = vector4(298.5, -584.5, 43.26, 70.0)

-- World density, in percent: 100 is the game default, 0 removes it. Admins change it live with /density.
Config.Density = {
    traffic = 10,       -- moving vehicles
    parked = 10,        -- parked vehicles
    pedestrians = 10, -- walking pedestrians
    scenario = 100,    -- pedestrians doing things (sitting, smoking, ...)
    animals = 100,     -- ambient animals (dogs, birds, wildlife); players' own pets are never removed
}
Config.DensityPersist = true -- keep /density changes across restarts
Config.AmbientExtras = { cops = true, boats = true, trains = true, garbageTrucks = true } -- false turns that random spawn off

-- PVP: can players hurt each other? Admins change it live with /pvp or in the Server tab of rsg-admin. NPCs are not affected.
Config.Pvp = {
    Enabled = true,  -- until an admin changes it
    Persist = true,  -- keep the change across restarts
    Announce = true, -- tell every player when it changes
    Log = true,      -- Discord log (channel core) for /pvp; rsg-admin logs its own switch
}

-- A car on its roof or side: anybody on foot next to it can push it back onto its wheels (rsg-target, or E when that is not running).
-- It is free, repairs nothing, and works for every car, truck and trailer. Not for bikes, boats, aircraft and trains.
Config.Flip = {
    Enabled = true,
    UseTarget = true,      -- false: always the E prompt
    Seconds = 6,           -- how long the player has to push; moving away or being knocked down stops it
    Cooldown = 20,         -- seconds before the same car can be pushed again
    Distance = 3.0,        -- how close to the car
    ServerDistance = 10.0, -- the most the server allows, measured to the middle of the car (a bus is long)
    Angle = 60,            -- degrees the car has to lean before it counts as flipped
    MaxSpeed = 1.0,        -- m/s; a car that is still sliding cannot be pushed
    Log = true,            -- Discord log (channel core)
}

-- Discord webhooks. The URLs are never kept here: put them in server.cfg with `set` (not `setr`), so clients never see them.
--   set rsg_webhook "https://discord.com/api/webhooks/..."            -- default for every channel
--   set rsg_webhook_banking "https://discord.com/api/webhooks/..."    -- one channel only (see Channels)
--   set rsg_webhook_role "123456789012345678"                         -- optional role pinged on alerts
Config.Webhooks = {
    Enabled = true,
    Username = 'RSG Logs',
    Avatar = '',                  -- optional image URL for the webhook avatar
    BatchSeconds = 3,             -- entries are grouped (up to 10 per message) to stay under Discord's rate limit
    MaxQueue = 200,               -- per webhook; the oldest entries are dropped past this
    IncludeIdentifiers = true,    -- show the license of the player in each entry
    IncludeDiscord = true,        -- show the player as a Discord mention (embeds never ping)
    IncludeCoords = true,         -- show where the player was
    PingOnAlert = true,           -- ping rsg_webhook_role on entries with level 'alert'
    LogConnections = true,        -- core: players connecting and leaving
    MoneyMin = 25000,             -- core: log any money change of at least this much (0 turns it off)
    MoneyAlert = 250000,          -- core: money changes this large get the alert level
    LogResources = 'rsg-',        -- core: log start and stop of resources whose name starts with this (false turns it off)
    -- Names of the channels, one per resource. The same names are used in the convars above.
    Channels = { 'core', 'character', 'inventory', 'voice', 'phone', 'taxi', 'pizza', 'newspaper', 'forklift', 'armouredvan', 'medcourier', 'bounty', 'tow', 'salvage', 'garbage', 'medic', 'deaths', 'firefighter', 'mechanic', 'police', 'anpr', 'sirens', 'jobcentre', 'housing', 'realestate', 'doorlock', 'chat', 'dj', 'drone', 'droneshow', 'hunting', 'fishing', 'stashhouse', 'storerobbery', 'atmrobbery', 'streetdealer', 'outdoorweed', 'drugs', 'securityvan', 'cartheft', 'hotwire', 'getaway', 'smuggling', 'races', 'darts', 'golf', 'range', 'vending', 'storage', 'smoking', 'cooking', 'carmeet', 'chopshop', 'weaponplant', 'importexport', 'gangs', 'casinoheist', 'kortzheist', 'jewelheist', 'paletoheist', 'customs', 'carwash', 'weedshop', 'helitours', 'arcade', 'business', 'banking', 'admin', 'weather', 'economy', 'anticheat', 'dealership', 'garages', 'cctv', 'fuel', 'casino', 'reputation', 'screenshot', 'hud' },
    -- Turn off a whole channel ('voice') or one event ('banking:deposit').
    Disabled = {},
    -- Convars that older versions used for a single channel; they still work. Deaths were in the core channel before 2.27.0.
    Legacy = { inventory = 'rsg_inventory_webhook', admin = 'rsg_admin_webhook', deaths = 'rsg_webhook_core' },
}
