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
