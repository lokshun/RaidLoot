local function link(id)
    return "|cffa335ee|Hitem:" .. id .. "::::::::60:::::|h[Item " .. id .. "]|h|r"
end

local function names(rows)
    local out = {}
    for i, r in ipairs(rows) do out[i] = r.player end
    return out
end

describe("Ranking.BuildRows", function()
    local ns = loadAddon(LOGIC_FILES)

    local function session()
        local s = ns.Session.New("1-1", "Moi")
        s:AddItem(link(100))
        return s
    end

    local members = {
        { name = "Moi", class = "WARRIOR" },
        { name = "Bob", class = "MAGE" },
        { name = "Zed", class = "MAGE" },
        { name = "Nof", class = "MAGE" },
        { name = "Wait", class = "MAGE" },
    }
    local roster = { Moi = { flb = 9 }, Bob = { flb = 9 }, Nof = { version = "0.1.0" }, Wait = { flb = 9 } }

    it("gives every group member a row with its status", function()
        local s = session()
        s:SetScore(100, "Moi", { gainMain = 0.05 })
        s:SetScore(100, "Bob", { gainMain = 0.10 })
        s:SetChoice(100, "Bob", "need")
        local rows = ns.Ranking.BuildRows(s, 100, members, roster, 0)
        expect.same(names(rows), { "Bob", "Moi", "Wait", "Nof", "Zed" })
        expect.eq(rows[1].class, "MAGE")
        expect.truthy(rows[3].waiting)
        expect.eq(rows[4].reason, "noflb")
        expect.eq(rows[5].reason, "noaddon")
    end)

    it("keeps players who answered and then left the group", function()
        local s = session()
        s:SetScore(100, "Gone", { gainMain = 0.2 })
        local rows = ns.Ranking.BuildRows(s, 100, { { name = "Moi" } }, roster, 0)
        expect.same(names(rows), { "Gone", "Moi" })
    end)

    it("doesn't change the session's entries", function()
        local s = session()
        s:SetScore(100, "Moi", { gainMain = 0.05 })
        ns.Ranking.BuildRows(s, 100, members, roster, 0)
        expect.isNil(s:Entries(100)[1].class)
    end)
end)

describe("Present.FormatRow", function()
    local ns = loadAddon(ALL_FILES)
    local F = ns.Present.FormatRow

    it("shows gain, choice and % of BiS for a scored row", function()
        local t = F({ player = "Bob", spec = "fire", scored = true, gainMain = 0.1, choice = "need", pctBis = 0.82 })
        expect.same(t, { player = "Bob", spec = "fire", gain = "+10.0%", choice = "Need", pctBis = "82%", received = "" })
    end)

    it("shows the off spec gain for an off spec choice", function()
        expect.eq(F({ player = "Bob", scored = true, gainMain = 0.3, gainOff = 0.04, choice = "off" }).gain, "+4.0%")
    end)

    it("labels rows without a score", function()
        expect.eq(F({ player = "A", noaddon = true, reason = "noaddon" }).choice, "No addon")
        expect.eq(F({ player = "A", noaddon = true, reason = "noflb" }).choice, "No FLB")
        expect.eq(F({ player = "A", waiting = true }).choice, "Waiting")
        expect.eq(F({ player = "A", waiting = true }).gain, "")
        expect.eq(F({ player = "A", scored = true }).choice, "No answer")
        expect.eq(F({ player = "A", scored = true }).gain, "none")
    end)
end)

