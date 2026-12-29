local LINK = "|cnIQ4:|Hitem:100::::::::60:::::|h[Test]|h|r"

local function member(apiOpts)
    WowStub.units = { raid3 = "Chef" }
    WowStub.lootMethod = { "master", nil, 3 }
    WowStub.raid = {
        { name = "Moi-Méphisto", class = "WARRIOR" },
        { name = "Bob-Méphisto", class = "MAGE" },
        { name = "Chef-Méphisto", class = "MAGE" },
    }
    ForeverLevelingBiS_API = WowStub.FakeFLB(apiOpts or { gains = { [100] = { 0.12 } } })
    local ns = loadAddon(ALL_FILES)
    WowStub.Fire("ADDON_LOADED", "RaidLoot")
    WowStub.Fire("PLAYER_LOGIN")
    return ns
end

local function shareLoot()
    WowStub.Fire("CHAT_MSG_ADDON", "RaidLoot", "SHARE^7-1^Ragnaros", "RAID", "Chef-Méphisto")
    WowStub.Fire("CHAT_MSG_ADDON", "RaidLoot", "LOOT^7-1^" .. LINK, "RAID", "Chef-Méphisto")
end

local function texts()
    local out = {}
    for i, msg in ipairs(WowStub.sent) do out[i] = msg.channel .. " " .. msg.text end
    return out
end

describe("Shared ranking, member side", function()
    it("keeps a read-only copy of the session and scores to the whole raid", function()
        local ns = member()
        shareLoot()
        local session = ns.sessions["7-1"]
        expect.truthy(session.shared)
        expect.eq(session.ml, "Chef")
        expect.eq(session.boss, "Ragnaros")
        expect.eq(session.items[100].count, 1)
        expect.same(texts(), { "RAID SCORE^7-1^100^0.12^-^fury^-" })
        expect.truthy(session.items[100].entries.Moi.scored)
    end)

    it("records the other members' scores and choices", function()
        local ns = member()
        shareLoot()
        WowStub.Fire("CHAT_MSG_ADDON", "RaidLoot", "SCORE^7-1^100^0.2^-^fire^0.5", "RAID", "Bob-Méphisto")
        WowStub.Fire("CHAT_MSG_ADDON", "RaidLoot", "CHOICE^7-1^100^need", "RAID", "Bob-Méphisto")
        local bob = ns.sessions["7-1"].items[100].entries.Bob
        expect.near(bob.gainMain, 0.2)
        expect.eq(bob.choice, "need")
    end)

    it("sends its choice to the whole raid", function()
        local ns = member()
        shareLoot()
        local request = ns.Interest.Consider("7-1", 100, LINK, { gainMain = 0.12, upgrade = true }, "Chef")
        ns.Interest.Answer(request, "off")
        expect.eq(texts()[2], "RAID CHOICE^7-1^100^off")
        expect.eq(ns.sessions["7-1"].items[100].entries.Moi.choice, "off")
    end)

    it("shows the ranking without the master looter's buttons", function()
        local ns = member()
        shareLoot()
        SlashCmdList.RAIDLOOT("show")
        local tab = ns.LootTab
        expect.eq(tab.session.id, "7-1")
        expect.falsy(tab.Button("give"):IsShown())
        expect.falsy(tab.Button("announce"):IsShown())
        tab.SelectPlayer("Bob")
        expect.isNil(tab.selected)
        expect.falsy(tab.rows[2].noaddon)
    end)

    it("marks an item given when the master looter says so", function()
        local ns = member()
        shareLoot()
        WowStub.Fire("CHAT_MSG_ADDON", "RaidLoot", "AWARD^7-1^100^Bob", "RAID", "Intrus")
        expect.isNil(ns.sessions["7-1"].items[100].awarded)
        WowStub.Fire("CHAT_MSG_ADDON", "RaidLoot", "AWARD^7-1^100^Bob", "RAID", "Chef-Méphisto")
        expect.same(ns.sessions["7-1"].items[100].awarded, { "Bob" })
        expect.eq(ns.received.Bob, 1)
        WowStub.Fire("CHAT_MSG_ADDON", "RaidLoot", "AWARD^7-1^100^Bob", "RAID", "Chef-Méphisto")
        expect.eq(ns.received.Bob, 1)
    end)

    it("ignores a share from someone who is not the master looter", function()
        local ns = member()
        WowStub.Fire("CHAT_MSG_ADDON", "RaidLoot", "SHARE^7-1^Ragnaros", "RAID", "Intrus")
        expect.isNil(ns.sessions["7-1"])
    end)

    it("keeps whispering to the master looter when the ranking isn't shared", function()
        local ns = member()
        WowStub.Fire("CHAT_MSG_ADDON", "RaidLoot", "LOOT^7-1^" .. LINK, "RAID", "Chef-Méphisto")
        expect.isNil(ns.sessions["7-1"])
        expect.eq(WowStub.sent[1].channel, "WHISPER")
    end)
end)

