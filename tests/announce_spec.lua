local function link(id)
    return "|cffa335ee|Hitem:" .. id .. "::::::::60:::::|h[Item " .. id .. "]|h|r"
end

local function boot()
    ForeverLevelingBiS_API = WowStub.FakeFLB({})
    local ns = loadAddon(ALL_FILES)
    WowStub.Fire("ADDON_LOADED", "RaidLoot")
    WowStub.Fire("PLAYER_LOGIN")
    return ns
end

local function scoredSession(ns)
    local s = ns.Session.New("1-1", "Moi")
    s:AddItem(link(100))
    s:AddItem(link(200))
    s:SetScore(100, "Bob", { gainMain = 0.12 })
    s:SetChoice(100, "Bob", "need")
    s:SetScore(100, "Al", { gainMain = 0.05 })
    ns.SetCurrentSession(s)
    return s
end

local function chatTexts()
    local out = {}
    for i, m in ipairs(WowStub.chat) do out[i] = m.text end
    return out
end

describe("Announce.Lines", function()
    it("starts with the item link, then the top 3", function()
        local ns = boot()
        local s = scoredSession(ns)
        expect.same(ns.Announce.Lines(s, 100), {
            "RaidLoot - " .. link(100) .. ": top 3",
            "1. Bob +12.0% (Need)",
            "2. Al +5.0% (No answer)",
        })
    end)

    it("says nobody wants it when the top is empty", function()
        local ns = boot()
        local s = scoredSession(ns)
        expect.eq(ns.Announce.Lines(s, 200)[2], "Nobody wants it yet")
    end)

    it("returns nil for an item outside the session", function()
        local ns = boot()
        expect.isNil(ns.Announce.Lines(scoredSession(ns), 999))
        expect.isNil(ns.Announce.Lines(nil, 100))
    end)
end)

describe("Announce.Item", function()
    it("sends each line to the raid channel", function()
        local ns = boot()
        local s = scoredSession(ns)
        expect.truthy(ns.Announce.Item(s, 100))
        expect.eq(#WowStub.chat, 3)
        expect.eq(WowStub.chat[1].channel, "RAID")
        expect.eq(WowStub.chat[2].text, "1. Bob +12.0% (Need)")
    end)

    it("uses the party channel in a party", function()
        WowStub.group = "party"
        local ns = boot()
        ns.Announce.Item(scoredSession(ns), 100)
        expect.eq(WowStub.chat[1].channel, "PARTY")
    end)

    it("prints locally when solo", function()
        WowStub.group = nil
        local ns = boot()
        ns.Announce.Item(scoredSession(ns), 100)
        expect.eq(#WowStub.chat, 0)
        expect.truthy(WowStub.printed[#WowStub.printed]:find("Al", 1, true))
    end)
end)

describe("Announce from the ranking window", function()
    it("announces the shown item when the button is clicked", function()
        local ns = boot()
        scoredSession(ns)
        ns.RankingWindow.SelectItem(100)
        ns.RankingWindow.Button("announce").scripts.OnClick()
        expect.eq(chatTexts()[1], "RaidLoot - " .. link(100) .. ": top 3")
    end)

    it("announces the shown item with /raidloot announce", function()
        local ns = boot()
        scoredSession(ns)
        ns.RankingWindow.SelectItem(200)
        SlashCmdList.RAIDLOOT("announce")
        expect.eq(chatTexts()[1], "RaidLoot - " .. link(200) .. ": top 3")
    end)

    it("explains when there is nothing to announce", function()
        boot()
        SlashCmdList.RAIDLOOT("announce")
        expect.eq(#WowStub.chat, 0)
        expect.truthy(WowStub.printed[#WowStub.printed]:find("No loot"))
    end)
end)
