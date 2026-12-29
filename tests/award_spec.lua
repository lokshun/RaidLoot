local function link(id)
    return "|cffa335ee|Hitem:" .. id .. "::::::::60:::::|h[Item " .. id .. "]|h|r"
end

local function boot()
    ForeverLevelingBiS_API = WowStub.FakeFLB({})
    WowStub.raid = { { name = "Moi-Méphisto", class = "WARRIOR" }, { name = "Bob-Méphisto", class = "MAGE" } }
    WowStub.loot = {
        { link = link(101), quality = 4, source = "boss" },
        { link = link(102), quality = 4, source = "boss" },
        { link = link(102), quality = 4, source = "boss" },
    }
    WowStub.equippable = { [101] = true, [102] = true }
    local ns = loadAddon(ALL_FILES)
    WowStub.Fire("ADDON_LOADED", "RaidLoot")
    WowStub.Fire("PLAYER_LOGIN")
    WowStub.Fire("LOOT_OPENED")
    return ns, ns.currentSession
end

describe("Award with the master loot API", function()
    it("gives the item to the matching candidate and announces it", function()
        WowStub.MasterLootAPI({ "Moi-Méphisto", "Bob-Méphisto" })
        local ns, s = boot()
        local ok, how = ns.Award.Give(s, 101, "Bob")
        expect.truthy(ok)
        expect.eq(how, "given")
        expect.same(WowStub.given, { { slot = 1, index = 2 } })
        expect.eq(WowStub.chat[#WowStub.chat].text, "RaidLoot - " .. link(101) .. " goes to Bob")
        expect.same(s.items[101].awarded, { "Bob" })
        expect.eq(ns.received.Bob, 1)
    end)

    it("refuses when the loot window is closed", function()
        WowStub.MasterLootAPI({ "Bob" })
        local ns, s = boot()
        WowStub.loot = {}
        local ok, reason = ns.Award.Give(s, 101, "Bob")
        expect.falsy(ok)
        expect.eq(reason, "closed")
        expect.isNil(s.items[101].awarded)
    end)

    it("refuses a player who isn't a loot candidate", function()
        WowStub.MasterLootAPI({ "Moi" })
        local ns, s = boot()
        local ok, reason = ns.Award.Give(s, 101, "Bob")
        expect.falsy(ok)
        expect.eq(reason, "candidate")
        expect.eq(#WowStub.given, 0)
    end)

    it("gives each copy of a duplicate item, then refuses", function()
        WowStub.MasterLootAPI({ "Moi", "Bob" })
        local ns, s = boot()
        expect.truthy(ns.Award.Give(s, 102, "Bob"))
        WowStub.loot[2] = {}
        expect.truthy(ns.Award.Give(s, 102, "Moi"))
        expect.same(WowStub.given, { { slot = 2, index = 2 }, { slot = 3, index = 1 } })
        local ok, reason = ns.Award.Give(s, 102, "Bob")
        expect.falsy(ok)
        expect.eq(reason, "done")
    end)
end)

describe("Award without the master loot API", function()
    it("records the award for a manual hand-over", function()
        local ns, s = boot()
        local ok, how = ns.Award.Give(s, 101, "Bob")
        expect.truthy(ok)
        expect.eq(how, "manual")
        expect.same(s.items[101].awarded, { "Bob" })
    end)

    it("tells the master looter to hand it over", function()
        local ns, s = boot()
        ns.Award.GiveAndReport(s, 101, "Bob")
        expect.truthy(WowStub.printed[#WowStub.printed]:find("Hand the item over", 1, true))
    end)
end)

describe("Award from the loot tab", function()
    it("gives in two clicks: pick a row, then confirm", function()
        WowStub.MasterLootAPI({ "Moi", "Bob" })
        local ns, s = boot()
        local give = ns.LootTab.Button("give")
        expect.falsy(give.enabled)
        ns.LootTab.SelectPlayer("Bob")
        expect.eq(give.label.text, "Give to Bob")
        give.scripts.OnClick()
        expect.eq(give.label.text, "Confirm?")
        expect.eq(#WowStub.given, 0)
        give.scripts.OnClick()
        expect.eq(#WowStub.given, 1)
        expect.same(s.items[101].awarded, { "Bob" })
        expect.eq(give.label.text, "Given")
        expect.falsy(give.enabled)
    end)

    it("cancels the confirmation when another player is picked", function()
        WowStub.MasterLootAPI({ "Moi", "Bob" })
        local ns = boot()
        ns.LootTab.SelectPlayer("Bob")
        ns.LootTab.Button("give").scripts.OnClick()
        ns.LootTab.SelectPlayer("Moi")
        ns.LootTab.Button("give").scripts.OnClick()
        expect.eq(#WowStub.given, 0)
        expect.eq(ns.LootTab.Button("give").label.text, "Confirm?")
    end)

    it("shows the items received tonight and lowers the gain with the equity malus", function()
        local ns, s = boot()
        s:SetScore(101, "Bob", { gainMain = 0.10 })
        s:SetScore(101, "Moi", { gainMain = 0.08 })
        ns.Award.Give(s, 102, "Bob")
        ns.Config.Set("equityMalus", 0.05)
        ns.LootTab.SelectItem(101)
        local rows = ns.LootTab.rows
        expect.eq(rows[1].player, "Moi")
        expect.eq(ns.Present.FormatRow(rows[2]).received, "1")
        expect.eq(ns.Tooltip.TopLines(s, 101)[1], "1. Moi +8.0% (No answer)")
    end)
end)
