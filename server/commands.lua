local F = RSGCore.Functions

local function adminCommand(name, handler)
    RegisterCommand(name, function(src, args)
        if not F.HasPermission(src) then return F.Notify(src, L('no_permission'), 'error') end
        local target = F.GetPlayer(args[1])
        local ok = target and handler(target, args)
        if src == 0 then print(ok and L('done') or L('failed'))
        else F.Notify(src, ok and L('done') or L('failed'), ok and 'success' or 'error') end
    end, false)
end

-- /givemoney [id] [cash|bank] [amount]
adminCommand('givemoney', function(target, args)
    return target.Functions.AddMoney(args[2], args[3], 'admin')
end)

-- /setjob [id] [job] [grade]
adminCommand('setjob', function(target, args)
    return target.Functions.SetJob(args[2], args[3])
end)

RegisterCommand('logout', function(src)
    if src == 0 or not F.HasPermission(src) then return end
    F.Logout(src)
end, false)
