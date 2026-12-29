local _, ns = ...

local L = ns.L

local Diag = {}
ns.Diag = Diag

local function pack(...)
    return { n = select("#", ...), ... }
end

local function show(value)
    if ns.IsSecret(value) then return L.DIAG_SECRET end
    return tostring(value)
end

function Diag.Call(fn, ...)
    if not fn then return L.DIAG_MISSING end
    local result = pack(pcall(fn, ...))
    if not result[1] then return L.DIAG_ERROR end
    local values = {}
    for i = 2, math.max(result.n, 2) do values[#values + 1] = show(result[i]) end
    return table.concat(values, ", ")
end

local function presence(fn)
    return fn and L.DIAG_PRESENT or L.DIAG_MISSING
end

function Diag.LootSlot()
    for slot = 1, GetNumLootItems() do
        if GetLootSlotLink(slot) then return slot end
    end
    return nil
end

function Diag.Candidates(slot)
    local names = {}
    for i = 1, ns.Award.MAX_CANDIDATES do
        local ok, name = pcall(GetMasterLootCandidate, slot, i)
        if ok and name and not ns.IsSecret(name) then names[#names + 1] = ns.ShortName(name) end
    end
    return names
end

function Diag.Lines()
    local lines = {
        string.format(L.DIAG_HEADER, ns.VERSION),
        "GiveMasterLoot: " .. presence(GiveMasterLoot),
        "GetMasterLootCandidate: " .. presence(GetMasterLootCandidate),
        "C_PartyInfo.GetLootMethod: " .. Diag.Call(C_PartyInfo and C_PartyInfo.GetLootMethod),
        "GetLootMethod: " .. Diag.Call(GetLootMethod),
        string.format(L.DIAG_ML, ns.IsMasterLooter() and L.DIAG_YES or L.DIAG_NO),
    }
    local slot = GetMasterLootCandidate and Diag.LootSlot()
    if slot then
        local names = Diag.Candidates(slot)
        lines[#lines + 1] = string.format(L.DIAG_CANDIDATES, slot, #names > 0 and table.concat(names, ", ") or L.NONE)
    elseif GetMasterLootCandidate then
        lines[#lines + 1] = L.DIAG_OPEN_CORPSE
    end
    lines[#lines + 1] = ns.Award.CanGiveInGame() and L.DIAG_GIVE_GAME or L.DIAG_GIVE_MANUAL
    return lines
end

function Diag.Run()
    for _, line in ipairs(Diag.Lines()) do ns.Print(line) end
end
