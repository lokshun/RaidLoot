local function link(id)
    return "|cffa335ee|Hitem:" .. id .. "::::::::60:::::|h[Item " .. id .. "]|h|r"
end

local function at(day, hour, min)
    return os.time({ year = 2026, month = 12, day = day, hour = hour, min = min or 0 })
end

local function boot(saved)
    RaidLootDB = saved
    ForeverLevelingBiS_API = WowStub.FakeFLB({})
    WowStub.raid = { { name = "Moi", class = "WARRIOR" }, { name = "Bob", class = "MAGE" } }
    local ns = loadAddon(ALL_FILES)
    WowStub.Fire("ADDON_LOADED", "RaidLoot")
    WowStub.Fire("PLAYER_LOGIN")
    return ns
end

describe("History nights", function()
    local ns = loadAddon(LOGIC_FILES)

    it("counts a raid past midnight in the evening it started", function()
        expect.eq(ns.History.NightKey(at(29, 21)), "2026-12-29")
        expect.eq(ns.History.NightKey(at(30, 2)), "2026-12-29")
        expect.eq(ns.History.NightKey(at(30, 7)), "2026-12-30")
    end)
end)

describe("History store", function()
    it("keeps entries per night, newest night first", function()
        local ns = boot()
        ns.History.Add({ time = at(22, 21), player = "Al", link = link(1) })
        ns.History.Add({ time = at(29, 21), player = "Bob", link = link(2) })
        ns.History.Add({ time = at(30, 1), player = "Moi", link = link(3) })
        expect.same(ns.History.Nights(), { "2026-12-29", "2026-12-22" })
        expect.eq(#ns.History.Night("2026-12-29"), 2)
        expect.same(RaidLootDB.history["2026-12-22"][1].player, "Al")
    end)

    it("counts tonight's items per player", function()
        local ns = boot()
        ns.History.Add({ time = at(29, 21), player = "Bob" })
        ns.History.Add({ time = at(29, 22), player = "Bob" })
        ns.History.Add({ time = at(22, 21), player = "Al" })
        expect.same(ns.History.ReceivedTonight(at(30, 0, 30)), { Bob = 2 })
    end)

    it("formats an entry and exports a night as text", function()
        local ns = boot()
        ns.History.Add({ time = at(29, 21, 43), player = "Bob", link = link(2), gain = 0.12, choice = "need",
            boss = "Ragnaros" })
        ns.History.Add({ time = at(29, 22, 5), player = "Al", link = link(3) })
        expect.eq(ns.History.Export("2026-12-29"),
            "RaidLoot - 2026-12-29\n21:43 Item 2 > Bob (+12.0%, Need) - Ragnaros\n22:05 Item 3 > Al (none)")
    end)
end)

describe("History from awards", function()
    local function lootBoss(ns)
        WowStub.target = { name = "Ragnaros", dead = true }
        WowStub.loot = { { link = link(101), quality = 4, source = "boss" } }
        WowStub.equippable = { [101] = true }
        WowStub.Fire("LOOT_OPENED")
        return ns.currentSession
    end

    it("records the winner with gain, choice and boss", function()
        local ns = boot()
        local s = lootBoss(ns)
        s:SetScore(101, "Bob", { gainMain = 0.12 })
        s:SetChoice(101, "Bob", "need")
        ns.Award.Give(s, 101, "Bob")
        local entry = ns.History.Night(ns.History.NightKey(time()))[1]
        expect.eq(entry.player, "Bob")
        expect.eq(entry.itemID, 101)
        expect.near(entry.gain, 0.12)
        expect.eq(entry.choice, "need")
        expect.eq(entry.boss, "Ragnaros")
    end)

    it("restores tonight's received counts after a reload", function()
        local saved = { history = { [os.date("%Y-%m-%d", time() - 6 * 3600)] = { { time = time(), player = "Bob" } } } }
        local ns = boot(saved)
        expect.eq(ns.received.Bob, 1)
    end)
end)

describe("History window", function()
    it("says when there is nothing yet", function()
        local ns = boot()
        expect.falsy(ns.HistoryWindow.Show())
        expect.truthy(WowStub.printed[#WowStub.printed]:find("No item given"))
    end)

    it("shows the latest night and steps to older ones", function()
        local ns = boot()
        ns.History.Add({ time = at(22, 21), player = "Al", link = link(1) })
        ns.History.Add({ time = at(29, 21), player = "Bob", link = link(2) })
        SlashCmdList.RAIDLOOT("history")
        local W = ns.HistoryWindow
        expect.truthy(W.IsShown())
        expect.truthy(W.lines[1]:find("Bob", 1, true))
        expect.falsy(W.Button("next").enabled)
        W.Button("prev").scripts.OnClick()
        expect.truthy(W.lines[1]:find("Al", 1, true))
        expect.falsy(W.Button("prev").enabled)
    end)

    it("puts the night's text in the export box", function()
        local ns = boot()
        ns.History.Add({ time = at(29, 21), player = "Bob", link = link(2) })
        ns.HistoryWindow.Show()
        ns.HistoryWindow.Button("export").scripts.OnClick()
        expect.eq(ns.HistoryWindow.exportText, ns.History.Export("2026-12-29"))
    end)
end)
