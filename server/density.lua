local KEYS = { 'traffic', 'parked', 'pedestrians', 'scenario', 'animals' }
local density = {}

local function clamp(v) return math.max(0.0, math.min(100.0, v)) end

-- The config values first; the saved ones (table rsg_core_settings) replace them once the database is ready.
local function defaults()
    for _, k in ipairs(KEYS) do density[k] = clamp(tonumber(Config.Density[k]) or 100.0) end
end
defaults()

local function save()
    if not Config.DensityPersist then return end
    MySQL.update('INSERT INTO rsg_core_settings (name, value) VALUES (?, ?) ON DUPLICATE KEY UPDATE value = VALUES(value)', { 'density', json.encode(density) })
end

local function publish()
    save()
    TriggerClientEvent('rsg-core:client:density', -1, density)
end

MySQL.ready(function()
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS rsg_core_settings (
        name VARCHAR(40) NOT NULL PRIMARY KEY,
        value TEXT NOT NULL
    )]])
    if not Config.DensityPersist then return end
    local raw = MySQL.scalar.await('SELECT value FROM rsg_core_settings WHERE name = ?', { 'density' })
    if not raw then
        -- One-time move from the old key-value store (earlier versions kept the values there; server state belongs in SQL).
        raw = GetResourceKvpString('density')
        if raw then
            DeleteResourceKvp('density')
            MySQL.update('INSERT INTO rsg_core_settings (name, value) VALUES (?, ?) ON DUPLICATE KEY UPDATE value = VALUES(value)', { 'density', raw })
        end
    end
    local ok, saved = pcall(json.decode, raw or '{}')
    if not ok or type(saved) ~= 'table' then return end
    for _, k in ipairs(KEYS) do
        local v = tonumber(saved[k])
        if v then density[k] = clamp(v) end
    end
    TriggerClientEvent('rsg-core:client:density', -1, density)
end)

-- Each client asks once when it starts, so late joiners get the current values (at most once every 5 seconds each).
local asked = {}
RegisterNetEvent('rsg-core:server:requestDensity', function()
    local src, now = source, GetGameTimer()
    if asked[src] and now - asked[src] < 5000 then return end
    asked[src] = now
    TriggerClientEvent('rsg-core:client:density', src, density)
end)
AddEventHandler('playerDropped', function() asked[source] = nil end)

exports('GetDensity', function() return density end)

-- key is one of traffic, parked, pedestrians, scenario, animals or 'all'; percent is 0 to 100.
local function setDensity(key, percent)
    percent = tonumber(percent)
    if not percent then return false end
    percent = clamp(percent)
    if key == 'all' then
        for _, k in ipairs(KEYS) do density[k] = percent end
    elseif density[key] ~= nil then
        density[key] = percent
    else
        return false
    end
    publish()
    return true
end
exports('SetDensity', setDensity)

local function reply(src, msg, kind)
    if src == 0 then print(msg) else TriggerClientEvent('rsg-core:client:notify', src, msg, kind or 'warn') end
end

local function status()
    local v = {}
    for i, k in ipairs(KEYS) do v[i] = math.floor(density[k] + 0.5) end
    return L('density_status', table.unpack(v))
end

-- Admin: /density shows the values, /density [traffic|parked|pedestrians|scenario|animals|all] [0-100] sets one, /density reset restores the config.
RegisterCommand('density', function(src, a)
    local usage = '/density [traffic|parked|pedestrians|scenario|animals|all] [0-100] | reset'
    if not a[1] then return reply(src, status(), 'info') end
    if a[1] == 'reset' then
        defaults()
        publish()
        return reply(src, status(), 'info')
    end
    if not setDensity(a[1], a[2]) then return reply(src, L('usage', usage)) end
    reply(src, status(), 'info')
end, true)
