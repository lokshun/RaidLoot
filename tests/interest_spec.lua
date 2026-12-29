local LINK = "|cffa335ee|Hitem:100::::::::60:::::|h[Test]|h|r"

local function boot(apiOpts)
    ForeverLevelingBiS_API = WowStub.FakeFLB(apiOpts or {})
    local ns = loadAddon(ALL_FILES)
    WowStub.Fire("ADDON_LOADED", "RaidLoot")
    WowStub.Fire("PLAYER_LOGIN")
    return ns
end

local function lastSent()
    return WowStub.sent[#WowStub.sent]
end

describe("Interest.ShouldAsk", function()
    local ns = loadAddon(LOGIC_FILES)
    local ShouldAsk = ns.Interest.ShouldAsk

    it("never asks without a usable gain", function()
        expect.falsy(ShouldAsk(nil, false))
        expect.falsy(ShouldAsk({}, false))
    end)

    it("asks only for upgrades when the option is on", function()
        expect.falsy(ShouldAsk({ gainMain = 0.01, upgrade = false }, true))
        expect.truthy(ShouldAsk({ gainMain = 0.08, upgrade = true }, true))
    end)

    it("asks for any usable item when the option is off", function()
        expect.truthy(ShouldAsk({ gainMain = -0.02, upgrade = false }, false))
        expect.truthy(ShouldAsk({ gainOff = 0.01 }, false))
    end)
end)

describe("Interest popup from a member's LOOT", function()
    local function receiveLoot(ns)
        WowStub.units = { raid3 = "Chef" }
        WowStub.lootMethod = { "master", nil, 3 }
        WowStub.Fire("CHAT_MSG_ADDON", "RaidLoot", "LOOT^7-1^" .. LINK, "RAID", "Chef")
    end

    it("shows a popup with the gains for an upgrade", function()
        local ns = boot({ gains = { [100] = { 0.12 } } })
        receiveLoot(ns)
        expect.eq(ns.Popup.ActiveCount(), 1)
        expect.eq(ns.Interest.PendingCount(), 1)
    end)

    it("shows no popup for an item that isn't an upgrade", function()
        local ns = boot({ gains = { [100] = { 0.01 } } })
        receiveLoot(ns)
        expect.eq(ns.Popup.ActiveCount(), 0)
    end)

    it("whispers CHOICE to the master looter when a button is clicked", function()
        local ns = boot({ gains = { [100] = { 0.12 } } })
        receiveLoot(ns)
        local request = ns.Interest.Consider("7-1", 100, LINK, { gainMain = 0.12, upgrade = true }, "Chef")
        request.frame.buttons.off.scripts.OnClick()
        local msg = lastSent()
        expect.eq(msg.channel, "WHISPER")
        expect.eq(msg.target, "Chef")
        expect.eq(msg.text, "CHOICE^7-1^100^off")
        expect.eq(ns.Popup.ActiveCount(), 0)
    end)

    it("closes on timeout without sending a choice", function()
        local ns = boot({ gains = { [100] = { 0.12 } } })
        receiveLoot(ns)
        local sentBefore = #WowStub.sent
        WowStub.RunTimers()
        expect.eq(ns.Popup.ActiveCount(), 0)
        expect.eq(ns.Interest.PendingCount(), 0)
        expect.eq(#WowStub.sent, sentBefore)
    end)

    it("ignores a second answer and an unknown choice", function()
        local ns = boot({ gains = { [100] = { 0.12 } } })
        receiveLoot(ns)
        local request = ns.Interest.Consider("7-1", 100, LINK, { gainMain = 0.12, upgrade = true }, "Chef")
        expect.falsy(ns.Interest.Answer(request, "maybe"))
        expect.truthy(ns.Interest.Answer(request, "need"))
        expect.falsy(ns.Interest.Answer(request, "pass"))
    end)

    it("reuses closed popup frames", function()
        local ns = boot({ gains = { [100] = { 0.12 } } })
        local r1 = ns.Interest.Consider("1-1", 100, LINK, { gainMain = 0.1, upgrade = true }, "Chef")
        local frame = r1.frame
        ns.Interest.Answer(r1, "pass")
        local r2 = ns.Interest.Consider("1-2", 100, LINK, { gainMain = 0.1, upgrade = true }, "Chef")
        expect.eq(r2.frame, frame)
    end)
end)

describe("Interest on the master looter's side", function()
    it("stores the master looter's own choice locally", function()
        local ns = boot({ gains = { [100] = { 0.12 } } })
        local session = ns.Session.New("7-1", "Moi")
        session:AddItem(LINK)
        ns.sessions["7-1"] = session
        local request = ns.Interest.Consider("7-1", 100, LINK, { gainMain = 0.12, upgrade = true }, nil)
        ns.Interest.Answer(request, "need")
        expect.eq(session:Entries(100)[1].choice, "need")
        expect.eq(#WowStub.sent, 0)
    end)

    it("stores CHOICE whispers in its session", function()
        local ns = boot({})
        local session = ns.Session.New("7-1", "Moi")
        session:AddItem(LINK)
        ns.sessions["7-1"] = session
        WowStub.Fire("CHAT_MSG_ADDON", "RaidLoot", "CHOICE^7-1^100^off", "WHISPER", "Bob")
        expect.eq(session:Entries(100)[1].choice, "off")
    end)

    it("ignores CHOICE for a session it doesn't lead", function()
        local ns = boot({})
        local session = ns.Session.New("7-1", "Chef")
        session:AddItem(LINK)
        ns.sessions["7-1"] = session
        WowStub.Fire("CHAT_MSG_ADDON", "RaidLoot", "CHOICE^7-1^100^off", "WHISPER", "Bob")
        expect.eq(#session:Entries(100), 0)
    end)
end)
