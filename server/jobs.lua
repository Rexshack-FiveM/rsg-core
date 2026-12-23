-- Multi job: a character holds several jobs (player.jobs = { [name] = grade }) and works one of them (player.job).
-- Everything else in the framework keeps reading player.job, so nothing else has to change.
local Players, sync = RSGPlayers, RSGSync
local default = Config.DefaultJob.name
local switchedAt = {} -- [src] = os.time() of the last switch; cleared on logout because server IDs are reused
RSGJobs = {}

-- Cleans the job list of a loaded character: unknown jobs and grades are dropped, the working job is always held. A working job or
-- grade that is no longer in the config becomes the default job.
function RSGNormaliseJobs(d)
    local held = {}
    if type(d.jobs) == 'table' then
        for name, grade in pairs(d.jobs) do
            local job, g = Config.Jobs[name], math.tointeger(tonumber(grade))
            if name ~= default and job and g and job.grades[g] then held[name] = g end
        end
    end
    local cur = d.job
    if not cur or cur.name ~= default then
        local job, g = cur and Config.Jobs[cur.name], cur and math.tointeger(tonumber(cur.grade))
        if job and held[cur.name] == nil and g and job.grades[g] then held[cur.name] = g end
        g = cur and held[cur.name]
        if g then cur.grade = g
        else d.job = { name = default, label = Config.DefaultJob.label, grade = Config.DefaultJob.grade } end
    end
    d.jobs = held
end

function RSGJobsLeft(src) switchedAt[src] = nil end

local function count(d)
    local n = 0
    for _ in pairs(d.jobs) do n = n + 1 end
    return n
end

-- Server-only event for resources that keep a staff list (rsg-jobcentre): the jobs held, or a grade, changed.
local function heldChanged(src) TriggerEvent('rsg-core:server:heldJobsChanged', src) end

-- Makes a job the one the player is working.
local function activate(src, d, name, grade)
    local job, old = Config.Jobs[name], d.job
    d.job = { name = name, label = job.label, grade = grade }
    sync(src)
    TriggerEvent('rsg-core:server:jobChanged', src, d.job, old)
    RSGLog('core', 'job', { src = src, title = 'Job changed', level = 'info', fields = {
        { name = 'From', value = old and ('%s (%s)'):format(old.label, old.grade) or '-' }, { name = 'To', value = ('%s (%s)'):format(job.label, grade) },
        { name = 'Held', value = tostring(count(d)) .. '/' .. Config.MultiJob.MaxJobs } } })
end

local function valid(src, name, grade)
    local d, job = Players[src], type(name) == 'string' and Config.Jobs[name]
    grade = math.tointeger(tonumber(grade))
    if not d or not job or not grade or not job.grades[grade] then return nil end
    return d, grade
end

-- Sets the working job and holds it. Setting the default job leaves the job being worked (the other jobs are kept).
function RSGJobs.set(src, name, grade)
    local d, g = valid(src, name, grade)
    if not d then return false, 'err_job' end
    if name == default then
        if d.job and d.jobs[d.job.name] then d.jobs[d.job.name] = nil end
    else
        if d.jobs[name] == nil and count(d) >= Config.MultiJob.MaxJobs then return false, 'max_jobs' end
        d.jobs[name] = g
    end
    activate(src, d, name, g)
    heldChanged(src)
    return true
end

-- Holds an extra job without switching to it (a new grade for a job already held updates it).
function RSGJobs.add(src, name, grade)
    local d, g = valid(src, name, grade)
    if not d or name == default then return false, 'err_job' end
    if d.jobs[name] == nil and count(d) >= Config.MultiJob.MaxJobs then return false, 'max_jobs' end
    d.jobs[name] = g
    if d.job and d.job.name == name then activate(src, d, name, g) else sync(src) end
    RSGLog('core', 'job', { src = src, title = 'Job added', level = 'info', fields = { { name = 'Job', value = ('%s (%s)'):format(Config.Jobs[name].label, g) } } })
    heldChanged(src)
    return true
