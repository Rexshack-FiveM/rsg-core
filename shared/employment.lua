-- Server-side helper for the job centre. Include it with '@rsg-core/shared/employment.lua' in server_scripts.
-- When rsg-jobcentre is not running both functions do nothing, and a job hires people itself as before.
Employment = {}

local function call(fn)
    if GetResourceState('rsg-jobcentre') ~= 'started' then return false end
    local ok, v = pcall(fn, exports['rsg-jobcentre'])
    if not ok then print(('^1[%s] job centre: %s^0'):format(GetCurrentResourceName(), v)) end
    return ok and v == true
end

-- Sends the player's application for a job. True: the job centre dealt with it and told the player how it went.
-- False: there is no job centre for this job, so hire the player directly.
function Employment.Apply(src, job)
    return call(function(centre) return centre:Apply(src, job) end)
end

-- Counts finished work for the weekly job report. points: what the work is worth compared with other work in the same job.
function Employment.Work(src, job, points)
    call(function(centre) return centre:Work(src, job, points) end)
end
