local Players = {}

MySQL.ready(function()
    MySQL.query([[CREATE TABLE IF NOT EXISTS rsg_characters (
        citizenid VARCHAR(12) NOT NULL PRIMARY KEY,
        license VARCHAR(60) NOT NULL,
        slot TINYINT NOT NULL,
        data LONGTEXT NOT NULL,
        updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
        UNIQUE KEY license_slot (license, slot)
    )]])
end)

local function license(src)
    return GetPlayerIdentifierByType(src, 'license2') or GetPlayerIdentifierByType(src, 'license')
end

local function newCitizenId()
    local chars, id = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789', nil
    repeat
        id = ''
        for _ = 1, 8 do
            local n = math.random(#chars)
            id = id .. chars:sub(n, n)
        end
    until not MySQL.scalar.await('SELECT 1 FROM rsg_characters WHERE citizenid = ?', { id })
    return id
end

local function sync(src)
    local data = Players[src]
    if not data then return end
    TriggerClientEvent('rsg-core:client:playerData', src, data)
    local state = Player(src).state
    state:set('hunger', data.metadata.hunger, true)
    state:set('thirst', data.metadata.thirst, true)
end

local function save(src)
    local d = Players[src]
    if not d then return end
    local ped = GetPlayerPed(src)
    if ped ~= 0 and GetPlayerRoutingBucket(src) == 0 then
        local c = GetEntityCoords(ped)
        if #c > 1.0 then d.position = { x = c.x, y = c.y, z = c.z, w = GetEntityHeading(ped) } end
    end
    MySQL.update.await('UPDATE rsg_characters SET data = ? WHERE citizenid = ?', { json.encode(d), d.citizenid })
end

local function logout(src)
    if not Players[src] then return end
    save(src)
    Players[src] = nil
    TriggerClientEvent('rsg-core:client:playerData', src, nil)
    TriggerEvent('rsg-core:server:playerUnloaded', src)
end

exports('GetCharacters', function(src)
    local rows = MySQL.query.await('SELECT slot, data FROM rsg_characters WHERE license = ? ORDER BY slot', { license(src) })
    local list = {}
    for _, row in ipairs(rows) do
        local d = json.decode(row.data)
        list[#list + 1] = { slot = row.slot, citizenid = d.citizenid, charinfo = d.charinfo, appearance = d.appearance, job = d.job, money = d.money }
    end
    return list
end)

-- charinfo and appearance must already be validated by the caller.
exports('CreateCharacter', function(src, slot, charinfo, appearance)
    local d = {
        citizenid = newCitizenId(), charinfo = charinfo, appearance = appearance,
        money = { cash = Config.StartMoney.cash, bank = Config.StartMoney.bank },
        job = { name = Config.DefaultJob.name, label = Config.DefaultJob.label, grade = Config.DefaultJob.grade },
        metadata = { hunger = 100, thirst = 100 }, items = {},
    }
    local ok = pcall(MySQL.insert.await, 'INSERT INTO rsg_characters (citizenid, license, slot, data) VALUES (?, ?, ?, ?)',
        { d.citizenid, license(src), slot, json.encode(d) })
    return ok and d.citizenid or false
end)

exports('DeleteCharacter', function(src, citizenid)
    if Players[src] then return false end
    return MySQL.update.await('DELETE FROM rsg_characters WHERE citizenid = ? AND license = ?', { citizenid, license(src) }) == 1
end)

exports('Login', function(src, citizenid)
    if Players[src] then return false end
    local raw = MySQL.scalar.await('SELECT data FROM rsg_characters WHERE citizenid = ? AND license = ?', { citizenid, license(src) })
    if not raw then return false end
    local d = json.decode(raw)
    d.items = d.items or {}
    Players[src] = d
    sync(src)
    TriggerEvent('rsg-core:server:playerLoaded', src, d)
    return d
end)

exports('Logout', logout)
exports('GetPlayerData', function(src) return Players[src] end)
exports('Save', save)
exports('SetMetadata', function(src, key, value)
    if Players[src] then Players[src].metadata[key] = value sync(src) end
end)
exports('SetItems', function(src, items)
    if Players[src] then Players[src].items = items sync(src) end
end)

local function money(src, account, amount)
    local d = Players[src]
    if not d or d.money[account] == nil or math.type(amount) ~= 'integer' then return false end
    if d.money[account] + amount < 0 then return false end
    d.money[account] = d.money[account] + amount
    sync(src)
    return true
end
exports('AddMoney', function(src, account, amount) return amount > 0 and money(src, account, amount) end)
exports('RemoveMoney', function(src, account, amount) return amount > 0 and money(src, account, -amount) end)

local function setJob(src, name, grade)
    local d, job = Players[src], Config.Jobs[name]
    if not d or not job or not job.grades[grade] then return false end
    d.job = { name = name, label = job.label, grade = grade }
    sync(src)
    return true
end
exports('SetJob', setJob)

local function addNeed(src, need, amount)
    local d = Players[src]
    if not d or (need ~= 'hunger' and need ~= 'thirst') then return false end
    d.metadata[need] = math.min(100, math.max(0, d.metadata[need] + amount))
    sync(src)
    return true
end
exports('AddNeed', addNeed)

CreateThread(function()
    while true do
        Wait(Config.NeedsInterval)
        for src in pairs(Players) do
            addNeed(src, 'hunger', -Config.HungerRate)
            addNeed(src, 'thirst', -Config.ThirstRate)
        end
    end
end)

CreateThread(function()
    while true do
        Wait(Config.SaveInterval)
        for src in pairs(Players) do save(src) end
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    logout(src)
end)

AddEventHandler('onResourceStop', function(name)
    if name == GetCurrentResourceName() then
        for src in pairs(Players) do save(src) end
    end
end)

local function reply(src, msg)
    if src == 0 then print(msg) else TriggerClientEvent('rsg-core:client:notify', src, msg) end
end

-- Restricted commands: grant with "add_ace group.admin command allow" in server.cfg.
RegisterCommand('givemoney', function(src, a)
    local id, amount = tonumber(a[1]), math.tointeger(tonumber(a[3]))
    local ok = id and amount and amount > 0 and money(id, a[2], amount)
    reply(src, ok and L('done') or L('usage', '/givemoney [id] [cash|bank] [amount]'))
end, true)

RegisterCommand('setjob', function(src, a)
    local ok = setJob(tonumber(a[1]), a[2], math.tointeger(tonumber(a[3] or 0)))
    reply(src, ok and L('done') or L('usage', '/setjob [id] [job] [grade]'))
end, true)
