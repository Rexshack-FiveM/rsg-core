local Players = {}
RSGPlayers = Players -- read by server/webhook.lua
RSGOffline = { editing = {}, joining = {}, left = {} } -- per citizen ID, see server/offline.lua
local toldDirty = {} -- [src] = when they were last told that their money is dirty
local spawned, deadSince, loading = {}, {}, {} -- per src; cleared on logout because server IDs are reused

MySQL.ready(function()
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS rsg_characters (
        citizenid VARCHAR(12) NOT NULL PRIMARY KEY,
        license VARCHAR(60) NOT NULL,
        slot TINYINT NOT NULL,
        data LONGTEXT NOT NULL,
        updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
        UNIQUE KEY license_slot (license, slot)
    )]])
    -- Slots that already had their start money, so deleting a character and making a new one does not give it again.
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS rsg_start_money (
        license VARCHAR(60) NOT NULL,
        slot TINYINT NOT NULL,
        given TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        PRIMARY KEY (license, slot)
    )]])
    MySQL.query.await('INSERT IGNORE INTO rsg_start_money (license, slot) SELECT license, slot FROM rsg_characters') -- characters from before this table
end)

local function license(src)
    return GetPlayerIdentifierByType(src, 'license2') or GetPlayerIdentifierByType(src, 'license')
end

local function newCitizenId()
    local chars, id = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'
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

-- The needs tick only changes hunger and thirst, so it sends just those instead of the whole record every time.
-- Items and money change often (every shot updates ammo), so only that key is sent instead of the whole record.
local function syncKey(src, key)
    local data = Players[src]
    if data then TriggerClientEvent('rsg-core:client:patch', src, key, data[key]) end
end

local function syncNeeds(src)
    local data = Players[src]
    if not data then return end
    TriggerClientEvent('rsg-core:client:needs', src, data.metadata.hunger, data.metadata.thirst)
    local state = Player(src).state
    state:set('hunger', data.metadata.hunger, true)
    state:set('thirst', data.metadata.thirst, true)
end

-- Never yields, so it is safe inside loops over Players and while the resource is stopping.
local function save(src)
    local d = Players[src]
    if not d then return end
    local ped = GetPlayerPed(src)
    if ped ~= 0 and GetPlayerRoutingBucket(src) == 0 then
        local c = GetEntityCoords(ped)
        if #c > 1.0 then d.position = { x = c.x, y = c.y, z = c.z, w = GetEntityHeading(ped) } end
    end
    MySQL.update('UPDATE rsg_characters SET data = ? WHERE citizenid = ?', { json.encode(d), d.citizenid })
end

local function logout(src)
    if not Players[src] then return end
    local cid = Players[src].citizenid
    save(src)
    Players[src], spawned[src], deadSince[src], toldDirty[src] = nil, nil, nil, nil
    if RSGJobsLeft then RSGJobsLeft(src) end
    RSGOffline.left[cid] = GetGameTimer()
    local state = Player(src).state
    state:set('hunger', nil, true)
    state:set('thirst', nil, true)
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

-- Money that a new character brings, or that goes with a deleted one, for the ledger of rsg-economy.
local function noteMoney(citizenid, balances, sign, reason)
    for _, account in ipairs({ 'cash', 'bank', 'dirty' }) do
        local n = math.tointeger(balances and balances[account]) or 0
        if n > 0 then TriggerEvent('rsg-core:server:offlineMoneyChanged', citizenid, account, sign * n, reason, 'rsg-core') end
    end
end

-- charinfo and appearance must already be validated by the caller.
exports('CreateCharacter', function(src, slot, charinfo, appearance)
    local owner, first = license(src), true
    if Config.StartMoneyOnce then
        local ok, rows = pcall(MySQL.update.await, 'INSERT IGNORE INTO rsg_start_money (license, slot) VALUES (?, ?)', { owner, slot })
        if not ok then return false end
        first = rows == 1
    end
    local d = {
        citizenid = newCitizenId(), charinfo = charinfo, appearance = appearance,
        money = { cash = first and Config.StartMoney.cash or 0, bank = first and Config.StartMoney.bank or 0, dirty = 0 },
        job = { name = Config.DefaultJob.name, label = Config.DefaultJob.label, grade = Config.DefaultJob.grade }, jobs = {},
        metadata = { hunger = 100, thirst = 100, health = Config.MaxHealth, dead = false }, items = {},
    }
    local ok = pcall(MySQL.insert.await, 'INSERT INTO rsg_characters (citizenid, license, slot, data) VALUES (?, ?, ?, ?)',
        { d.citizenid, owner, slot, json.encode(d) })
    if not ok then
        -- A slot that is still taken keeps its mark; otherwise the start money is still to come.
        if Config.StartMoneyOnce and first then
            pcall(MySQL.update.await, 'DELETE FROM rsg_start_money WHERE license = ? AND slot = ? AND NOT EXISTS (SELECT 1 FROM rsg_characters WHERE license = ? AND slot = ?)', { owner, slot, owner, slot })
        end
        return false
    end
    noteMoney(d.citizenid, d.money, 1, 'character:start')
    return d.citizenid
end)

