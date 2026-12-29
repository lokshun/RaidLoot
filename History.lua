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
        sid = session.id,
    })
end

local function unaward(entry)
    local session = entry.sid and ns.sessions[entry.sid]
    local item = session and session.items[entry.itemID]
    local awarded = item and item.awarded or {}
    for i = #awarded, 1, -1 do
        if awarded[i] == entry.player then
            table.remove(awarded, i)
            if ns.Session.onChange then ns.Session.onChange(session) end
            return
        end
    end
end

local function removed()
    ns.received = History.ReceivedTonight(time())
    ns.MainWindow.Refresh()
end

function History.Remove(key, index)
    local entries = store()[key]
    local entry = entries and table.remove(entries, index)
    if not entry then return false end
    if #entries == 0 then store()[key] = nil end
    unaward(entry)
    removed()
    return true
end

function History.RemoveNight(key)
    local entries = store()[key]
    if not entries then return false end
    store()[key] = nil
    for _, entry in ipairs(entries) do unaward(entry) end
    removed()
    return true
end

History.CHAT_LIMIT = 255

local function appendWrapped(lines, prefix, parts)
    local current = prefix
    for i, part in ipairs(parts) do
        local candidate = current .. (i > 1 and ", " or "") .. part
        if i > 1 and #candidate > History.CHAT_LIMIT then
            lines[#lines + 1] = current .. ","
            current = "  " .. part
        else
            current = candidate
        end
    end
    lines[#lines + 1] = current
end

function History.Summary(key, now)
    local entries = History.Night(key)
    if #entries == 0 then return nil end
    local items, players = {}, {}
    for _, entry in ipairs(entries) do
        if not items[entry.player] then
            items[entry.player] = {}
            players[#players + 1] = entry.player
        end
        table.insert(items[entry.player], History.ItemName(entry.link))
    end
    table.sort(players, function(a, b)
        if #items[a] ~= #items[b] then return #items[a] > #items[b] end
        return a < b
    end)
    local lines = { string.format(L.REPORT_HEADER, History.NightLabel(key, now), #entries, #players) }
    for _, player in ipairs(players) do
        appendWrapped(lines, string.format(L.REPORT_PLAYER, player, #items[player]), items[player])
    end
    return lines
end

function History.Announce(key)
    local lines = key and History.Summary(key)
    if not lines then return false end
    ns.Announce.Send(lines)
    return true
end
