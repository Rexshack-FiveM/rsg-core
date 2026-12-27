-- Shared Discord webhook sender. Every RSG resource logs through exports['rsg-core']:Log(channel, event, options).
-- Entries are turned into embeds straight away, queued per webhook and sent in batches.
local C = Config.Webhooks
local COLORS = { info = 0x5B8DEF, success = 0x34D399, warn = 0xFBBF24, alert = 0xF87171, admin = 0xA78BFA }
local ZW = '\226\128\139' -- zero width space: stops @everyone and @here from ever pinging
local queues, blocked, inflight, dropped, warned = {}, {}, {}, {}, {}

local function now() return GetGameTimer() end

-- Cuts a string to n bytes without splitting a UTF-8 character.
local function cut(s, n)
    if #s <= n then return s end
    local p = n - 3
    while p > 0 and (s:byte(p + 1) or 0) & 0xC0 == 0x80 do p = p - 1 end
    return s:sub(1, p) .. '...'
end

local function clean(s, n)
    s = tostring(s == nil and '' or s)
    if not utf8.len(s) then s = s:gsub('[\128-\255]', '?') end
    s = s:gsub('[%z\1-\9\11-\31\127]', ''):gsub('@', '@' .. ZW)
    return cut(s, n)
end

-- For names typed by players: also neutralises Discord markdown.
local function esc(s) return (clean(s, 100):gsub('([\\*_`~|>])', '\\%1')) end

local function validUrl(u)
    return u:match('^https://discord%.com/api/webhooks/%d+/[%w_%-]+[%?]?[%w_=&%-]*$')
        or u:match('^https://discordapp%.com/api/webhooks/%d+/[%w_%-]+[%?]?[%w_=&%-]*$')
        or u:match('^https://ptb%.discord%.com/api/webhooks/%d+/[%w_%-]+[%?]?[%w_=&%-]*$')
        or u:match('^https://canary%.discord%.com/api/webhooks/%d+/[%w_%-]+[%?]?[%w_=&%-]*$')
end

local function urlFor(channel)
    local u = GetConvar('rsg_webhook_' .. channel, '')
    if u == '' and C.Legacy[channel] then u = GetConvar(C.Legacy[channel], '') end
    if u == '' then u = GetConvar('rsg_webhook', '') end
    if u == '' then return nil end
    if not validUrl(u) then
        if not warned[channel] then
            warned[channel] = true
            print(('[rsg-core] The webhook for channel "%s" is not a Discord webhook URL, so it is ignored.'):format(channel))
        end
        return nil
    end
    return u
end

local function role()
    local r = GetConvar('rsg_webhook_role', '')
    return r:match('^%d+$') and r or nil
end

