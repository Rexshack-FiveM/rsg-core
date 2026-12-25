-- Notifications: stacked toasts drawn by the NUI, a history and settings panel (/notifications), do not disturb (/dnd).
-- Other resources use exports['rsg-core']:Notify(...). Plain strings still work, so older scripts need no change.
local cfg = Config.Notify
local ready, queue = false, {}
NotifyPanelOpen = false
local KVP = 'rsg_core_notify'
local prefs = { position = cfg.Position, sound = cfg.Sound, dnd = false }

do
    local raw = GetResourceKvpString(KVP)
    local ok, saved = pcall(json.decode, raw or '{}')
    if ok and type(saved) == 'table' then
        if NotifyPositionOK(saved.position) then prefs.position = saved.position end
        if type(saved.sound) == 'boolean' then prefs.sound = saved.sound end
        if type(saved.dnd) == 'boolean' then prefs.dnd = saved.dnd end
    end
end
if not NotifyPositionOK(prefs.position) then prefs.position = 'top-right' end

local function savePrefs() SetResourceKvp(KVP, json.encode(prefs)) end

local function labels()
    local out = {}
    for _, k in ipairs({ 'notify_title', 'notify_empty', 'notify_clear', 'notify_close', 'notify_dismiss', 'notify_position', 'notify_sound', 'notify_dnd',
        'notify_type_info', 'notify_type_success', 'notify_type_warn', 'notify_type_error', 'notify_pos_top_right', 'notify_pos_top_left',
        'notify_pos_top', 'notify_pos_bottom_right', 'notify_pos_bottom_left', 'notify_pos_bottom' }) do out[k] = L(k) end
    return out
end

local function sendConfig()
    SendNUIMessage({ action = 'notifyConfig', labels = labels(), cfg = prefs, max = cfg.MaxVisible, history = cfg.History, stack = cfg.Stack })
end

-- The NUI page may not have loaded yet (right after a start): hold a few messages until it says it is ready.
local function push(msg)
    if ready then return SendNUIMessage(msg) end
    if #queue < 30 then queue[#queue + 1] = msg end
end

RegisterNUICallback('notifyReady', function(_, cb)
    ready = true
    sendConfig()
    for _, m in ipairs(queue) do SendNUIMessage(m) end
    queue = {}
    cb({})
end)

local function feed(n)
    local msg = n.title and n.description and (n.title .. ': ' .. n.description) or n.title or n.description
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandThefeedPostTicker(false, false)
end

function RSGNotify(data, kind, duration)
    local n = NotifyClean(data, kind, duration)
    if not n then return false end
    if cfg.Mode == 'feed' then feed(n) return true end
    n.duration = n.duration or cfg.Duration[n.type] or 5000
    if n.progress == nil then n.progress = cfg.Progress end
    -- Do not disturb hides info and success pop-ups (they still land in the history). Warnings, errors and priority ones always show.
    n.quiet = prefs.dnd and not n.priority and (n.type == 'info' or n.type == 'success') or nil
    if not n.quiet and prefs.sound and n.sound ~= false and cfg.Sounds then
        local s = cfg.Sounds[n.type]
        if s then PlaySoundFrontend(-1, s[1], s[2], true) end
    end
    push({ action = 'notify', n = n })
    return true
end
exports('Notify', RSGNotify)
RegisterNetEvent('rsg-core:client:notify', function(a, b, c) RSGNotify(a, b, c) end)

local function update(id, data)
    local n = type(id) == 'string' and NotifyClean(data, nil, nil, true)
    if not n then return false end
    push({ action = 'notifyUpdate', id = id:sub(1, 40), n = n })
    return true
end
exports('NotifyUpdate', update)
RegisterNetEvent('rsg-core:client:notifyUpdate', update)

local function dismiss(id)
    if type(id) ~= 'string' then return false end
    push({ action = 'notifyDismiss', id = id:sub(1, 40) })
    return true
end
exports('NotifyDismiss', dismiss)
RegisterNetEvent('rsg-core:client:notifyDismiss', dismiss)

local function clear() push({ action = 'notifyClear' }) end
exports('NotifyClear', clear)
RegisterNetEvent('rsg-core:client:notifyClear', clear)

local function setDnd(on)
    prefs.dnd = on == true
    savePrefs()
    sendConfig()
    return prefs.dnd
end
exports('SetDoNotDisturb', setDnd)
exports('IsDoNotDisturb', function() return prefs.dnd end)

-- The history and settings panel. It keeps push-to-talk working like the job panel does.
local function closePanel()
    if not NotifyPanelOpen then return end
    NotifyPanelOpen = false
    SetNuiFocusKeepInput(false)
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'notifyPanel', open = false })
end

local function openPanel()
    if NotifyPanelOpen then return closePanel() end
    if JobsPanelOpen then return end
    NotifyPanelOpen = true
    SetNuiFocus(true, true)
    SetNuiFocusKeepInput(true)
    sendConfig()
    SendNUIMessage({ action = 'notifyPanel', open = true })
    CreateThread(function()
        while NotifyPanelOpen do
            DisableAllControlActions(0)
            EnableControlAction(0, 249, true) -- push to talk
            Wait(0)
        end
    end)
end
exports('OpenNotifications', openPanel)

RegisterNUICallback('notifyClose', function(_, cb) closePanel() cb({}) end)
RegisterNUICallback('notifySetting', function(data, cb)
    if type(data) == 'table' then
        if data.key == 'position' and NotifyPositionOK(data.value) then prefs.position = data.value
        elseif data.key == 'sound' and type(data.value) == 'boolean' then prefs.sound = data.value
        elseif data.key == 'dnd' and type(data.value) == 'boolean' then prefs.dnd = data.value
        else return cb({}) end
        savePrefs()
    end
    cb({})
end)

if cfg.Command then
    RegisterCommand(cfg.Command, function() if NotifyPanelOpen or not IsNuiFocused() then openPanel() end end, false)
    if cfg.Key then RegisterKeyMapping(cfg.Command, L('notify_title'), 'keyboard', cfg.Key) end
end
if cfg.DndCommand then
    RegisterCommand(cfg.DndCommand, function()
        RSGNotify(setDnd(not prefs.dnd) and L('notify_dnd_on') or L('notify_dnd_off'), 'info', 3000)
    end, false)
end

if cfg.HideInPauseMenu then
    CreateThread(function()
        local hidden = false
        while true do
            Wait(500)
            local p = IsPauseMenuActive()
            if p ~= hidden then hidden = p push({ action = 'notifyVisible', visible = not p }) end
        end
    end)
end

AddEventHandler('rsg-core:client:playerLoaded', function() closePanel() end)
AddEventHandler('onResourceStop', function(name)
    if name == GetCurrentResourceName() and NotifyPanelOpen then SetNuiFocusKeepInput(false) SetNuiFocus(false, false) end
end)
