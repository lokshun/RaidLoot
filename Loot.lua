local _, ns = ...

local Loot = {}
ns.Loot = Loot

local seenSources = {}

local function isEquippable(link)
    if C_Item and C_Item.IsEquippableItem then return C_Item.IsEquippableItem(link) end
    return IsEquippableItem(link)
end

function Loot.ReadSlots()
    local slots = {}
    for slot = 1, GetNumLootItems() do
        local link = GetLootSlotLink(slot)
        if link then
            local _, _, _, _, quality = GetLootSlotInfo(slot)
            local source = GetLootSourceInfo and GetLootSourceInfo(slot) or nil
            slots[#slots + 1] = { slot = slot, link = link, quality = quality, source = source }
        end
    end
    return slots
end

function Loot.Filter(slots, minQuality, equippable)
    local kept = {}
    for _, s in ipairs(slots) do
        if s.quality and s.quality >= minQuality and equippable(s.link) then
            kept[#kept + 1] = s
        end
    end
    return kept
end

function Loot.SourceKey(items)
    if items[1] and items[1].source then return items[1].source end
    local links = {}
    for i, item in ipairs(items) do links[i] = item.link end
    return table.concat(links, ",")
end

function Loot.GroupChannel()
    if IsInRaid() then return "RAID" end
    if IsInGroup() then return "PARTY" end
    return nil
end

function Loot.BossName()
    if UnitExists("target") and UnitIsDead("target") then return UnitName("target") end
    return nil
end

function Loot.OnLootOpened()
    if not ns.Score.IsAvailable() or not ns.IsMasterLooter() then return nil end
    local channel = Loot.GroupChannel()
    if not channel then return nil end

    local items = Loot.Filter(Loot.ReadSlots(), ns.Config.Get("minQuality"), isEquippable)
    if #items == 0 then return nil end

    local key = Loot.SourceKey(items)
    if seenSources[key] then return nil end

    local session = ns.Session.New(ns.Session.NewId(time()), UnitName("player"))
    session.boss = Loot.BossName()
    session.shared = ns.Config.Get("rankingVisibleToRaid") == true
    local links = {}
    for _, s in ipairs(items) do
        local itemID = session:AddItem(s.link)
        local item = session.items[itemID]
        item.slots = item.slots or {}
        item.slots[#item.slots + 1] = s.slot
        links[#links + 1] = s.link
    end
    seenSources[key] = session.id
    ns.SetCurrentSession(session)

    ns.Comm.Send(channel, nil, "HELLO", ns.VERSION)
    if session.shared then ns.Comm.Send(channel, nil, "SHARE", session.id, session.boss) end
    for _, text in ipairs(ns.Comm.PackLoot(session.id, links)) do
        ns.Comm.SendRaw(channel, nil, text)
    end
    ns.ScoreLoot(session.id, links, nil)
    return session
end
