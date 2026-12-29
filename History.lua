local _, ns = ...

local L = ns.L

local History = {}
ns.History = History

History.NIGHT_SHIFT = 6 * 3600

local function store()
    return ns.Config.db and ns.Config.db.history or {}
end

function History.NightKey(t)
    return date("%Y-%m-%d", t - History.NIGHT_SHIFT)
end

function History.Add(entry)
    local db = store()
    local key = History.NightKey(entry.time)
    db[key] = db[key] or {}
    table.insert(db[key], entry)
    return key
end

function History.NightLabel(key, now)
    local y, m, d = key:match("^(%d+)-(%d+)-(%d+)$")
    if not y then return key end
    local label = string.format("%s/%s", d, m)
    if key == History.NightKey(now or time()) then return L.TONIGHT .. " - " .. label end
    local wday = date("*t", time({ year = tonumber(y), month = tonumber(m), day = tonumber(d), hour = 12 })).wday
    return L["WEEKDAY_" .. wday] .. " " .. label
end

function History.Nights()
    local keys = {}
    for key in pairs(store()) do keys[#keys + 1] = key end
    table.sort(keys, function(a, b) return a > b end)
    return keys
end

function History.Night(key)
    return store()[key] or {}
end

function History.ReceivedTonight(now)
    local counts = {}
    for _, entry in ipairs(History.Night(History.NightKey(now))) do
        counts[entry.player] = (counts[entry.player] or 0) + 1
    end
    return counts
end

function History.ItemName(link)
    return link and link:match("%[(.-)%]") or link or "?"
end

function History.FormatEntry(entry)
    local details = ns.FormatGain(entry.gain)
    if entry.choice then details = details .. ", " .. L["CHOICE_" .. entry.choice:upper()] end
    local text = string.format("%s %s > %s (%s)", date("%H:%M", entry.time), History.ItemName(entry.link),
        entry.player, details)
    if entry.boss then text = text .. " - " .. entry.boss end
    return text
end

function History.Export(key)
    local lines = { string.format(L.HISTORY_EXPORT_HEADER, key) }
    for _, entry in ipairs(History.Night(key)) do lines[#lines + 1] = History.FormatEntry(entry) end
    return table.concat(lines, "\n")
end

function History.RecordAward(session, item, player)
    local entry = item.entries[player]
    return History.Add({
        time = time(),
        itemID = item.itemID,
        link = item.itemString,
        player = player,
        gain = entry and ns.Ranking.RelevantGain(entry),
        choice = entry and entry.choice,
        boss = session.boss,
        class = ns.ClassOf(player),
    })
end
