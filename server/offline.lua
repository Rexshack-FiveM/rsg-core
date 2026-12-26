-- Changes to characters nobody is playing (used by rsg-admin). A character that is being loaded or played is never touched here,
-- and Login waits for a change that is going on, so neither side can overwrite the other.
local Players = RSGPlayers
local editing, joining, left = RSGOffline.editing, RSGOffline.joining, RSGOffline.left
local default = Config.DefaultJob.name
local SETTLE = 5000 -- ms after a logout in which the last save may still be on its way

local function online(cid)
    for _, d in pairs(Players) do if d.citizenid == cid then return true end end
    return joining[cid] == true
end

-- fn(d) changes the record and returns true, or false and an error key.
local function change(cid, fn)
    if type(cid) ~= 'string' then return false, 'not_found' end
    if online(cid) then return false, 'online' end
    if editing[cid] or (left[cid] and GetGameTimer() - left[cid] < SETTLE) then return false, 'busy' end
    left[cid], editing[cid] = nil, true
    local ok, done, err = pcall(function()
        local raw = MySQL.scalar.await('SELECT data FROM rsg_characters WHERE citizenid = ?', { cid })
        local d = raw and json.decode(raw)
        if type(d) ~= 'table' then return false, 'not_found' end
        local changed, why = fn(d)
        if not changed then return false, why end
        if MySQL.update.await('UPDATE rsg_characters SET data = ? WHERE citizenid = ?', { json.encode(d), cid }) ~= 1 then return false, 'not_found' end
        return true
    end)
    editing[cid] = nil
    if not ok then
        print(('^1[rsg-core] changing character %s failed: %s^0'):format(cid, tostring(done)))
        return false, 'failed'
    end
    return done, err
end

local ACCOUNTS = { cash = true, bank = true, dirty = true }
local function money(cid, account, amount, reason, by)
    if not ACCOUNTS[account] or math.type(amount) ~= 'integer' or amount == 0 then return false, 'invalid' end
    local ok, err = change(cid, function(d)
        local after = (math.tointeger(d.money[account]) or 0) + amount
        if after < 0 or after > Config.MaxBalance then return false, 'funds' end
        d.money[account] = after
        return true
    end)
    if ok then TriggerEvent('rsg-core:server:offlineMoneyChanged', cid, account, amount, type(reason) == 'string' and reason:sub(1, 40) or nil, by) end
    return ok, err
end
-- amount: a whole number, negative takes money away.
exports('OfflineMoney', function(cid, account, amount, reason) return money(cid, account, amount, reason, GetInvokingResource()) end)

-- Pays a character who may have left while the calling resource waited for the database. Whoever plays it gets the money at once; otherwise it
-- goes into the saved record, which has to wait a few seconds for the last save or a login. The caller does not wait for that.
-- Returns true when it is paid or on its way, false when the arguments are wrong or the account is full.
exports('PayCharacter', function(cid, account, amount, reason)
    if type(cid) ~= 'string' or not ACCOUNTS[account] or math.type(amount) ~= 'integer' or amount < 1 then return false end
    local by = GetInvokingResource()
    local function now() -- true or false when somebody plays the character, else nil
        for src, d in pairs(Players) do if d.citizenid == cid then return RSGAddMoney(src, account, amount, reason, by) end end
    end
    local paid = now()
    if paid ~= nil then return paid end
    CreateThread(function()
        local to, err = RSGIsDirty(reason) and 'dirty' or account, nil
        for _ = 1, 20 do
            local ok = now()
            if ok == nil then ok, err = money(cid, to, amount, reason, by) else err = 'funds' end
            if ok then return end
            if err ~= 'busy' and err ~= 'online' then break end
            Wait(2000)
        end
        print(('^1[rsg-core] $%d (%s) for %s could not be paid: %s^0'):format(amount, tostring(reason), cid, tostring(err)))
        exports['rsg-core']:Log('core', 'unpaid', { title = 'Money could not be paid', level = 'alert', fields = { { name = 'Citizen ID', value = cid },
            { name = 'Amount', value = '$' .. amount }, { name = 'Reason', value = tostring(reason) } } })
    end)
    return true
end)

-- mode: 'set' (working job, also held), 'add' (held) or 'remove'.
exports('OfflineJob', function(cid, mode, name, grade)
    local job = type(name) == 'string' and Config.Jobs[name]
    grade = math.tointeger(grade)
    if mode ~= 'remove' and (not job or not grade or not job.grades[grade]) then return false, 'invalid' end
    return change(cid, function(d)
        RSGNormaliseJobs(d)
        local function work(to, g) d.job = { name = to, label = Config.Jobs[to] and Config.Jobs[to].label or Config.DefaultJob.label, grade = g } end
        if mode == 'remove' then
            if type(name) ~= 'string' or d.jobs[name] == nil then return false, 'not_held' end
            d.jobs[name] = nil
            if d.job.name == name then work(default, Config.DefaultJob.grade) end
            return true
        end
        if mode ~= 'set' and mode ~= 'add' then return false, 'invalid' end
        if name == default then
            if mode == 'add' then return false, 'invalid' end
            d.jobs[d.job.name] = nil
            work(default, grade)
            return true
        end
        local held = 0
        for _ in pairs(d.jobs) do held = held + 1 end
        if d.jobs[name] == nil and held >= Config.MultiJob.MaxJobs then return false, 'max_jobs' end
        d.jobs[name] = grade
        if mode == 'set' or d.job.name == name then work(name, grade) end
        return true
    end)
end)
