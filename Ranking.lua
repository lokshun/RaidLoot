local _, ns = ...

local Ranking = {}
ns.Ranking = Ranking

Ranking.GROUP_ORDER = { need = 1, off = 2, none = 3, pass = 4, noaddon = 5 }

function Ranking.Group(entry)
    if entry.noaddon then return "noaddon" end
    return entry.choice or "none"
end

function Ranking.RelevantGain(entry)
    if entry.choice == "off" then return entry.gainOff end
    return entry.gainMain
end

function Ranking.EffectiveGain(entry, malus)
    local gain = Ranking.RelevantGain(entry)
    if gain == nil then return nil end
    return gain - (malus or 0) * (entry.received or 0)
end

local function nilLast(a, b, better)
    if a == nil then return false end
    if b == nil then return true end
    return better(a, b)
end

local function higher(a, b) return a > b end
local function lower(a, b) return a < b end

function Ranking.Sort(entries, malus)
    table.sort(entries, function(a, b)
        local groupA = Ranking.GROUP_ORDER[Ranking.Group(a)]
        local groupB = Ranking.GROUP_ORDER[Ranking.Group(b)]
        if groupA ~= groupB then return groupA < groupB end

        local gainA, gainB = Ranking.EffectiveGain(a, malus), Ranking.EffectiveGain(b, malus)
        if gainA ~= gainB then return nilLast(gainA, gainB, higher) end

        if a.pctBis ~= b.pctBis then return nilLast(a.pctBis, b.pctBis, lower) end

        return a.player < b.player
    end)
    return entries
end

local ENTRY_FIELDS = { "gainMain", "gainOff", "spec", "pctBis", "choice", "received", "scored" }

local function copyEntry(entry, row)
    for _, field in ipairs(ENTRY_FIELDS) do row[field] = entry[field] end
    return row
end

function Ranking.BuildRows(session, itemID, members, roster, malus, received)
    local byPlayer = {}
    for _, entry in ipairs(session:Entries(itemID)) do byPlayer[entry.player] = entry end

    local rows = {}
    for _, member in ipairs(members) do
        local row = { player = member.name, class = member.class }
        local entry = byPlayer[member.name]
        if entry then copyEntry(entry, row) end
        if not row.scored then
            local info = roster[member.name]
            if not info then
                row.noaddon, row.reason = true, "noaddon"
            elseif not info.flb then
                row.noaddon, row.reason = true, "noflb"
            else
                row.waiting = true
            end
        end
        byPlayer[member.name] = nil
        rows[#rows + 1] = row
    end
    for player, entry in pairs(byPlayer) do
        rows[#rows + 1] = copyEntry(entry, { player = player })
    end
    if received then
        for _, row in ipairs(rows) do row.received = received[row.player] or 0 end
    end
    return Ranking.Sort(rows, malus)
end

function Ranking.Top(entries, count, malus)
    local candidates = {}
    for _, entry in ipairs(entries) do
        local group = Ranking.Group(entry)
        if group ~= "pass" and group ~= "noaddon" and Ranking.RelevantGain(entry) ~= nil then
            candidates[#candidates + 1] = entry
        end
    end
    Ranking.Sort(candidates, malus)
    for i = #candidates, count + 1, -1 do candidates[i] = nil end
    return candidates
end