describe("Loot tab in a raid", function()
    local function boot(apiOpts)
        ForeverLevelingBiS_API = WowStub.FakeFLB(apiOpts or {})
        WowStub.raid = { { name = "Moi", class = "WARRIOR" }, { name = "Bob", class = "MAGE" } }
        WowStub.loot = {
            { link = link(101), quality = 4, source = "boss" },
            { link = link(102), quality = 4, source = "boss" },
        }
        WowStub.equippable = { [101] = true, [102] = true }
        local ns = loadAddon(ALL_FILES)
        WowStub.Fire("ADDON_LOADED", "RaidLoot")
        WowStub.Fire("PLAYER_LOGIN")
        return ns
    end

    it("opens on the first item when the master looter loots a boss", function()
        local ns = boot({ gains = { [101] = { 0.06 } } })
        WowStub.Fire("LOOT_OPENED")
        local W = ns.LootTab
        expect.truthy(ns.MainWindow.IsShown())
        expect.eq(ns.MainWindow.tab, "loot")
        expect.eq(W.itemID, 101)
        expect.same(names(W.rows), { "Moi", "Bob" })
        expect.eq(W.rows[2].reason, "noaddon")
    end)

    it("merges a raid roster name with realm into the player's own row", function()
        local ns = boot({ gains = { [101] = { 0.06 } } })
        WowStub.raid = { { name = "Moi-Méphisto", class = "WARRIOR" }, { name = "Bob-Méphisto", class = "MAGE" } }
        WowStub.Fire("LOOT_OPENED")
        local rows = ns.LootTab.rows
        expect.same(names(rows), { "Moi", "Bob" })
        expect.truthy(rows[1].scored)
        expect.falsy(rows[1].noaddon)
    end)

    it("strips the realm from addon message senders", function()
        local ns = boot()
        WowStub.raid = { { name = "Moi-Méphisto", class = "WARRIOR" }, { name = "Bob-Méphisto", class = "MAGE" } }
        WowStub.Fire("LOOT_OPENED")
        local sid = ns.currentSession.id
        WowStub.Fire("CHAT_MSG_ADDON", "RaidLoot", "HI^0.1.0^9", "WHISPER", "Bob-Méphisto")
        WowStub.Fire("CHAT_MSG_ADDON", "RaidLoot", "SCORE^" .. sid .. "^101^0.15^-^fire^0.8", "WHISPER", "Bob-Méphisto")
        expect.same(names(ns.LootTab.rows), { "Bob", "Moi" })
    end)

    it("refreshes when a member answers", function()
        local ns = boot()
        WowStub.Fire("LOOT_OPENED")
        local sid = ns.currentSession.id
        WowStub.Fire("CHAT_MSG_ADDON", "RaidLoot", "HI^0.1.0^9", "WHISPER", "Bob")
        expect.truthy(ns.LootTab.rows[1].waiting or ns.LootTab.rows[2].waiting)
        WowStub.Fire("CHAT_MSG_ADDON", "RaidLoot", "SCORE^" .. sid .. "^101^0.15^-^fire^0.8", "WHISPER", "Bob")
        WowStub.Fire("CHAT_MSG_ADDON", "RaidLoot", "CHOICE^" .. sid .. "^101^need", "WHISPER", "Bob")
        local top = ns.LootTab.rows[1]
        expect.eq(top.player, "Bob")
        expect.eq(top.choice, "need")
    end)

    it("switches item when a tab is selected", function()
        local ns = boot()
        WowStub.Fire("LOOT_OPENED")
        ns.LootTab.SelectItem(102)
        expect.eq(ns.LootTab.itemID, 102)
    end)

    it("toggles with /raidloot show, with an empty state before any loot", function()
        local ns = boot()
        SlashCmdList.RAIDLOOT("show")
        expect.truthy(ns.MainWindow.IsShown())
        expect.same(ns.LootTab.rows, {})
        SlashCmdList.RAIDLOOT("show")
        expect.falsy(ns.MainWindow.IsShown())
        WowStub.Fire("LOOT_OPENED")
        expect.truthy(ns.MainWindow.IsShown())
        expect.eq(#ns.LootTab.rows, 2)
    end)

    it("switches tabs from the tab buttons and the slash commands", function()
        local ns = boot()
        SlashCmdList.RAIDLOOT("options")
        expect.eq(ns.MainWindow.tab, "options")
        ns.MainWindow.TabButton("history").scripts.OnClick()
        expect.eq(ns.MainWindow.tab, "history")
        SlashCmdList.RAIDLOOT("history")
        expect.falsy(ns.MainWindow.IsShown())
        expect.truthy(UISpecialFrames[1] == "RaidLootFrame")
    end)

    it("shows the players without the addon apart from the ranking", function()
        local ns = boot({ gains = { [101] = { 0.06 } } })
        WowStub.Fire("LOOT_OPENED")
        expect.same(names(ns.LootTab.ranked), { "Moi" })
    end)

    it("keeps the selected player while scores arrive, and resets it on another item", function()
        local ns = boot()
        WowStub.Fire("LOOT_OPENED")
        local sid = ns.currentSession.id
        ns.LootTab.SelectPlayer("Bob")
        WowStub.Fire("CHAT_MSG_ADDON", "RaidLoot", "SCORE^" .. sid .. "^101^0.15^-^fire^0.8", "WHISPER", "Bob")
        expect.eq(ns.LootTab.selected, "Bob")
        ns.LootTab.SelectItem(102)
        expect.isNil(ns.LootTab.selected)
    end)
end)

describe("Present", function()
    local ns = loadAddon(ALL_FILES)
    local P = ns.Present
    local rows = {
        { player = "A", scored = true, choice = "need", gainMain = 0.2 },
        { player = "B", scored = true, choice = "off", gainOff = 0.1 },
        { player = "C", scored = true, choice = "pass", gainMain = 0.3 },
        { player = "D", waiting = true },
        { player = "E", scored = true, gainMain = -0.02 },
        { player = "F", noaddon = true, reason = "noaddon" },
        { player = "G", noaddon = true, reason = "noflb" },
    }

    it("counts choices and players still waiting", function()
        expect.same(P.Counts(rows), { need = 1, off = 1, pass = 1, waiting = 1 })
    end)

    it("counts answers among players with the addon", function()
        local answered, total = P.Responses(rows)
        expect.eq(answered, 4)
        expect.eq(total, 5)
    end)

    it("puts players without the addon or FLB on one line", function()
        local ranked, noaddon, noflb = P.Split(rows)
        expect.eq(#ranked, 5)
        expect.eq(P.MissingLine(noaddon, noflb), "No addon: F  ·  No FLB: G")
        expect.eq(P.MissingLine({}, {}), "")
    end)

    it("sizes the gain bar against the best gain", function()
        expect.eq(P.MaxGain(rows, 0), 0.3)
        expect.near(P.GainBar(0.15, 0.3), 0.5)
        expect.eq(P.GainBar(-0.02, 0.3), 0)
        expect.eq(P.GainBar(nil, 0.3), 0)
        expect.eq(P.GainBar(0.1, 0), 0)
    end)

    it("gives an item's status", function()
        expect.same({ P.ItemStatus({ awarded = { "A" } }, rows) }, { "Given to A", "done" })
        expect.same({ P.ItemStatus({}, rows) }, { "4/5 answers", "waiting" })
        expect.same({ P.ItemStatus({}, { rows[1] }) }, { "1/1 answers, to give", "ready" })
    end)

    it("counts down the time left to answer", function()
        expect.eq(P.TimeLeft(1000, 60, 1020), 40)
        expect.eq(P.TimeLeft(1000, 60, 1100), 0)
        expect.eq(P.TimeLeft(nil, 60, 1020), 0)
    end)
end)

describe("Item colours", function()
    local ns = loadAddon(ALL_FILES)
    local UI = ns.UI

    it("reads the quality of this client's named link colours", function()
        local c = UI.LinkColor("|cnIQ4:|Hitem:101::::::::60:::::|h[Item 101]|h|r")
        expect.near(c[1], 0xa3 / 255)
        expect.near(c[2], 0x35 / 255)
        expect.near(c[3], 0xee / 255)
    end)

    it("prefers the game's quality colours when they exist", function()
        ITEM_QUALITY_COLORS = { [3] = { r = 0.1, g = 0.2, b = 0.3 } }
        local c = UI.LinkColor("|cnIQ3:|Hitem:5|h[X]|h|r")
        ITEM_QUALITY_COLORS = nil
        expect.same(c, { 0.1, 0.2, 0.3, 1 })
    end)

    it("still reads the older hex colours", function()
        local c = UI.LinkColor("|cff1eff00|Hitem:5|h[X]|h|r")
        expect.near(c[2], 1)
        expect.same(UI.LinkColor("[X]"), { 0.8, 0.8, 0.8, 1 })
    end)
end)
