-- The job panel (/jobs): list the jobs the character holds, work one of them, or quit one.
local isOpen = false
local core = exports['rsg-core']

local function labels()
    local out = {}
    for _, k in ipairs({ 'jobs_title', 'jobs_active', 'jobs_switch', 'jobs_quit', 'jobs_slots', 'jobs_sure', 'jobs_yes', 'jobs_no', 'jobs_close', 'err_generic', 'err_job',
        'job_dead', 'job_cooldown' }) do out[k] = L(k) end
    return out
end

local function close()
    if not isOpen then return end
    isOpen = false
    JobsPanelOpen = false
    SetNuiFocusKeepInput(false)
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'hide' })
end

local function open()
    if isOpen then return close() end
    if NotifyPanelOpen then return end
    if not core:GetPlayerData() or IsEntityDead(PlayerPedId()) then return end
    local res = Callback.await('jobs')
    if not res or not res.ok then return core:Notify(L('err_generic'), 'error') end
    isOpen = true
    JobsPanelOpen = true
    SetNuiFocus(true, true)
    SetNuiFocusKeepInput(true) -- voice chat keeps working
    SendNUIMessage({ action = 'open', labels = labels(), data = res })
    CreateThread(function()
        while isOpen do
            DisableAllControlActions(0)
            EnableControlAction(0, 249, true) -- push to talk
            Wait(0)
        end
    end)
end

RegisterNUICallback('close', function(_, cb) close() cb({}) end)

RegisterNUICallback('switch', function(data, cb)
    local name = type(data) == 'table' and data.name
    if type(name) ~= 'string' then return cb({ ok = false }) end
    local res = Callback.await('switchJob', name) or { ok = false, err = 'err_generic' }
    if res.ok then
        for _, j in ipairs(res.jobs) do if j.active then core:Notify({ description = L('job_now', j.label), type = 'success', icon = 'briefcase' }) end end
    end
    cb(res)
end)

RegisterNUICallback('quit', function(data, cb)
    local name = type(data) == 'table' and data.name
    if type(name) ~= 'string' then return cb({ ok = false }) end
    cb(Callback.await('quitJob', name) or { ok = false, err = 'err_generic' })
end)

if Config.MultiJob.Command then
    RegisterCommand(Config.MultiJob.Command, function() if isOpen or not IsNuiFocused() then open() end end, false)
    if Config.MultiJob.Key then RegisterKeyMapping(Config.MultiJob.Command, L('jobs_title'), 'keyboard', Config.MultiJob.Key) end
end
exports('OpenJobs', open)

AddEventHandler('onResourceStop', function(name)
    if name == GetCurrentResourceName() and isOpen then SetNuiFocusKeepInput(false) SetNuiFocus(false, false) end
end)
AddEventHandler('rsg-core:client:playerLoaded', function() close() end)
