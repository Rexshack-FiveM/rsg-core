-- The death log: every death goes into the table rsg_deaths (Deaths tab of rsg-admin) and to the Discord channel "deaths".
-- server/main.lua calls record after it has accepted a death.
RSGDeaths = {}
local C = Config.DeathLog or { Enabled = false } -- a config from before 2.27.0
local PER_PAGE = 50
local starved, staffKill = {}, {} -- by player: when hunger or thirst last hurt them; { at, name } of a staff kill on its way

-- Names for the log. The first list is the same as in the item editor of rsg-admin.
local WEAPONS = {
    WEAPON_APPISTOL = 'AP Pistol',
    WEAPON_CERAMICPISTOL = 'Ceramic Pistol',
    WEAPON_COMBATPISTOL = 'Combat Pistol',
    WEAPON_DOUBLEACTION = 'Double-Action Revolver',
    WEAPON_HEAVYPISTOL = 'Heavy Pistol',
    WEAPON_REVOLVER = 'Heavy Revolver',
    WEAPON_REVOLVER_MK2 = 'Heavy Revolver Mk II',
    WEAPON_MARKSMANPISTOL = 'Marksman Pistol',
    WEAPON_NAVYREVOLVER = 'Navy Revolver',
    WEAPON_GADGETPISTOL = 'Perico Pistol',
    WEAPON_PISTOL = 'Pistol',
    WEAPON_PISTOL50 = 'Pistol .50',
    WEAPON_PISTOL_MK2 = 'Pistol Mk II',
    WEAPON_SNSPISTOL = 'SNS Pistol',
    WEAPON_SNSPISTOL_MK2 = 'SNS Pistol Mk II',
    WEAPON_VINTAGEPISTOL = 'Vintage Pistol',
    WEAPON_PISTOLXM3 = 'WM 29 Pistol',
    WEAPON_ASSAULTSMG = 'Assault SMG',
    WEAPON_COMBATPDW = 'Combat PDW',
    WEAPON_MACHINEPISTOL = 'Machine Pistol',
    WEAPON_MICROSMG = 'Micro SMG',
    WEAPON_MINISMG = 'Mini SMG',
    WEAPON_SMG = 'SMG',
    WEAPON_SMG_MK2 = 'SMG Mk II',
    WEAPON_TECPISTOL = 'Tactical SMG',
    WEAPON_ASSAULTSHOTGUN = 'Assault Shotgun',
    WEAPON_BULLPUPSHOTGUN = 'Bullpup Shotgun',
    WEAPON_COMBATSHOTGUN = 'Combat Shotgun',
    WEAPON_DBSHOTGUN = 'Double Barrel Shotgun',
    WEAPON_HEAVYSHOTGUN = 'Heavy Shotgun',
    WEAPON_PUMPSHOTGUN = 'Pump Shotgun',
    WEAPON_PUMPSHOTGUN_MK2 = 'Pump Shotgun Mk II',
    WEAPON_SAWNOFFSHOTGUN = 'Sawed-Off Shotgun',
    WEAPON_AUTOSHOTGUN = 'Sweeper Shotgun',
    WEAPON_ADVANCEDRIFLE = 'Advanced Rifle',
    WEAPON_ASSAULTRIFLE = 'Assault Rifle',
    WEAPON_ASSAULTRIFLE_MK2 = 'Assault Rifle Mk II',
    WEAPON_BATTLERIFLE = 'Battle Rifle',
    WEAPON_BULLPUPRIFLE = 'Bullpup Rifle',
    WEAPON_BULLPUPRIFLE_MK2 = 'Bullpup Rifle Mk II',
    WEAPON_CARBINERIFLE = 'Carbine Rifle',
    WEAPON_CARBINERIFLE_MK2 = 'Carbine Rifle Mk II',
    WEAPON_COMPACTRIFLE = 'Compact Rifle',
    WEAPON_HEAVYRIFLE = 'Heavy Rifle',
    WEAPON_MILITARYRIFLE = 'Military Rifle',
    WEAPON_TACTICALRIFLE = 'Service Carbine',
    WEAPON_SPECIALCARBINE = 'Special Carbine',
    WEAPON_SPECIALCARBINE_MK2 = 'Special Carbine Mk II',
    WEAPON_COMBATMG = 'Combat MG',
    WEAPON_COMBATMG_MK2 = 'Combat MG Mk II',
    WEAPON_GUSENBERG = 'Gusenberg Sweeper',
    WEAPON_MG = 'MG',
    WEAPON_HEAVYSNIPER = 'Heavy Sniper',
    WEAPON_HEAVYSNIPER_MK2 = 'Heavy Sniper Mk II',
    WEAPON_MARKSMANRIFLE = 'Marksman Rifle',
    WEAPON_MARKSMANRIFLE_MK2 = 'Marksman Rifle Mk II',
    WEAPON_MUSKET = 'Musket',
    WEAPON_PRECISIONRIFLE = 'Precision Rifle',
    WEAPON_SNIPERRIFLE = 'Sniper Rifle',
    WEAPON_DAGGER = 'Antique Cavalry Dagger',
    WEAPON_BAT = 'Baseball Bat',
    WEAPON_BATTLEAXE = 'Battle Axe',
    WEAPON_BOTTLE = 'Bottle',
    WEAPON_CANDYCANE = 'Candy Cane',
    WEAPON_CROWBAR = 'Crowbar',
    WEAPON_FLASHLIGHT = 'Flashlight',
    WEAPON_GOLFCLUB = 'Golf Club',
    WEAPON_HAMMER = 'Hammer',
    WEAPON_HATCHET = 'Hatchet',
    WEAPON_KNIFE = 'Knife',
    WEAPON_KNUCKLE = 'Knuckle Duster',
    WEAPON_MACHETE = 'Machete',
    WEAPON_NIGHTSTICK = 'Nightstick',
    WEAPON_WRENCH = 'Pipe Wrench',
    WEAPON_POOLCUE = 'Pool Cue',
    WEAPON_STONE_HATCHET = 'Stone Hatchet',
    WEAPON_STUNGUN = 'Stun Gun',
    WEAPON_SWITCHBLADE = 'Switchblade',
    WEAPON_STUNROD = 'The Shocker',
    WEAPON_UNARMED = 'Fists',
    WEAPON_GRENADE = 'Grenade',
    WEAPON_STICKYBOMB = 'Sticky Bomb',
    WEAPON_MOLOTOV = 'Molotov',
    WEAPON_PIPEBOMB = 'Pipe Bomb',
    WEAPON_PROXMINE = 'Proximity Mine',
    WEAPON_SMOKEGRENADE = 'Tear Gas',
    WEAPON_BZGAS = 'BZ Gas',
    WEAPON_SNOWBALL = 'Snowball',
    WEAPON_FLAREGUN = 'Flare Gun',
    WEAPON_RPG = 'RPG',
    WEAPON_GRENADELAUNCHER = 'Grenade Launcher',
    WEAPON_HOMINGLAUNCHER = 'Homing Launcher',
    WEAPON_COMPACTLAUNCHER = 'Compact Grenade Launcher',
    WEAPON_MINIGUN = 'Minigun',
    WEAPON_RAILGUN = 'Railgun',
    WEAPON_FIREWORK = 'Firework Launcher',
}
-- Deaths that the game also reports as a "weapon".
local CAUSES = {
    WEAPON_FALL = 'fall', WEAPON_DROWNING = 'drown', WEAPON_DROWNING_IN_VEHICLE = 'drown', WEAPON_FIRE = 'fire', WEAPON_EXPLOSION = 'explosion',
    WEAPON_RUN_OVER_BY_CAR = 'vehicle', WEAPON_RAMMED_BY_CAR = 'vehicle', WEAPON_HELI_CRASH = 'crash', WEAPON_ANIMAL = 'animal', WEAPON_COUGAR = 'animal',
}
local EXPLOSIVE = { WEAPON_GRENADE = true, WEAPON_STICKYBOMB = true, WEAPON_PIPEBOMB = true, WEAPON_PROXMINE = true, WEAPON_RPG = true,
    WEAPON_GRENADELAUNCHER = true, WEAPON_HOMINGLAUNCHER = true, WEAPON_COMPACTLAUNCHER = true, WEAPON_FIREWORK = true }