exports('DeleteCharacter', function(src, citizenid)
    if Players[src] then return false end
    local raw = MySQL.scalar.await('SELECT data FROM rsg_characters WHERE citizenid = ? AND license = ?', { citizenid, license(src) })
    local ok = MySQL.update.await('DELETE FROM rsg_characters WHERE citizenid = ? AND license = ?', { citizenid, license(src) }) == 1
    -- Lets every resource drop what it stored for the character (phone number, bank history, personal stashes, cars).
    if ok then
        local read, d = pcall(json.decode, raw or '')
        if read and type(d) == 'table' then noteMoney(citizenid, d.money, -1, 'character:deleted') end
        TriggerEvent('rsg-core:server:characterDeleted', citizenid)
    end
    return ok
end)

exports('Login', function(src, citizenid)
    if Players[src] or loading[src] or type(citizenid) ~= 'string' then return false end
    loading[src] = true
    local owner = license(src)
    while RSGOffline.editing[citizenid] do Wait(50) end -- staff are changing this character right now
    RSGOffline.joining[citizenid] = true
    local ok, raw = pcall(MySQL.scalar.await, 'SELECT data FROM rsg_characters WHERE citizenid = ? AND license = ?', { citizenid, owner })
    loading[src], RSGOffline.joining[citizenid] = nil, nil -- nothing below waits, so the character is in Players before anybody else looks
    -- The player may have left during the query, and their ID may already belong to someone else.
    if not ok or not raw or license(src) ~= owner or Players[src] then return false end
    local d = json.decode(raw)
    d.items = d.items or {}
    RSGNormaliseJobs(d)
    d.metadata.health = d.metadata.health or Config.MaxHealth
    d.metadata.dead = d.metadata.dead == true
    d.money.dirty = math.tointeger(d.money.dirty) or 0 -- characters from before dirty money
    Players[src] = d
    if d.money.dirty > 0 then RSGCleanLeftover(src) end
    sync(src)
    TriggerEvent('rsg-core:server:playerLoaded', src, d)
    return d
end)

exports('Logout', logout)
exports('GetPlayerData', function(src) return Players[src] end)
-- Cheap check for hot paths: GetPlayerData copies the whole record across resources. nil until a character is loaded.
exports('IsDead', function(src)
    local d = Players[src]
    if not d then return nil end
    return d.metadata.dead == true
end)
-- Cheap reads for hot paths (GetPlayerData copies the whole record, tattoos and items included).
exports('GetJob', function(src)
    local d = Players[src]
    return d and d.job or nil
end)
exports('GetCitizenId', function(src)
    local d = Players[src]
    return d and d.citizenid or nil
end)
exports('GetMoney', function(src, account)
    local d = Players[src]
    return d and d.money[account] or nil
end)
exports('Save', save)
exports('SetMetadata', function(src, key, value)
    if Players[src] then Players[src].metadata[key] = value sync(src) end
end)
-- Only rsg-character calls this, after cleaning the appearance.
exports('SetAppearance', function(src, appearance)
    local d = Players[src]
    if not d or type(appearance) ~= 'table' then return false end
    d.appearance = appearance
    sync(src)
    save(src)
    return true
end)
exports('SetItems', function(src, items)
    if Players[src] then Players[src].items = items syncKey(src, 'items') end
end)

