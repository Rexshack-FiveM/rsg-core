Config = {}
Config.VersionOwner = 'Rexshack-FiveM' -- GitHub account the version check reads from
Config.StartMoney = { cash = 500, bank = 5000 }
Config.DefaultJob = { name = 'unemployed', label = 'Civilian', grade = 0 }
Config.Jobs = {
    unemployed = { label = 'Civilian', grades = { [0] = 'Freelancer' } },
    police = { label = 'Police', grades = { [0] = 'Recruit', [1] = 'Officer', [2] = 'Chief' } },
    ambulance = { label = 'EMS', grades = { [0] = 'Trainee', [1] = 'Paramedic', [2] = 'Chief' } },
}
Config.NeedsInterval = 60000 -- ms between hunger/thirst ticks
Config.HungerRate = 1
Config.ThirstRate = 1.5
Config.SaveInterval = 300000
Config.RespawnSeconds = 60 -- wait before a downed player may respawn
Config.RespawnNeeds = 50 -- hunger/thirst are raised to at least this on respawn
Config.MaxHealth = 200 -- a ped dies at 100
Config.ReviveHealth = 150
Config.StarveInterval = 10000 -- ms between damage while hunger or thirst is 0
Config.StarveDamage = 5 -- per empty need
Config.MedicJobs = { ambulance = true }
Config.MedicDistance = 3.0
Config.Hospital = vector4(298.5, -584.5, 43.26, 70.0)

-- World density, in percent: 100 is the game default, 0 removes it. Admins change it live with /density.
Config.Density = {
    traffic = 100,     -- moving vehicles
    parked = 100,      -- parked vehicles
    pedestrians = 100, -- walking pedestrians
    scenario = 100,    -- pedestrians doing things (sitting, smoking, ...)
    animals = 100,     -- ambient animals (dogs, birds, wildlife); players' own pets are never removed
}
Config.DensityPersist = true -- keep /density changes across restarts
Config.AmbientExtras = { cops = true, boats = true, trains = true, garbageTrucks = true } -- false turns that random spawn off