-- Only for these the attacker is known for sure: after a fall or drowning the game can still name somebody who hit them earlier.
local HAS_KILLER = { weapon = true, animal = true, vehicle = true, crash = true, explosion = true, fire = true }
local TEXT = {
    weapon = 'Weapon', animal = 'Animal', vehicle = 'Hit by a vehicle', crash = 'Vehicle crash', explosion = 'Explosion', fire = 'Fire',
    fall = 'Fall', drown = 'Drowned', starve = 'Hunger or thirst', staff = 'Killed by staff', unknown = 'Unknown',
}

local byHash = {}
for name, label in pairs(WEAPONS) do
    byHash[GetHashKey(name) & 0xFFFFFFFF] = { cause = EXPLOSIVE[name] and 'explosion' or name == 'WEAPON_MOLOTOV' and 'fire' or 'weapon', label = label }
end
for name, cause in pairs(CAUSES) do byHash[GetHashKey(name) & 0xFFFFFFFF] = { cause = cause, label = '' } end

MySQL.ready(function()
    if not C.Enabled then return end
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS rsg_deaths (
        id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
        created INT UNSIGNED NOT NULL,
        citizenid VARCHAR(12) NOT NULL,
        name VARCHAR(100) NOT NULL,
        charname VARCHAR(100) NOT NULL,
        cause VARCHAR(12) NOT NULL,
        weapon VARCHAR(60) NOT NULL DEFAULT '',
        killer VARCHAR(8) NOT NULL DEFAULT '',
        killer_cid VARCHAR(12) NOT NULL DEFAULT '',
        killer_name VARCHAR(100) NOT NULL DEFAULT '',
        killer_char VARCHAR(100) NOT NULL DEFAULT '',
        confirmed TINYINT NOT NULL DEFAULT 1,
        distance INT NOT NULL DEFAULT -1,
        x FLOAT NOT NULL,
        y FLOAT NOT NULL,
        z FLOAT NOT NULL,
        bucket INT NOT NULL DEFAULT 0,
        KEY created (created),
        KEY citizenid (citizenid)
    )]])
    if C.KeepDays > 0 then MySQL.update('DELETE FROM rsg_deaths WHERE created < ?', { os.time() - C.KeepDays * 86400 }) end