describe("Shared ranking, master looter side", function()
    local function master(share)
        ForeverLevelingBiS_API = WowStub.FakeFLB({ gains = { [100] = { 0.08 } } })
        WowStub.raid = { { name = "Moi", class = "WARRIOR" }, { name = "Bob", class = "MAGE" } }
        WowStub.loot = { { link = LINK, quality = 4, source = "boss" } }
        WowStub.equippable = { [100] = true }
        RaidLootDB = { options = { rankingVisibleToRaid = share } }
        local ns = loadAddon(ALL_FILES)
        WowStub.Fire("ADDON_LOADED", "RaidLoot")
        WowStub.Fire("PLAYER_LOGIN")
        WowStub.Fire("LOOT_OPENED")
        return ns
    end

    it("announces the share before the loot, and its own score", function()
        local ns = master(true)
        local sid = ns.currentSession.id
        expect.same(texts(), {
            "RAID HELLO^" .. ns.VERSION,
            "RAID SHARE^" .. sid .. "^-",
            "RAID LOOT^" .. sid .. "^" .. LINK,
            "RAID SCORE^" .. sid .. "^100^0.08^-^fury^-",
        })
    end)

    it("tells the raid who got the item", function()
        local ns = master(true)
        ns.Award.Give(ns.currentSession, 100, "Bob")
        expect.eq(texts()[#texts()], "RAID AWARD^" .. ns.currentSession.id .. "^100^Bob")
    end)

    it("shares nothing when the option is off", function()
        local ns = master(false)
        ns.Award.Give(ns.currentSession, 100, "Bob")
        for _, text in ipairs(texts()) do
            expect.falsy(text:find("SHARE", 1, true) or text:find("AWARD", 1, true) or text:find("SCORE", 1, true))
        end
    end)
end)

describe("Resizable window", function()
    local function boot(saved)
        RaidLootDB = saved
        ForeverLevelingBiS_API = WowStub.FakeFLB({})
        local ns = loadAddon(ALL_FILES)
        WowStub.Fire("ADDON_LOADED", "RaidLoot")
        WowStub.Fire("PLAYER_LOGIN")
        SlashCmdList.RAIDLOOT("show")
        return ns
    end

    local function width(columns, key)
        for _, column in ipairs(columns) do
            if column.key == key then return column.width, column.x end
        end
    end

    it("gives the extra width to one column", function()
        local ns = boot()
        local cols = ns.Present.Columns(ns.LootTab.COLUMNS, 600, "gain")
        expect.eq(width(cols, "gain"), 140 + 600 - 488)
        expect.eq(select(2, width(cols, "choice")), 8 + 22 + 96 + 76 + 252)
        expect.eq(width(ns.Present.Columns(ns.LootTab.COLUMNS, 300, "gain"), "gain"), 140)
    end)

    it("lays out every tab again when the window is resized", function()
        local ns = boot()
        expect.eq(width(ns.LootTab.columns, "gain"), 140 + 495 - 488)
        ns.MainWindow.Layout(1000, 600)
        expect.eq(width(ns.LootTab.columns, "gain"), 140 + (998 - 211 - 32) - 488)
        expect.eq(width(ns.HistoryTab.columns, "item"), 152 + (998 - 210 - 33) - 488)
    end)

    it("hides the item list in compact mode and remembers it", function()
        local ns = boot()
        ns.LootTab.Button("list").scripts.OnClick()
        expect.truthy(ns.LootTab.compact)
        expect.eq(ns.LootTab.ListWidth(), 0)
        expect.eq(ns.MainWindow.MinWidth(), ns.MainWindow.COMPACT_WIDTH)
        local saved = RaidLootDB
        WowStub.Reset()
        ns = boot(saved)
        expect.truthy(ns.LootTab.compact)
    end)
end)
