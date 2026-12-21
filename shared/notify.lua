-- Shared by client and server: turns whatever a script passes to Notify into one safe, known table.
-- Nothing else crosses to the NUI: fields are whitelisted, text is length limited, icons and positions come from a fixed list.
NotifyTypeAlias = {
    info = 'info', inform = 'info', primary = 'info',
    success = 'success', ok = 'success',
    warn = 'warn', warning = 'warn',
    error = 'error', danger = 'error', fail = 'error',
}
NotifyIcons = {}
for _, name in ipairs({ 'info', 'success', 'warn', 'error', 'bell', 'money', 'car', 'briefcase', 'heart', 'phone', 'mail', 'lock', 'star', 'shield' }) do NotifyIcons[name] = true end
NotifyPositions = {}
for _, name in ipairs({ 'top-right', 'top-left', 'top', 'bottom-right', 'bottom-left', 'bottom' }) do NotifyPositions[name] = true end
function NotifyPositionOK(p) return type(p) == 'string' and NotifyPositions[p] == true end

local function text(v, max)
    if type(v) == 'number' then v = tostring(v) end
    if type(v) ~= 'string' then return nil end
    v = v:gsub('[\0-\8\11\12\14-\31]', '')
    if v == '' then return nil end
    if #v > max then
        local ok, cut = pcall(utf8.offset, v, max + 1)
        v = v:sub(1, (ok and cut or max + 1) - 1)
    end
    return v
end

-- data: a string, or a table { id, title, description (or text / message), type, duration, icon, position, sound, priority, progress, value }
-- kind and duration are shortcuts for plain strings: Notify('Saved', 'success', 3000).
-- partial: for updates, where every field is optional. Returns nil when there is nothing to show.
function NotifyClean(data, kind, duration, partial)
    if type(data) == 'string' or type(data) == 'number' then
        data = { description = tostring(data), type = kind, duration = duration }
    elseif type(data) == 'table' then
        if type(kind) == 'string' and data.type == nil then data = setmetatable({ type = kind }, { __index = data }) end
        if tonumber(duration) and data.duration == nil then data = setmetatable({ duration = duration }, { __index = data }) end
    else
        return nil
    end
    local out = {
        id = text(data.id, 40),
        title = text(data.title, 60),
        description = text(data.description or data.text or data.message or data.msg, 300),
        icon = type(data.icon) == 'string' and NotifyIcons[data.icon:lower()] and data.icon:lower() or nil,
        position = NotifyPositionOK(data.position) and data.position or nil,
    }
    out.type = type(data.type) == 'string' and NotifyTypeAlias[data.type:lower()] or nil
    local d = tonumber(data.duration)
    if d then out.duration = math.floor(math.max(0, math.min(d, 120000))) end
    local v = tonumber(data.value)
    if v then out.value = math.floor(math.max(0, math.min(v, 100))) end
    if type(data.sound) == 'boolean' then out.sound = data.sound end
    if type(data.priority) == 'boolean' then out.priority = data.priority end
    if type(data.progress) == 'boolean' then out.progress = data.progress end
    if not partial then
        if not out.title and not out.description then return nil end
        out.type = out.type or 'info'
    end
    return out
end