-- One block of text describing a player: name, character, job, Discord, license and position.
local function who(src)
    local name = GetPlayerName(src)
    if not name then return nil end
    local lines = { ('**%s** [%d]'):format(esc(name), src) }
    local d = RSGPlayers and RSGPlayers[src]
    if d and d.charinfo then
        lines[#lines + 1] = ('Character: %s %s (`%s`)'):format(esc(d.charinfo.firstname), esc(d.charinfo.lastname), clean(d.citizenid, 12))
    end
    if d and d.job then lines[#lines + 1] = ('Job: %s (grade %s)'):format(esc(d.job.label), tostring(d.job.grade)) end
    if C.IncludeDiscord then
        local id = GetPlayerIdentifierByType(src, 'discord')
        if id then lines[#lines + 1] = ('Discord: <@%s>'):format((id:gsub('%D', ''))) end
    end
    if C.IncludeIdentifiers then
        local lic = GetPlayerIdentifierByType(src, 'license2') or GetPlayerIdentifierByType(src, 'license')
        if lic then lines[#lines + 1] = ('License: `%s`'):format((clean(lic, 60):gsub('`', ''))) end
    end
    if C.IncludeCoords then
        local ped = GetPlayerPed(src)
        if ped and ped ~= 0 then
            local c = GetEntityCoords(ped)
            if #c > 1.0 then lines[#lines + 1] = ('Location: %.1f, %.1f, %.1f'):format(c.x, c.y, c.z) end
        end
    end
    return table.concat(lines, '\n')
end

local function size(e)
    local n = #(e.title or '') + #(e.description or '') + #(e.footer and e.footer.text or '')
    for _, f in ipairs(e.fields or {}) do n = n + #f.name + #f.value end
    return n
end

local function build(channel, event, o)
    local fields = {}
    if type(o.src) == 'number' and o.src > 0 then
        local v = who(o.src)
        if v then fields[#fields + 1] = { name = 'Player', value = cut(v, 1024), inline = false } end
    end
    if type(o.target) == 'number' and o.target > 0 then
        local v = who(o.target)
        if v then fields[#fields + 1] = { name = clean(o.targetName or 'Target', 256), value = cut(v, 1024), inline = false } end
    end
    if type(o.fields) == 'table' then
        for _, f in ipairs(o.fields) do
            if #fields >= 25 then break end
            if type(f) == 'table' and f.name ~= nil and f.value ~= nil then
                fields[#fields + 1] = { name = clean(f.name, 256), value = clean(f.value, 1024), inline = f.inline ~= false }
                if fields[#fields].value == '' then fields[#fields].value = '-' end
            end
        end
    end
    local server = GetConvar('sv_projectName', '')
    local e = {
        title = clean(o.title or event, 256),
        color = tonumber(o.color) or COLORS[o.level] or COLORS.info,
        fields = fields,
        timestamp = os.date('!%Y-%m-%dT%H:%M:%SZ'),
        footer = { text = clean(('%srsg-%s | %s'):format(server ~= '' and (server:gsub('%^%d', '')) .. ' | ' or '', channel, event), 2048) },
    }
    local text = clean(o.text, 4000)
    if text ~= '' then e.description = text end
    return e
end

local function push(url, embed, ping)
    local q = queues[url]
    if not q then q = {} queues[url] = q end
    if #q >= C.MaxQueue then
        table.remove(q, 1)
        dropped[url] = (dropped[url] or 0) + 1
    end
    q[#q + 1] = { embed = embed, ping = ping, at = now(), tries = 0 }
end

function RSGLog(channel, event, o)
    if not C.Enabled or type(channel) ~= 'string' or type(event) ~= 'string' then return end
    if C.Disabled[channel] or C.Disabled[channel .. ':' .. event] then return end
    local url = urlFor(channel)
    if not url then return end
    if type(o) ~= 'table' then o = {} end
    local ok, embed = pcall(build, channel, event, o)
    if not ok then return print(('[rsg-core] webhook entry %s:%s could not be built: %s'):format(channel, event, tostring(embed))) end
    push(url, embed, o.ping == true or (o.level == 'alert' and C.PingOnAlert))
end
exports('Log', RSGLog)

local function requeue(url, items)
    local q = queues[url]
    for i = #items, 1, -1 do
        if #q < C.MaxQueue then table.insert(q, 1, items[i]) else dropped[url] = (dropped[url] or 0) + 1 end
    end
end

local function send(url)
    local q = queues[url]
    local items, total, ping = {}, 0, false
    while q[1] and #items < 10 do
        local s = size(q[1].embed)
        if #items > 0 and total + s > 5500 then break end
        total = total + s
        ping = ping or q[1].ping
        items[#items + 1] = table.remove(q, 1)
    end
    local embeds = {}
    for i, it in ipairs(items) do embeds[i] = it.embed end
    local body = { username = C.Username, embeds = embeds, allowed_mentions = { parse = {} } }
    if C.Avatar ~= '' then body.avatar_url = C.Avatar end
    local r = ping and role()
    if r then body.content, body.allowed_mentions = '<@&' .. r .. '>', { roles = { r } } end
    if (dropped[url] or 0) > 0 then
        body.content = ((body.content and body.content .. ' ' or '') .. ('%d log entries were dropped because the queue was full.'):format(dropped[url]))
        dropped[url] = nil
    end
    inflight[url] = true
    PerformHttpRequest(url, function(status, text)
        inflight[url] = nil
        if status >= 200 and status < 300 then return end
        if status == 429 then
            local ok, res = pcall(json.decode, text or '{}')
            local wait = ok and type(res) == 'table' and tonumber(res.retry_after) or 5
            blocked[url] = now() + math.ceil(wait * 1000) + 250
            return requeue(url, items)
        end
        if status == 0 or status >= 500 then
            local keep = {}
            for _, it in ipairs(items) do
                it.tries = it.tries + 1
                if it.tries < 3 then keep[#keep + 1] = it end
            end
            blocked[url] = now() + 5000
            return requeue(url, keep)
        end
        -- 400-level: the webhook was deleted or the entry is invalid. Drop this batch and pause that webhook.
        blocked[url] = now() + 300000
        print(('[rsg-core] Discord refused a webhook message (status %s). That webhook is paused for 5 minutes.'):format(status))
    end, 'POST', json.encode(body), { ['Content-Type'] = 'application/json' })
end

CreateThread(function()
    while true do
        Wait(1000)
        local t = now()
        for url, q in pairs(queues) do
            if #q > 0 and not inflight[url] and t >= (blocked[url] or 0) then
                if #q >= 10 or t - q[1].at >= C.BatchSeconds * 1000 then send(url) end
            end
        end
    end
end)

---------------------------------------------------------------- core events
local dropping = {}

if C.LogConnections then
    AddEventHandler('playerConnecting', function()
        local src = source
        RSGLog('core', 'connect', { src = src, title = 'Player connecting', level = 'info' })
    end)
end

-- Registered before rsg-core's own handler, so the character is still known here.
AddEventHandler('playerDropped', function(reason)
    local src = source
    dropping[src] = true
    SetTimeout(2000, function() dropping[src] = nil end)
    if C.LogConnections then
        RSGLog('core', 'leave', { src = src, title = 'Player left', text = 'Reason: ' .. clean(reason, 200), level = 'info' })
    end
end)

AddEventHandler('rsg-core:server:playerLoaded', function(src, d)
    RSGLog('core', 'login', { src = src, title = 'Character loaded', level = 'success', fields = {
        { name = 'Cash', value = '$' .. tostring(d.money.cash) }, { name = 'Bank', value = '$' .. tostring(d.money.bank) } } })
end)

AddEventHandler('rsg-core:server:playerUnloaded', function(src)
    if not dropping[src] then RSGLog('core', 'logout', { src = src, title = 'Character logged out', level = 'info' }) end
end)

AddEventHandler('rsg-core:server:moneyChanged', function(src, account, balance, amount, reason, by)
    if C.MoneyMin <= 0 or math.abs(amount) < C.MoneyMin then return end
    RSGLog('core', 'money', {
        src = src, title = amount > 0 and 'Large money gain' or 'Large money loss',
        level = math.abs(amount) >= C.MoneyAlert and 'alert' or 'warn',
        fields = { { name = 'Account', value = account }, { name = 'Change', value = ('%s$%d'):format(amount > 0 and '+' or '-', math.abs(amount)) },
            { name = 'New balance', value = '$' .. tostring(balance) }, { name = 'Reason', value = reason or '-' }, { name = 'By', value = by or '-' } },
    })
end)

local function resourceEvent(name, event, title, level)
    if not C.LogResources or name:sub(1, #C.LogResources) ~= C.LogResources then return end
    RSGLog('core', event, { title = title, text = '`' .. clean(name, 60):gsub('`', '') .. '`', level = level })
end
AddEventHandler('onResourceStart', function(name) resourceEvent(name, 'resource', 'Resource started', 'success') end)
AddEventHandler('onResourceStop', function(name) resourceEvent(name, 'resource', 'Resource stopped', 'warn') end)

---------------------------------------------------------------- test command
local function reply(src, msg)
    if src == 0 then print('[rsg-core] ' .. msg) else TriggerClientEvent('rsg-core:client:notify', src, msg, 'info') end
end

-- /webhooktest [channel]: sends a test entry to one channel, or to all of them.
RegisterCommand('webhooktest', function(src, args)
    if src ~= 0 and not IsPlayerAceAllowed(src, 'rsg.admin') then return end
    local list = args[1] and { args[1] } or C.Channels
    local sent, missing = {}, {}
    for _, ch in ipairs(list) do
        if urlFor(ch) then
            sent[#sent + 1] = ch
            RSGLog(ch, 'test', { src = src > 0 and src or nil, title = 'Webhook test', text = 'This is a test entry from /webhooktest.', level = 'success' })
        else
            missing[#missing + 1] = ch
        end
    end
    reply(src, ('Test sent to: %s. Not configured: %s.'):format(#sent > 0 and table.concat(sent, ', ') or 'none', #missing > 0 and table.concat(missing, ', ') or 'none'))
end, false)

CreateThread(function()
    Wait(3000)
    local n = 0
    for _, ch in ipairs(C.Channels) do if urlFor(ch) then n = n + 1 end end
    print(('[rsg-core] Discord webhooks: %d of %d channels have a webhook. Use /webhooktest to check.'):format(n, #C.Channels))
end)