end)

-- At most max characters, so a letter of several bytes is never cut in half.
local function cut(v, max)
    v = tostring(v or '')
    local n = utf8.len(v)
    if not n then return (v:gsub('[\128-\255]', '?')):sub(1, max) end
    return n > max and v:sub(1, utf8.offset(v, max + 1) - 1) or v
end

local function charName(d)
    local c = d and d.charinfo
    return c and cut(('%s %s'):format(c.firstname or '', c.lastname or ''), 100) or ''
end

local function hash(v)
    v = math.tointeger(v)
    return v and v & 0xFFFFFFFF or 0
end

local function playerOf(ped)
    for _, id in ipairs(GetPlayers()) do if GetPlayerPed(id) == ped then return tonumber(id) end end
end

-- Who did it as the server sees it: 'player' and their server ID, 'npc', 'self', or nil. The last value is the vehicle they used.
local function attacker(ped)
    local by, veh = GetPedSourceOfDeath(ped) or 0, nil
    if by == 0 or not DoesEntityExist(by) then return end
    if GetEntityType(by) == 2 then
        veh, by = by, GetPedInVehicleSeat(by, -1)
        if not by or by == 0 then return nil, nil, veh end
    end
    if by == ped then return 'self', nil, veh end
    if GetEntityType(by) ~= 1 then return end
    local id = playerOf(by)
    if id then return 'player', id, veh end
    return 'npc', nil, veh
end

-- The killer that the victim's own game named: only somebody who could have done it.
local function named(src, ped, id)
    id = math.tointeger(id)
    if not id or id == src or not RSGPlayers[id] or GetPlayerRoutingBucket(id) ~= GetPlayerRoutingBucket(src) then return end
    local other = GetPlayerPed(id)
    if other ~= 0 and #(GetEntityCoords(other) - GetEntityCoords(ped)) < 1000.0 then return id end
end

-- Hunger or thirst is about to hurt this player, or staff are about to kill them.
function RSGDeaths.starving(src) starved[src] = GetGameTimer() end
function RSGDeaths.staff(src, by) staffKill[src] = { at = GetGameTimer(), name = by == 0 and 'console' or GetPlayerName(by or -1) or '?' } end