-- reason: short text saying why the money moved (for the economy ledger); by: the resource that did it.
-- A reason starting with 'transfer' is not counted as money created or removed; 'refund' lowers the money removed.
local function money(src, account, amount, reason, by)
    local d = Players[src]
    if not d or d.money[account] == nil or d.money[account] + amount < 0 or d.money[account] + amount > Config.MaxBalance then return false end
    d.money[account] = d.money[account] + amount
    syncKey(src, 'money')
    -- citizenid is passed so listeners (rsg-economy) need no GetPlayerData, which copies the whole record across resources.
    TriggerEvent('rsg-core:server:moneyChanged', src, account, d.money[account], amount, type(reason) == 'string' and reason:sub(1, 40) or nil, by, d.citizenid)
    if account == 'dirty' and amount > 0 then RSGCleanLeftover(src) end
    return true
end
local function positive(n) return math.type(n) == 'integer' and n > 0 end

-- What a crime pays is dirty (Config.DirtyMoney). Crimes ask for ordinary money; this is the one place that decides.
local function isDirty(reason)
    local D = Config.DirtyMoney
    if not D.Enabled or type(reason) ~= 'string' or D.Except[reason] then return false end
    for _, p in ipairs(D.Reasons) do if reason:sub(1, #p) == p then return true end end
    return false
end
local function add(src, account, amount, reason, by)
    if account == 'dirty' or not isDirty(reason) then return money(src, account, amount, reason, by) end
    if not money(src, 'dirty', amount, reason, by) then return false end
    local minutes, now = Config.DirtyMoney.NotifyMinutes, os.time()
    if minutes > 0 and (not toldDirty[src] or now - toldDirty[src] >= minutes * 60) then
        toldDirty[src] = now
        TriggerClientEvent('rsg-core:client:notify', src, L('dirty_paid'), 'warn')
    end
    return true
end
-- With dirty money switched off, what somebody still has (or takes out of a stash) becomes cash. A moment later, so rsg-inventory is done with it.
function RSGCleanLeftover(src)
    if Config.DirtyMoney.Enabled then return end
    local cid = Players[src] and Players[src].citizenid
    SetTimeout(1500, function()
        local d = Players[src]
        local n = d and d.citizenid == cid and d.money.dirty or 0
        if n < 1 or not money(src, 'dirty', -n, 'transfer:dirty_off', 'rsg-core') then return end
        if not money(src, 'cash', n, 'transfer:dirty_off', 'rsg-core') then money(src, 'dirty', n, 'transfer:dirty_off', 'rsg-core') end
    end)
end
RSGAddMoney, RSGIsDirty = add, isDirty -- used by server/offline.lua
exports('DirtyMoney', function() return Config.DirtyMoney.Enabled == true end)
exports('AddMoney', function(src, account, amount, reason) return positive(amount) and add(src, account, amount, reason, GetInvokingResource()) end)
exports('RemoveMoney', function(src, account, amount, reason) return positive(amount) and money(src, account, -amount, reason, GetInvokingResource()) end)

-- Jobs: see server/jobs.lua (setJob, AddJob, RemoveJob, SwitchJob and the job panel).
RSGSync = sync -- used by server/jobs.lua

exports('GetJobs', function() return Config.Jobs end) -- name -> { label, grades = { [grade] = label } }

local function changeNeed(d, need, amount)
    d.metadata[need] = math.min(100, math.max(0, d.metadata[need] + amount))
end

exports('AddNeed', function(src, need, amount)
    local d = Players[src]
    if not d or (need ~= 'hunger' and need ~= 'thirst') or type(amount) ~= 'number' then return false end
    changeNeed(d, need, amount)
    syncNeeds(src)
    return true
end)

CreateThread(function()
    while true do
        Wait(Config.NeedsInterval)
        for src, d in pairs(Players) do
            changeNeed(d, 'hunger', -Config.HungerRate)
            changeNeed(d, 'thirst', -Config.ThirstRate)
            syncNeeds(src)
        end
    end
end)

-- Health, death and starvation. 'spawned' stops the creator ped's health being recorded.
local function revive(src, health, coords, fillNeeds)
    local d = Players[src]
    if not d then return false end
    if fillNeeds then d.metadata.hunger, d.metadata.thirst = 100, 100 end -- staff revive: back on full food and water
    d.metadata.dead, d.metadata.health, deadSince[src] = false, health, nil
    sync(src)
    TriggerClientEvent('rsg-core:client:revive', src, health, coords)
    return true
end
exports('Revive', function(src, fillNeeds) return revive(src, Config.ReviveHealth, nil, fillNeeds == true) end)

RegisterNetEvent('rsg-core:server:spawned', function()
    local src = source
    local d = Players[src]
    if not d or spawned[src] then return end
    spawned[src] = true
    if d.metadata.dead then
        deadSince[src] = GetGameTimer()
        TriggerEvent('rsg-core:server:playerDied', src) -- still down from last time: they need a medic too
    end
    -- Server-only event (not a net event), so a client cannot fire it: rsg-anticheat uses it to give movement grace.
    TriggerEvent('rsg-core:server:playerSpawned', src)
end)

-- cause and killer: what the player's own game says, only used where the server itself cannot see it (server/deaths.lua).
RegisterNetEvent('rsg-core:server:died', function(cause, killer)
    local src = source
    local d = Players[src]
    if not d or not spawned[src] or d.metadata.dead then return end
    -- The client only reports a death; believe it when the server sees the ped down as well. Without this a player
    -- could report a death, wait out the timer and respawn at the hospital as a free teleport, heal and needs refill.
    local ped = GetPlayerPed(src)
    if ped == 0 or GetEntityHealth(ped) > 105 then
        Wait(1500) -- the health may not have reached the server yet
        ped = GetPlayerPed(src)
        if Players[src] ~= d or d.metadata.dead then return end
        local health = ped ~= 0 and GetEntityHealth(ped) or 0
        if health > 105 then
            if GetResourceState('rsg-anticheat') == 'started' then exports['rsg-anticheat']:Flag(src, 'fake_death', ('reported death at health %d'):format(health)) end
            return
        end
    end
    d.metadata.dead, d.metadata.health, deadSince[src] = true, 0, GetGameTimer()
    sync(src)
    save(src)
    TriggerEvent('rsg-core:server:playerDied', src) -- server-only, after the checks above (rsg-medic sends help)
    RSGDeaths.record(src, cause, killer)
end)

RegisterNetEvent('rsg-core:server:respawn', function()
    local src = source
    local d = Players[src]
    if not d or not d.metadata.dead or not deadSince[src] then return end
    if GetGameTimer() - deadSince[src] < Config.RespawnSeconds * 1000 then return end
    d.metadata.hunger = math.max(d.metadata.hunger, Config.RespawnNeeds)
    d.metadata.thirst = math.max(d.metadata.thirst, Config.RespawnNeeds)
    local h = Config.Hospital
    revive(src, Config.MaxHealth, { x = h.x, y = h.y, z = h.z, w = h.w })
    TriggerEvent('rsg-core:server:respawned', src) -- server-only, like playerSpawned
    RSGLog('core', 'respawn', { src = src, title = 'Player respawned at the hospital', level = 'info' })
end)

CreateThread(function()
    while true do
        Wait(2000)
        for src, d in pairs(Players) do
            if spawned[src] and not d.metadata.dead then
                local health = GetEntityHealth(GetPlayerPed(src))
                if health > 100 then d.metadata.health = health end
            end
        end
    end
end)

CreateThread(function()
    while true do
        Wait(Config.StarveInterval)
        for src, d in pairs(Players) do
            local empty = (d.metadata.hunger <= 0 and 1 or 0) + (d.metadata.thirst <= 0 and 1 or 0)
            if empty > 0 and spawned[src] and not d.metadata.dead then
                RSGDeaths.starving(src)
                TriggerClientEvent('rsg-core:client:starve', src, empty * Config.StarveDamage)
            end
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
    loading[source] = nil
    logout(source)
end)

AddEventHandler('onResourceStop', function(name)
    if name == GetCurrentResourceName() then
        for src in pairs(Players) do save(src) end
    end
end)

-- Kills a player for staff, so the death log says who did it. by: server ID of the staff member, 0 for the console.
local function kill(id, by)
    if not Players[id] or not spawned[id] or Players[id].metadata.dead then return false end
    RSGDeaths.staff(id, by)
    TriggerClientEvent('rsg-core:client:kill', id)
    return true
end
exports('Kill', kill)

local function reply(src, msg, kind)
    if src == 0 then print(msg) else TriggerClientEvent('rsg-core:client:notify', src, msg, kind or (msg == L('done') and 'success' or 'warn')) end
end

-- Restricted commands: grant with "add_ace group.admin command allow" in server.cfg.
RegisterCommand('givemoney', function(src, a)
    local id, amount = tonumber(a[1]), math.tointeger(tonumber(a[3]))
    local ok = id and positive(amount) and money(id, a[2], amount, 'admin', 'rsg-core')
    if ok then
        RSGLog('core', 'givemoney', { src = src > 0 and src or nil, target = id, title = 'Admin gave money', level = 'admin',
            text = src == 0 and 'Run from the server console.' or nil, fields = { { name = 'Account', value = tostring(a[2]) }, { name = 'Amount', value = '$' .. amount } } })
    end
    reply(src, ok and L('done') or L('usage', '/givemoney [id] [cash|bank] [amount]'))
end, true)

RegisterCommand('setjob', function(src, a)
    local ok, err = RSGJobs.set(tonumber(a[1]), a[2], math.tointeger(tonumber(a[3] or 0)))
    reply(src, ok and L('done') or err == 'max_jobs' and L('job_max', Config.MultiJob.MaxJobs) or L('usage', '/setjob [id] [job] [grade]'))
end, true)

-- Admin: /addjob [id] [job] [grade] gives an extra job without switching to it, /removejob [id] [job] takes one away.
RegisterCommand('addjob', function(src, a)
    local ok, err = RSGJobs.add(tonumber(a[1]), a[2], math.tointeger(tonumber(a[3] or 0)))
    reply(src, ok and L('done') or err == 'max_jobs' and L('job_max', Config.MultiJob.MaxJobs) or L('usage', '/addjob [id] [job] [grade]'))
end, true)
RegisterCommand('removejob', function(src, a)
    local ok = RSGJobs.remove(tonumber(a[1]), a[2])
    reply(src, ok and L('done') or L('usage', '/removejob [id] [job]'))
end, true)

-- Admin: /revive [id], or yourself with no id.
RegisterCommand('revive', function(src, a)
    local id = math.tointeger(tonumber(a[1] or src))
    local ok = id and revive(id, Config.MaxHealth, nil, true)
    reply(src, ok and L('done') or L('usage', '/revive [id]'))
end, true)

-- Admin: /kill [id], or yourself with no id. The client reports the death as usual.
RegisterCommand('kill', function(src, a)
    local id = math.tointeger(tonumber(a[1] or src))
    local ok = id and kill(id, src)
    reply(src, ok and L('done') or L('usage', '/kill [id]'))
end, true)

-- Admin: /tpm teleports you to your map waypoint.
RegisterCommand('tpm', function(src)
    if src == 0 then return print('/tpm can only be used in game') end
    TriggerClientEvent('rsg-core:client:tpm', src)
end, true)

-- Medics act on the closest player; the server picks the target.
local medicAt = {} -- [src] = time of the last /medrevive or /medheal
AddEventHandler('rsg-core:server:playerUnloaded', function(src) medicAt[src] = nil end)

local function patient(src, wantDead)
    local medic = Players[src]
    if not medic or not Config.MedicJobs[medic.job.name] then return nil, 'not_medic' end
    if medic.metadata.dead then return nil, 'no_patient' end
    if Config.MedicDutyOnly and GetResourceState('rsg-medic') == 'started' and not exports['rsg-medic']:IsOnDuty(src) then return nil, 'medic_duty' end
    local wait = medicAt[src] and Config.MedicCooldown - (os.time() - medicAt[src]) or 0
    if wait > 0 then return nil, 'medic_wait', wait end
    local pos, best, dist = GetEntityCoords(GetPlayerPed(src)), nil, Config.MedicDistance
    for id, d in pairs(Players) do
        if id ~= src and spawned[id] and d.metadata.dead == wantDead and GetPlayerRoutingBucket(id) == GetPlayerRoutingBucket(src) then
            local away = #(pos - GetEntityCoords(GetPlayerPed(id)))
            if away <= dist then best, dist = id, away end
        end
    end
    return best, 'no_patient'
end

local function medicLog(src, id, title)
    if Config.LogMedic then RSGLog('core', 'medic', { src = src, target = id, title = title, level = 'info' }) end
end

RegisterCommand('medrevive', function(src)
    local id, err, arg = patient(src, true)
    if not id then return reply(src, L(err, arg)) end
    medicAt[src] = os.time()
    revive(id, Config.ReviveHealth)
    medicLog(src, id, 'Player revived by a medic')
    reply(src, L('done'))
end, false)

RegisterCommand('medheal', function(src)
    local id, err, arg = patient(src, false)
    if not id then return reply(src, L(err, arg)) end
    medicAt[src] = os.time()
    Players[id].metadata.health = Config.MaxHealth
    TriggerClientEvent('rsg-core:client:heal', id, Config.MaxHealth)
    medicLog(src, id, 'Player healed by a medic')
    reply(src, L('done'))
end, false)
