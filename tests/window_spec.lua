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

describe("RankingWindow.FormatRow", function()
    local ns = loadAddon(ALL_FILES)
    local F = ns.RankingWindow.FormatRow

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

describe("RankingWindow in a raid", function()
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
        local W = ns.RankingWindow
        expect.truthy(W.IsShown())
        expect.eq(W.itemID, 101)
        expect.same(names(W.rows), { "Moi", "Bob" })
        expect.eq(W.rows[2].reason, "noaddon")
    end)

    it("merges a raid roster name with realm into the player's own row", function()
        local ns = boot({ gains = { [101] = { 0.06 } } })
        WowStub.raid = { { name = "Moi-Méphisto", class = "WARRIOR" }, { name = "Bob-Méphisto", class = "MAGE" } }
        WowStub.Fire("LOOT_OPENED")
        local rows = ns.RankingWindow.rows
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
        expect.same(names(ns.RankingWindow.rows), { "Bob", "Moi" })
    end)

    it("refreshes when a member answers", function()
        local ns = boot()
        WowStub.Fire("LOOT_OPENED")
        local sid = ns.currentSession.id
        WowStub.Fire("CHAT_MSG_ADDON", "RaidLoot", "HI^0.1.0^9", "WHISPER", "Bob")
        expect.truthy(ns.RankingWindow.rows[1].waiting or ns.RankingWindow.rows[2].waiting)
        WowStub.Fire("CHAT_MSG_ADDON", "RaidLoot", "SCORE^" .. sid .. "^101^0.15^-^fire^0.8", "WHISPER", "Bob")
        WowStub.Fire("CHAT_MSG_ADDON", "RaidLoot", "CHOICE^" .. sid .. "^101^need", "WHISPER", "Bob")
        local top = ns.RankingWindow.rows[1]
        expect.eq(top.player, "Bob")
        expect.eq(top.choice, "need")
    end)

    it("switches item when a tab is selected", function()
        local ns = boot()
        WowStub.Fire("LOOT_OPENED")
        ns.RankingWindow.SelectItem(102)
        expect.eq(ns.RankingWindow.itemID, 102)
    end)

    it("toggles with /raidloot show", function()
        local ns = boot()
        SlashCmdList.RAIDLOOT("show")
        expect.truthy(WowStub.printed[#WowStub.printed]:find("No loot"))
        WowStub.Fire("LOOT_OPENED")
        SlashCmdList.RAIDLOOT("show")
        expect.falsy(ns.RankingWindow.IsShown())
        SlashCmdList.RAIDLOOT("show")
        expect.truthy(ns.RankingWindow.IsShown())
    end)
end)
