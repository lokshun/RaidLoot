local _, ns = ...

local L = ns.L

local Award = {}
ns.Award = Award

Award.MAX_CANDIDATES = 40

function Award.CanGiveInGame()
    return GiveMasterLoot ~= nil and GetMasterLootCandidate ~= nil
end

function Award.FindSlot(item)
    for _, slot in ipairs(item.slots or {}) do
        local link = GetLootSlotLink(slot)
        if link and ns.Session.ItemID(link) == item.itemID then return slot end
    end
    return nil
end

function Award.FindCandidate(slot, player)
    for i = 1, Award.MAX_CANDIDATES do
        local name = GetMasterLootCandidate(slot, i)
        if name and ns.ShortName(name) == player then return i end
    end
    return nil
end

function Award.Remaining(item)
    return item.count - #(item.awarded or {})
end

local function mark(session, item, player)
    item.awarded = item.awarded or {}
    item.awarded[#item.awarded + 1] = player
    ns.received[player] = (ns.received[player] or 0) + 1
    ns.History.RecordAward(session, item, player)
end

function Award.Record(session, item, player)
    mark(session, item, player)
    ns.Announce.Send({ string.format(L.AWARD_ANNOUNCE, item.itemString, player) })
    local channel = session.shared and ns.Loot.GroupChannel()
    if channel then ns.Comm.Send(channel, nil, "AWARD", session.id, item.itemID, player) end
    if ns.Session.onChange then ns.Session.onChange(session) end
    ns.MainWindow.Refresh()
end

function Award.Apply(session, itemID, player)
    local item = session.items[itemID]
    if not (item and player) or Award.Remaining(item) <= 0 then return false end
    mark(session, item, player)
    if ns.Session.onChange then ns.Session.onChange(session) end
    ns.MainWindow.Refresh()
    return true
end

function Award.Give(session, itemID, player)
    local item = session and session.items[itemID]
    if not item then return false, "noitem" end
    if Award.Remaining(item) <= 0 then return false, "done" end

    local manual = not (Award.CanGiveInGame() and item.slots)
    if not manual then
        local slot = Award.FindSlot(item)
        if not slot then return false, "closed" end
        local index = Award.FindCandidate(slot, player)
        if not index then return false, "candidate" end
        GiveMasterLoot(slot, index)
    end
    Award.Record(session, item, player)
    return true, manual and "manual" or "given"
end

Award.MESSAGES = {
    done = "AWARD_DONE",
    closed = "AWARD_LOOT_CLOSED",
    candidate = "AWARD_NOT_CANDIDATE",
    manual = "AWARD_MANUAL",
}

function Award.GiveAndReport(session, itemID, player)
    local ok, reason = Award.Give(session, itemID, player)
    local key = Award.MESSAGES[reason]
    if key then ns.Print(string.format(L[key], player)) end
    return ok, reason
end
