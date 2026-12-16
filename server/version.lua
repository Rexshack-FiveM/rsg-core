-- Compares each RSG resource's fxmanifest version with the one on its GitHub main branch.
-- A resource is checked when its manifest has: repository 'https://github.com/Rexshack-FiveM/<name>'
local checking = false

local function parts(v)
    local a, b, c = tostring(v):match('^(%d+)%.(%d+)%.(%d+)$')
    if a then return { tonumber(a), tonumber(b), tonumber(c) } end
end

-- 1 if latest is newer, -1 if installed is newer, 0 if equal.
local function compare(installed, latest)
    for i = 1, 3 do
        if latest[i] ~= installed[i] then return latest[i] > installed[i] and 1 or -1 end
    end
    return 0
end

local function tracked()
    local list = {}
    for i = 0, GetNumResources() - 1 do
        local name = GetResourceByFindIndex(i)
        local url = name and GetResourceMetadata(name, 'repository', 0)
        local repo = url and url:match('^https://github%.com/(' .. Config.VersionOwner:gsub('%-', '%%-') .. '/[%w%._%-]+)$')
        if repo then list[#list + 1] = { name = name, repo = repo, version = GetResourceMetadata(name, 'version', 0) } end
    end
    table.sort(list, function(a, b) return a.name < b.name end)
    return list
end

local function report(r, status, body)
    -- Only digits from the remote file are ever printed.
    local latest = status == 200 and body and ('\n' .. body):match("\nversion%s+['\"](%d+%.%d+%.%d+)['\"]")
    local mine, theirs = parts(r.version), latest and parts(latest)
    if not mine or not theirs then
        print(('^3[%s] %s^0'):format(r.name, L('version_unknown', status)))
    elseif compare(mine, theirs) > 0 then
        print(('^1[%s] %s^0'):format(r.name, L('version_outdated', r.version, latest, 'https://github.com/' .. r.repo)))
    else
        print(('^2[%s] %s^0'):format(r.name, L('version_current', r.version)))
    end
end

local function check()
    if checking then return end
    checking = true
    local list = tracked()
    local waiting = #list
    for _, r in ipairs(list) do
        PerformHttpRequest(('https://raw.githubusercontent.com/%s/main/fxmanifest.lua'):format(r.repo), function(status, body)
            report(r, status, body)
            waiting = waiting - 1
            if waiting == 0 then checking = false end
        end, 'GET')
    end
    if waiting == 0 then checking = false end
    SetTimeout(30000, function() checking = false end)
end

-- Ace restricted: /rsgversion prints to the server console.
RegisterCommand('rsgversion', check, true)

CreateThread(function()
    Wait(10000) -- let the other resources start first
    if GetConvarInt('rsg_version_check', 1) == 1 then check() end
end)
