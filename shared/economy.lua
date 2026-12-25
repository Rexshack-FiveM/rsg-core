-- Server-side helper for the economy. Include it with '@rsg-core/shared/economy.lua' in server_scripts.
-- Every function still works when rsg-economy is not running: prices stay as they are and fees and taxes are 0.
Economy = {}

local function eco()
    if GetResourceState('rsg-economy') ~= 'started' then return nil end
    return exports['rsg-economy']
end

function Economy.Active() return eco() ~= nil end

-- Final price: base price times the global and category multipliers and the item's demand.
-- categories 'shop' and 'service' also include the sales tax. Whole dollars, at least $1 when base is above 0.
-- category: 'shop', 'fare' (pay for work) or 'service'. item: the item name, for shop prices that follow demand (optional).
-- For a 'fare' that a player pays, such as a fine, pass 'cost' as the item: it then stays out of the automatic balance of pay.
function Economy.Price(category, base, item)
    local e = eco()
    if not e or type(base) ~= 'number' then return base end
    local ok, v = pcall(function() return e:Price(category, base, item) end)
    return ok and tonumber(v) or base
end

-- Call after a shop sale was paid: moves the sales tax part of total into the treasury. Returns the tax part.
function Economy.Collect(total, reason)
    local e = eco()
    if not e then return 0 end
    local ok, v = pcall(function() return e:Collect(total, reason) end)
    return ok and tonumber(v) or 0
end

-- Fee to add on top of an amount: kind is 'transfer' or 'withdraw'. Take it from the player, then call Economy.Deposit.
function Economy.Fee(kind, amount)
    local e = eco()
    if not e then return 0 end
    local ok, v = pcall(function() return e:Fee(kind, amount) end)
    return ok and math.tointeger(tonumber(v)) or 0
end

-- Adds money that was taken from a player (a fee, a fine) to the treasury.
function Economy.Deposit(amount, reason)
    local e = eco()
    if not e then return false end
    local ok, v = pcall(function() return e:Deposit(amount, reason) end)
    return ok and v == true
end

-- Tells the economy that an item was bought, so its shop price rises a little (it falls back over time).
function Economy.Demand(item, count)
    local e = eco()
    if e then pcall(function() e:Demand(item, count) end) end
end

function Economy.Treasury()
    local e = eco()
    if not e then return 0 end
    local ok, v = pcall(function() return e:Treasury() end)
    return ok and tonumber(v) or 0
end
