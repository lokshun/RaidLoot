local _, ns = ...

local L = ns.L

local Announce = {}
ns.Announce = Announce

function Announce.Lines(session, itemID)
    local item = session and session.items[itemID]
    if not item then return nil end
    local lines = { string.format(L.ANNOUNCE_HEADER, item.itemString) }
    for _, line in ipairs(ns.Tooltip.TopLines(session, itemID)) do lines[#lines + 1] = line end
    return lines
end

local function sendChat(text, channel)
    local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
    send(text, channel)
end

function Announce.Send(lines)
    local channel = ns.Loot.GroupChannel()
    for _, text in ipairs(lines) do
        if channel then sendChat(text, channel) else ns.Print(text) end
    end
end

function Announce.Item(session, itemID)
    local lines = Announce.Lines(session, itemID)
    if not lines then return false end
    Announce.Send(lines)
    return true
end
