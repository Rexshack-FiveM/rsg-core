-- Include with '@rsg-core/shared/callback.lua'. Events are namespaced per resource.
local res = GetCurrentResourceName()
Callback = {}

if IsDuplicityVersion() then
    local handlers, last = {}, {}
    function Callback.register(name, fn) handlers[name] = fn end
    RegisterNetEvent(res .. ':cb:req', function(name, id, ...)
        local src = source
        local fn = handlers[name]
        if not fn then return end
        local key, now = src .. name, GetGameTimer()
        if last[key] and now - last[key] < 100 then
            return TriggerClientEvent(res .. ':cb:res', src, id, false)
        end
        last[key] = now
        local ok, result = pcall(fn, src, ...)
        if not ok then print(('^1[%s] callback %s failed: %s^0'):format(res, name, result)) result = false end
        TriggerClientEvent(res .. ':cb:res', src, id, result)
    end)
    -- Enhanced reuses server IDs, so nothing may survive a disconnect.
    AddEventHandler('playerDropped', function()
        local prefix = tostring(source)
        for name in pairs(handlers) do last[prefix .. name] = nil end
    end)
else
    local pending, nextId = {}, 0
    function Callback.await(name, ...)
        nextId = nextId + 1
        local id, p = nextId, promise.new()
        pending[id] = p
        TriggerServerEvent(res .. ':cb:req', name, id, ...)
        SetTimeout(15000, function()
            if pending[id] then pending[id] = nil p:resolve(false) end
        end)
        return Citizen.Await(p)
    end
    RegisterNetEvent(res .. ':cb:res', function(id, result)
        local p = pending[id]
        if p then pending[id] = nil p:resolve(result) end
    end)
end
