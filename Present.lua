local _, ns = ...

local L = ns.L

local Present = {}
ns.Present = Present

function Present.Kind(row)
    if row.noaddon then return row.reason == "noflb" and "noflb" or "noaddon" end
    if row.choice then return row.choice end
    if row.waiting then return "waiting" end
    return "noanswer"
end

Present.LABELS = {
    need = "CHOICE_NEED", off = "CHOICE_OFF", pass = "CHOICE_PASS",
    waiting = "STATUS_WAITING", noanswer = "STATUS_NO_ANSWER",
    noaddon = "STATUS_NO_ADDON", noflb = "STATUS_NO_FLB",
}

function Present.ChoiceLabel(row)
    return L[Present.LABELS[Present.Kind(row)]]
end

function Present.FormatRow(row)
    return {
        player = row.player,
        spec = row.spec or "",
        gain = row.scored and ns.FormatGain(ns.Ranking.RelevantGain(row)) or "",
        choice = Present.ChoiceLabel(row),
        pctBis = row.pctBis and ns.FormatPct(row.pctBis) or "",
        received = (row.received and row.received > 0) and tostring(row.received) or "",
    }
end

function Present.Split(rows)
    local ranked, noaddon, noflb = {}, {}, {}
    for _, row in ipairs(rows) do
        local kind = Present.Kind(row)
        if kind == "noaddon" then
            noaddon[#noaddon + 1] = row.player
        elseif kind == "noflb" then
            noflb[#noflb + 1] = row.player
        else
            ranked[#ranked + 1] = row
        end
    end
    return ranked, noaddon, noflb
end

function Present.MissingLine(noaddon, noflb)
    local parts = {}
    if #noaddon > 0 then parts[#parts + 1] = string.format(L.MISSING_NO_ADDON, table.concat(noaddon, ", ")) end
    if #noflb > 0 then parts[#parts + 1] = string.format(L.MISSING_NO_FLB, table.concat(noflb, ", ")) end
    return table.concat(parts, "  ·  ")
end

function Present.Counts(rows)
    local counts = { need = 0, off = 0, pass = 0, waiting = 0 }
    for _, row in ipairs(rows) do
        local kind = Present.Kind(row)
        if counts[kind] then counts[kind] = counts[kind] + 1 end
    end
    return counts
end

function Present.Responses(rows)
    local answered, total = 0, 0
    for _, row in ipairs(rows) do
        if not row.noaddon then
            total = total + 1
            if row.scored then answered = answered + 1 end
        end
    end
    return answered, total
end

function Present.MaxGain(rows, malus)
    local best = 0
    for _, row in ipairs(rows) do
        local gain = ns.Ranking.EffectiveGain(row, malus)
        if gain and gain > best then best = gain end
    end
    return best
end

function Present.GainBar(gain, maxGain)
    if not gain or gain <= 0 or not maxGain or maxGain <= 0 then return 0 end
    return math.min(1, gain / maxGain)
end

function Present.ItemStatus(item, rows)
    if item.awarded and #item.awarded > 0 then
        return string.format(L.STATUS_GIVEN, table.concat(item.awarded, ", ")), "done"
    end
    local answered, total = Present.Responses(rows)
    if total > 0 and answered >= total then
        return string.format(L.STATUS_READY, answered, total), "ready"
    end
    return string.format(L.STATUS_ANSWERS, answered, total), "waiting"
end

Present.COLUMN_START = 8

function Present.Columns(columns, width, flex)
    local total = Present.COLUMN_START
    for _, column in ipairs(columns) do total = total + column.width end
    local extra = math.max(0, math.floor(width - total))
    local out, x = {}, Present.COLUMN_START
    for i, column in ipairs(columns) do
        local w = column.width + (column.key == flex and extra or 0)
        out[i] = { key = column.key, x = x, width = w, right = column.right }
        x = x + w
    end
    return out
end

function Present.TimeLeft(started, timeout, now)
    if not started then return 0 end
    return math.max(0, math.floor(started + timeout - now + 0.5))
end
