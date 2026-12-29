local _, ns = ...

local L = ns.L

local Check = {}
ns.Check = Check

Check.DELAY = 3

local function parts(version)
    local out = {}
    for n in tostring(version):gmatch("%d+") do out[#out + 1] = tonumber(n) end
    return out
end

function Check.Older(version, current)
    local a, b = parts(version), parts(current)
    for i = 1, math.max(#a, #b) do
        local x, y = a[i] or 0, b[i] or 0
        if x ~= y then return x < y end
    end
    return false
end

function Check.Classify(members, roster, current)
    local out = { total = #members, ok = {}, noaddon = {}, noflb = {}, outdated = {} }
    for _, member in ipairs(members) do
        local info = roster[member.name]
        if not info then
            table.insert(out.noaddon, member.name)
        else
            local older = info.version and Check.Older(info.version, current)
            local noflb = not info.flb or info.flb < ns.Score.MIN_API
            if older then table.insert(out.outdated, member.name .. " (" .. info.version .. ")") end
            if noflb then table.insert(out.noflb, member.name) end
            if not older and not noflb then table.insert(out.ok, member.name) end
        end
    end
    return out
end

function Check.Lines(report, current)
    local lines = { string.format(L.CHECK_HEADER, #report.ok, report.total) }
    if #report.noaddon > 0 then lines[#lines + 1] = string.format(L.CHECK_NO_ADDON, table.concat(report.noaddon, ", ")) end
    if #report.noflb > 0 then lines[#lines + 1] = string.format(L.CHECK_NO_FLB, table.concat(report.noflb, ", ")) end
    if #report.outdated > 0 then
        lines[#lines + 1] = string.format(L.CHECK_OUTDATED, current, table.concat(report.outdated, ", "))
    end
    if #lines == 1 then lines[2] = L.CHECK_ALL_GOOD end
    return lines
end

function Check.Report()
    for _, line in ipairs(Check.Lines(Check.Classify(ns.GroupMembers(), ns.roster, ns.VERSION), ns.VERSION)) do
        ns.Print(line)
    end
end

function Check.Run()
    local channel = ns.Loot.GroupChannel()
    if not channel then
        ns.Print(L.CHECK_SOLO)
        return false
    end
    ns.Comm.Send(channel, nil, "HELLO", ns.VERSION)
    ns.Print(L.CHECK_WAIT)
    C_Timer.After(Check.DELAY, Check.Report)
    return true
end