-- cause, killer: what the victim's game says (a weapon hash and a server ID); not to be trusted.
function RSGDeaths.record(src, cause, killer)
    local now, d, ped = GetGameTimer(), RSGPlayers[src], GetPlayerPed(src)
    local staff, hungry = staffKill[src], starved[src]
    staffKill[src], starved[src] = nil, nil
    if not C.Enabled or not d or ped == 0 then return end

    local seen = hash(GetPedCauseOfDeath(ped))
    local kind, by, veh = attacker(ped)
    local confirmed = true
    if seen == 0 then seen = hash(cause) end
    if not kind and not veh then
        by = named(src, ped, killer)
        if by then kind, confirmed = 'player', false end
    end

    local known, inside = byHash[seen], GetVehiclePedIsIn(ped, false)
    local what, weapon = known and known.cause or 'unknown', known and known.label or ''
    if staff and now - staff.at < 10000 then
        what, weapon, kind, by, confirmed = 'staff', '', 'staff', nil, true
    elseif seen == 0 and hungry and now - hungry < 5000 then
        what = 'starve'
    elseif inside ~= 0 and (what == 'vehicle' or what == 'unknown') and (not veh or veh == inside) and kind ~= 'player' then
        what = 'crash'
    elseif not known and veh then
        what = 'vehicle'
    elseif not known and seen ~= 0 then
        what, weapon = 'weapon', ('0x%08X'):format(seen) -- a weapon that is not in the list, for example of an add-on
    end
    if what ~= 'staff' and not HAS_KILLER[what] then kind, by, confirmed = nil, nil, true end
    if what == 'crash' and kind == 'self' then kind = nil end

    local at, other = GetEntityCoords(ped), by and RSGPlayers[by]
    local distance = by and math.floor(#(GetEntityCoords(GetPlayerPed(by)) - at) + 0.5) or -1
    local bucket = GetPlayerRoutingBucket(src)
    local killerName = by and GetPlayerName(by) or kind == 'staff' and staff.name or ''
    MySQL.insert([[INSERT INTO rsg_deaths (created, citizenid, name, charname, cause, weapon, killer, killer_cid, killer_name, killer_char, confirmed, distance, x, y, z, bucket)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)]], { os.time(), d.citizenid, cut(GetPlayerName(src) or '?', 100), charName(d), what, weapon, kind or '',
        other and other.citizenid or '', cut(killerName, 100), charName(other), confirmed and 1 or 0, distance, at.x, at.y, at.z, bucket })

    if not C.Discord then return end
    local fields = { { name = 'Cause', value = weapon ~= '' and ('%s: %s'):format(TEXT[what], weapon) or TEXT[what] } }
    if kind == 'npc' then fields[#fields + 1] = { name = 'Killer', value = what == 'animal' and 'An animal' or 'Not a player' }
    elseif kind == 'self' then fields[#fields + 1] = { name = 'Killer', value = 'Themselves' }
    elseif kind == 'staff' then fields[#fields + 1] = { name = 'Staff', value = killerName } end
    if distance >= 0 then fields[#fields + 1] = { name = 'Distance', value = distance .. ' m' } end
    if bucket ~= 0 then fields[#fields + 1] = { name = 'Where', value = 'Inside an interior' } end
    if not confirmed then
        fields[#fields + 1] = { name = 'Not confirmed', value = 'Only the game of the player who died named this killer. The server did not see it.', inline = false }
    end
    RSGLog('deaths', 'death', { src = src, target = by, targetName = 'Killer', title = by and 'Player killed by a player' or 'Player died',
        level = by and 'warn' or what == 'staff' and 'admin' or 'info', fields = fields })
end

-- One page of the log, newest first, and whether there is more. playersOnly: only deaths by another player.
exports('GetDeaths', function(search, page, playersOnly)
    if not C.Enabled then return {}, false end
    search, page = type(search) == 'string' and search or '', math.max(0, math.tointeger(page) or 0)
    local like = '%' .. search:gsub('[%%_\\]', '\\%0') .. '%'
    local rows = MySQL.query.await([[SELECT created, citizenid, name, charname, cause, weapon, killer, killer_cid, killer_name, killer_char, confirmed, distance, x, y, z, bucket
        FROM rsg_deaths WHERE (? = 0 OR killer = 'player') AND (? = '' OR citizenid = ? OR killer_cid = ? OR name LIKE ? OR charname LIKE ? OR killer_name LIKE ? OR killer_char LIKE ? OR weapon LIKE ?)
        ORDER BY id DESC LIMIT ? OFFSET ?]], { playersOnly == true and 1 or 0, search, search, search, like, like, like, like, like, PER_PAGE + 1, page * PER_PAGE }) or {}
    local more = #rows > PER_PAGE
    rows[PER_PAGE + 1] = nil
    return rows, more
end)

-- Enhanced reuses server IDs.
AddEventHandler('rsg-core:server:playerUnloaded', function(src) starved[src], staffKill[src] = nil, nil end)
