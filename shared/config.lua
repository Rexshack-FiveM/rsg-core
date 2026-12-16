Config = {}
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
Config.RespawnSeconds = 15
Config.Hospital = vector4(298.5, -584.5, 43.26, 70.0)
