local KEYS = { 'traffic', 'parked', 'pedestrians', 'scenario', 'animals' }
local density = {}

local function clamp(v) return math.max(0.0, math.min(100.0, v)) end

local function load()
    local saved = Config.DensityPersist and GetResourceKvpString('density')
    saved = saved and json.decode(saved) or {}
    for _, k in ipairs(KEYS) do
        local v = tonumber(saved[k])
        if v == nil then v = tonumber(Config.Density[k]) end
        density[k] = clamp(v or 100.0)
    end
end
load()

local function publish()
    if Config.DensityPersist then SetResourceKvp('density', json.encode(density)) end
    TriggerClientEvent('rsg-core:client:density', -1, density)
end

-- Each client asks once when it starts, so late joiners get the current values.
RegisterNetEvent('rsg-core:server:requestDensity', function()
    TriggerClientEvent('rsg-core:client:density', source, density)
end)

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

local function reply(src, msg)
    if src == 0 then print(msg) else TriggerClientEvent('rsg-core:client:notify', src, msg) end
end

local function status()
    local v = {}
    for i, k in ipairs(KEYS) do v[i] = math.floor(density[k] + 0.5) end
    return L('density_status', table.unpack(v))
end

-- Admin: /density shows the values, /density [traffic|parked|pedestrians|scenario|animals|all] [0-100] sets one, /density reset restores the config.
RegisterCommand('density', function(src, a)
    local usage = '/density [traffic|parked|pedestrians|scenario|animals|all] [0-100] | reset'
    if not a[1] then return reply(src, status()) end
    if a[1] == 'reset' then
        for _, k in ipairs(KEYS) do density[k] = clamp(tonumber(Config.Density[k]) or 100.0) end
        publish()
        return reply(src, status())
    end
    if not setDensity(a[1], a[2]) then return reply(src, L('usage', usage)) end
    reply(src, status())
end, true)
