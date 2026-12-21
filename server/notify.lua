-- Notifications from the server. Other resources use the exports; nothing here can be started by a client.
local EVENT = 'rsg-core:client:notify'

local function online(src)
    src = math.tointeger(tonumber(src))
    return src and src > 0 and GetPlayerName(src) ~= nil and src or nil
end

-- Notify(src, data | text, kind, duration): true when it was sent.
local function notify(src, data, kind, duration)
    src = online(src)
    local n = src and NotifyClean(data, kind, duration)
    if not n then return false end
    TriggerClientEvent(EVENT, src, n)
    return true
end
exports('Notify', notify)

-- NotifyMany({ 1, 2, 3 }, data): returns how many players were reached.
exports('NotifyMany', function(list, data, kind, duration)
    if type(list) ~= 'table' then return 0 end
    local n = NotifyClean(data, kind, duration)
    if not n then return 0 end
    local count = 0
    for _, src in ipairs(list) do
        src = online(src)
        if src then TriggerClientEvent(EVENT, src, n) count = count + 1 end
    end
    return count
end)

exports('NotifyAll', function(data, kind, duration)
    local n = NotifyClean(data, kind, duration)
    if not n then return false end
    TriggerClientEvent(EVENT, -1, n)
    return true
end)

-- NotifyJob('police', data, includeHeld): everyone working that job, or with includeHeld everyone who holds it. Returns how many.
exports('NotifyJob', function(job, data, includeHeld)
    if type(job) ~= 'string' then return 0 end
    local n = NotifyClean(data)
    if not n then return 0 end
    local core, count = exports['rsg-core'], 0
    for _, id in ipairs(GetPlayers()) do
        local src = tonumber(id)
        local j = core:GetJob(src)
        if (j and j.name == job) or (includeHeld == true and core:HasJob(src, job, 0)) then
            TriggerClientEvent(EVENT, src, n)
            count = count + 1
        end
    end
    return count
end)

-- Change a notification that is still on screen (a progress bar, a countdown): NotifyUpdate(src, id, { description = '...', value = 60 }).
exports('NotifyUpdate', function(src, id, data)
    src = online(src)
    local n = src and type(id) == 'string' and NotifyClean(data, nil, nil, true)
    if not n then return false end
    TriggerClientEvent('rsg-core:client:notifyUpdate', src, id:sub(1, 40), n)
    return true
end)
exports('NotifyDismiss', function(src, id)
    src = online(src)
    if not src or type(id) ~= 'string' then return false end
    TriggerClientEvent('rsg-core:client:notifyDismiss', src, id:sub(1, 40))
    return true
end)
exports('NotifyClear', function(src)
    src = online(src)
    if not src then return false end
    TriggerClientEvent('rsg-core:client:notifyClear', src)
    return true
end)

-- Staff: /notify [id|all] [info|success|warn|error] [text]
if Config.Notify.AdminCommand then
    RegisterCommand(Config.Notify.AdminCommand, function(src, a)
        local usage = '/' .. Config.Notify.AdminCommand .. ' [id|all] [info|success|warn|error] [text]'
        local kind = a[2] and NotifyTypeAlias[a[2]:lower()]
        local msg = table.concat(a, ' ', kind and 3 or 2)
        local data = { description = msg, type = kind or 'info', priority = true }
        local target = a[1] and a[1]:lower()
        local ok
        if target == 'all' then ok = exports['rsg-core']:NotifyAll(data)
        else ok = target and notify(target, data) end
        if ok and Config.Notify.LogAdmin then
            RSGLog('core', 'notify', { src = src > 0 and src or nil, target = target ~= 'all' and tonumber(target) or nil, title = 'Admin notification', level = 'admin',
                text = src == 0 and 'Run from the server console.' or nil,
                fields = { { name = 'To', value = target == 'all' and 'Everyone' or tostring(target) }, { name = 'Type', value = kind or 'info' }, { name = 'Text', value = msg } } })
        end
        local reply = ok and L('done') or L('usage', usage)
        if src == 0 then print(reply) else TriggerClientEvent(EVENT, src, reply) end
    end, true)
end