end

function RSGJobs.remove(src, name)
    local d = Players[src]
    if not d or type(name) ~= 'string' or d.jobs[name] == nil then return false end
    d.jobs[name] = nil
    if d.job and d.job.name == name then
        activate(src, d, default, Config.DefaultJob.grade)
    else
        sync(src)
    end
    RSGLog('core', 'job', { src = src, title = 'Job removed', level = 'info', fields = { { name = 'Job', value = Config.Jobs[name] and Config.Jobs[name].label or name } } })
    heldChanged(src)
    return true
end

-- Works a job the player already holds (or the default one).
function RSGJobs.switch(src, name)
    local d = Players[src]
    if not d or type(name) ~= 'string' then return false end
    if d.job and d.job.name == name then return true end
    if name == default then return activate(src, d, default, Config.DefaultJob.grade) or true end
    local g = d.jobs[name]
    if not g or not Config.Jobs[name] or not Config.Jobs[name].grades[g] then return false end
    activate(src, d, name, g)
    return true
end

function RSGJobs.list(src)
    local d = Players[src]
    if not d then return {} end
    local out = {}
    local function entry(name, grade)
        local job = Config.Jobs[name]
        out[#out + 1] = { name = name, label = job.label, grade = grade, gradeLabel = job.grades[grade], active = d.job and d.job.name == name or false }
    end
    entry(default, Config.DefaultJob.grade)
    local names = {}
    for name in pairs(d.jobs) do names[#names + 1] = name end
    table.sort(names)
    for _, name in ipairs(names) do entry(name, d.jobs[name]) end
    return out
end

-- Exports return one value (true or false); JobLimitReached tells a caller why a new job was refused.
exports('SetJob', function(src, name, grade) return (RSGJobs.set(src, name, grade)) end)
exports('AddJob', function(src, name, grade) return (RSGJobs.add(src, name, grade)) end)
exports('JobLimitReached', function(src, name)
    local d = Players[src]
    return d ~= nil and name ~= default and d.jobs[name] == nil and count(d) >= Config.MultiJob.MaxJobs
end)
exports('RemoveJob', RSGJobs.remove)
exports('SwitchJob', RSGJobs.switch)
exports('GetPlayerJobs', RSGJobs.list)
exports('HasJob', function(src, name, minGrade)
    local d = Players[src]
    local g = d and d.jobs[name]
    return g ~= nil and g >= (tonumber(minGrade) or 0)
end)

-- ===== The job panel (client/jobs.lua) =====
local function panel(src)
    local d = Players[src]
    return { ok = true, jobs = RSGJobs.list(src), max = Config.MultiJob.MaxJobs, held = d and count(d) or 0, canQuit = Config.MultiJob.AllowQuit }
end

Callback.register('jobs', function(src)
    if not Players[src] then return { ok = false, err = 'err_generic' } end
    return panel(src)
end)

Callback.register('switchJob', function(src, name)
    local d = Players[src]
    if not d then return { ok = false, err = 'err_generic' } end
    if d.metadata.dead then return { ok = false, err = 'job_dead' } end
    if d.job and d.job.name == name then return panel(src) end
    local now = os.time()
    local wait = (switchedAt[src] or 0) + Config.MultiJob.SwitchCooldown - now
    if wait > 0 then return { ok = false, err = 'job_cooldown', wait = wait } end
    if not RSGJobs.switch(src, name) then return { ok = false, err = 'err_job' } end
    switchedAt[src] = now
    return panel(src)
end)

Callback.register('quitJob', function(src, name)
    if not Config.MultiJob.AllowQuit or not Players[src] then return { ok = false, err = 'err_generic' } end
    if not RSGJobs.remove(src, name) then return { ok = false, err = 'err_job' } end
    return panel(src)
end)
