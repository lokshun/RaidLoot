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

local function sessionWith(ns, sid, ids)
    local s = ns.Session.New(sid, "Moi")
    for _, id in ipairs(ids) do s:AddItem(link(id)) end
    ns.SetCurrentSession(s)
    return s
end

describe("Tooltip.Lines", function()
    it("lists the top 3 with gain and choice", function()
        local ns = boot()
        local s = sessionWith(ns, "1-1", { 100 })
        s:SetScore(100, "Al", { gainMain = 0.05 })
        s:SetScore(100, "Bob", { gainMain = 0.12 })
        s:SetChoice(100, "Bob", "need")
        s:SetScore(100, "Cid", { gainOff = 0.2 })
        s:SetChoice(100, "Cid", "off")
        s:SetScore(100, "Dan", { gainMain = 0.01 })
        s:SetScore(100, "Eve", { gainMain = 0.5 })
        s:SetChoice(100, "Eve", "pass")
        expect.same(ns.Tooltip.Lines(100), {
            "RaidLoot: top 3",
            "1. Bob +12.0% (Need)",
            "2. Cid +20.0% (Off spec)",
            "3. Al +5.0% (No answer)",
        })
    end)

    it("says nobody wants it when no one has a usable gain", function()
        local ns = boot()
        local s = sessionWith(ns, "1-1", { 100 })
        s:SetScore(100, "Al", {})
        expect.same(ns.Tooltip.Lines(100), { "RaidLoot: top 3", "Nobody wants it yet" })
    end)

    it("returns nil for an item in no session", function()
        local ns = boot()
        sessionWith(ns, "1-1", { 100 })
        expect.isNil(ns.Tooltip.Lines(999))
    end)

    it("uses the latest session holding the item", function()
        local ns = boot()
        local old = sessionWith(ns, "1-1", { 100 })
        old:SetScore(100, "Old", { gainMain = 0.1 })
        local new = sessionWith(ns, "1-2", { 100 })
        new:SetScore(100, "New", { gainMain = 0.1 })
        sessionWith(ns, "1-3", { 200 })
        expect.eq(ns.Tooltip.FindSession(100), new)
    end)
end)

describe("Tooltip hook", function()
    it("adds the lines to the game tooltip through TooltipDataProcessor", function()
        local ns = boot()
        local s = sessionWith(ns, "1-1", { 100 })
        s:SetScore(100, "Bob", { gainMain = 0.12 })
        local lines = WowStub.HoverItem(GameTooltip, 100)
        expect.same(lines, { " ", "RaidLoot: top 3", "1. Bob +12.0% (No answer)" })
    end)

    it("leaves other tooltips and unknown items alone", function()
        local ns = boot()
        sessionWith(ns, "1-1", { 100 })
        expect.same(WowStub.HoverItem(WowStub.Widget(), 100), {})
        expect.same(WowStub.HoverItem(GameTooltip, 999), {})
    end)

    it("falls back to OnTooltipSetItem without TooltipDataProcessor", function()
        TooltipDataProcessor = nil
        local ns = boot()
        local s = sessionWith(ns, "1-1", { 100 })
        s:SetScore(100, "Bob", { gainMain = 0.12 })
        function GameTooltip:GetItem() return "Item 100", link(100) end
        GameTooltip.scripts.OnTooltipSetItem(GameTooltip)
        expect.eq(GameTooltip.lines[3], "1. Bob +12.0% (No answer)")
    end)
end)
