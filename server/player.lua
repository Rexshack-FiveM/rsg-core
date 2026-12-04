local F = RSGCore.Functions

local function decode(value, fallback)
    if not value or value == '' then return fallback end
    return json.decode(value) or fallback
end

local function buildJob(name, grade)
    local job = SharedJobs[name]
    grade = tonumber(grade) or 0
    if not job or not job.grades[grade] then return nil end
    local g = job.grades[grade]
    return { name = name, label = job.label, onduty = true, isboss = g.isboss == true,
             payment = g.payment, grade = { level = grade, name = g.name } }
end

local function createPlayer(src, data)
    local self = { PlayerData = data, Functions = {} }
    local P = self.Functions

    local function sync()
        TriggerClientEvent('rsg-core:client:playerData', src, self.PlayerData)
    end

    function P.SetPlayerData(key, value)
        self.PlayerData[key] = value
        sync()
    end

    function P.SetMetaData(key, value)
        self.PlayerData.metadata[key] = value
        sync()
    end

    local function validAmount(amount)
        amount = tonumber(amount)
        -- rejects nil, NaN, infinity and negatives
        if not amount or amount ~= amount or amount < 0 or amount >= 1e12 then return nil end
        return math.floor(amount)
    end

    function P.AddMoney(kind, amount, reason)
        amount = validAmount(amount)
        if not amount or not self.PlayerData.money[kind] then return false end
        self.PlayerData.money[kind] = self.PlayerData.money[kind] + amount
        sync()
        TriggerEvent('rsg-core:server:moneyChanged', src, kind, amount, 'add', reason)
        return true
    end

    function P.RemoveMoney(kind, amount, reason)
        amount = validAmount(amount)
        local balance = self.PlayerData.money[kind]
        if not amount or not balance or balance < amount then return false end
        self.PlayerData.money[kind] = balance - amount
        sync()
        TriggerEvent('rsg-core:server:moneyChanged', src, kind, amount, 'remove', reason)
        return true
    end

    function P.GetMoney(kind) return self.PlayerData.money[kind] end

    function P.SetJob(name, grade)
        local job = buildJob(name, grade)
        if not job then return false end
        P.SetPlayerData('job', job)
        TriggerEvent('rsg-core:server:jobChanged', src, job)
        return true
    end

    function P.Save() F.Save(src) end

    return self
end

function F.Save(src)
    local player = RSGPlayers[src]
    if not player then return end
    local d = player.PlayerData
    local ped = GetPlayerPed(src)
    if ped ~= 0 then
        local c = GetEntityCoords(ped)
        if #(c - vector3(0.0, 0.0, 0.0)) > 1.0 then
            d.position = { x = c.x, y = c.y, z = c.z, w = GetEntityHeading(ped) }
        end
    end
    MySQL.update('UPDATE rsg_characters SET charinfo = ?, money = ?, job = ?, metadata = ?, position = ?, inventory = ? WHERE citizenid = ?', {
        json.encode(d.charinfo), json.encode(d.money), json.encode(d.job), json.encode(d.metadata),
        d.position and json.encode(d.position) or nil, json.encode(d.items), d.citizenid,
    })
end

-- Server only. Loads a character after checking it belongs to this player.
function F.Login(src, citizenid)
    src = tonumber(src)
    local license = F.GetLicense(src)
    if not license or RSGPlayers[src] or F.GetPlayerByCitizenId(citizenid) then return false end
    local row = MySQL.single.await('SELECT * FROM rsg_characters WHERE citizenid = ? AND license = ?', { citizenid, license })
    -- re-check: the query yields
    if not row or RSGPlayers[src] or F.GetPlayerByCitizenId(citizenid) then return false end

    local savedJob = decode(row.job, {})
    local data = {
        source = src,
        citizenid = row.citizenid,
        license = row.license,
        slot = row.slot,
        name = GetPlayerName(src),
        charinfo = decode(row.charinfo, {}),
        money = decode(row.money, {}),
        job = buildJob(savedJob.name, savedJob.grade and savedJob.grade.level) or buildJob('unemployed', 0),
        metadata = decode(row.metadata, {}),
        position = decode(row.position, nil),
        items = decode(row.inventory, {}),
    }
    for kind in pairs(Config.StartingMoney) do data.money[kind] = data.money[kind] or 0 end
    data.metadata.hunger = data.metadata.hunger or 100
    data.metadata.thirst = data.metadata.thirst or 100

    RSGPlayers[src] = createPlayer(src, data)
    Player(src).state:set('isLoggedIn', true, true)
    TriggerClientEvent('rsg-core:client:playerData', src, data)
    TriggerEvent('rsg-core:server:playerLoaded', src)
    TriggerClientEvent('rsg-core:client:playerLoaded', src, data)
    return true
end

function F.Logout(src)
    src = tonumber(src)
    if not RSGPlayers[src] then return end
    F.Save(src)
    TriggerEvent('rsg-core:server:playerUnloaded', src)
    RSGPlayers[src] = nil
    if GetPlayerName(src) then
        Player(src).state:set('isLoggedIn', false, true)
        TriggerClientEvent('rsg-core:client:playerUnloaded', src)
    end
end

AddEventHandler('playerDropped', function() F.Logout(source) end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    for src in pairs(RSGPlayers) do F.Save(src) end
end)

AddEventHandler('onResourceStart', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    for _, id in ipairs(GetPlayers()) do Player(tonumber(id)).state:set('isLoggedIn', false, true) end
end)

CreateThread(function()
    while true do
        Wait(Config.SaveInterval * 60000)
        for src in pairs(RSGPlayers) do
            F.Save(src)
            Wait(100)
        end
    end
end)

CreateThread(function()
    while true do
        Wait(Config.NeedsInterval * 60000)
        for _, player in pairs(RSGPlayers) do
            local m = player.PlayerData.metadata
            player.Functions.SetMetaData('hunger', math.max(0, m.hunger - Config.HungerRate))
            player.Functions.SetMetaData('thirst', math.max(0, m.thirst - Config.ThirstRate))
        end
    end
end)
