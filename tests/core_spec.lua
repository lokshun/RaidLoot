local LINK = "|cffa335ee|Hitem:100::::::::60:::::|h[Test]|h|r"

local function boot(apiOpts)
    if apiOpts then ForeverLevelingBiS_API = WowStub.FakeFLB(apiOpts) end
    local ns = loadAddon(ALL_FILES)
    WowStub.Fire("ADDON_LOADED", "RaidLoot")
    WowStub.Fire("PLAYER_LOGIN")
    return ns
end

describe("Globals", function()
    it("defines no global besides the saved variables and the slash command", function()
        boot({})
        local allowed = {
            RaidLootDB = true, SLASH_RAIDLOOT1 = true, SLASH_RAIDLOOT2 = true,
            ForeverLevelingBiS_API = true, C_PartyInfo = true, issecretvalue = true,
            RaidLoot_OnAddonCompartmentClick = true, BINDING_HEADER_RAIDLOOT = true,
            BINDING_NAME_RAIDLOOT_TOGGLE = true,
        }
        for k in pairs(_G) do
            if not BASELINE_GLOBALS[k] and not allowed[k] then error("unexpected global: " .. tostring(k)) end
        end
    end)
end)

describe("Core boot", function()
    it("creates the saved variables with defaults", function()
        boot({})
        expect.eq(RaidLootDB.options.popupTimeout, 60)
    end)

    it("warns when Forever Leveling BiS is missing", function()
        boot(nil)
        expect.truthy(WowStub.printed[1]:find("Forever Leveling BiS"))
    end)

    it("invalidates the BiS cache when FLB reports a change", function()
        boot({})
        expect.truthy(ForeverLevelingBiS_API.onChanged ~= nil)
    end)
end)

describe("Core protocol", function()
    it("answers HELLO with its version and the FLB API version", function()
        local ns = boot({})
        WowStub.Fire("CHAT_MSG_ADDON", "RaidLoot", "HELLO^0.1.0", "RAID", "Chef-Realm")
        local msg = WowStub.sent[1]
        expect.eq(msg.channel, "WHISPER")
        expect.eq(msg.target, "Chef")
        expect.eq(msg.text, "HI^" .. ns.VERSION .. "^9")
    end)

    it("scores LOOT items from the master looter and whispers SCORE back", function()
        WowStub.units = { raid3 = "Chef" }
        WowStub.lootMethod = { "master", nil, 3 }
        boot({ gains = { [100] = { 0.12 } } })
        WowStub.Fire("CHAT_MSG_ADDON", "RaidLoot", "LOOT^7-1^" .. LINK, "RAID", "Chef-Realm")
        local msg = WowStub.sent[1]
        expect.eq(msg.target, "Chef")
        expect.eq(msg.text, "SCORE^7-1^100^0.12^-^fury^-")
    end)

    it("ignores LOOT from someone who is not the master looter", function()
        WowStub.units = { raid3 = "Chef" }
        WowStub.lootMethod = { "master", nil, 3 }
        boot({ gains = { [100] = { 0.12 } } })
        WowStub.Fire("CHAT_MSG_ADDON", "RaidLoot", "LOOT^7-1^" .. LINK, "RAID", "Intrus")
        expect.eq(#WowStub.sent, 0)
    end)

    it("falls back to the group leader when there is no master looter", function()
        WowStub.lootMethod = { "group" }
        WowStub.leaders = { Chef = true }
        boot({ gains = { [100] = { 0.12 } } })
        WowStub.Fire("CHAT_MSG_ADDON", "RaidLoot", "LOOT^7-1^" .. LINK, "RAID", "Chef")
        expect.eq(#WowStub.sent, 1)
    end)

    it("reads the numeric loot method of C_PartyInfo.GetLootMethod", function()
        WowStub.units = { raid3 = "Chef" }
        C_PartyInfo = { GetLootMethod = function() return 2, nil, 3 end }
        local ns = boot({})
        expect.truthy(ns.IsFromMasterLooter("Chef"))
        expect.falsy(ns.IsFromMasterLooter("Intrus"))
    end)

    it("recognises the player as master looter from the values seen in game", function()
        C_PartyInfo = { GetLootMethod = function() return 2, 0, 1 end }
        for _, group in ipairs({ "raid", "party" }) do
            WowStub.group = group
            local ns = boot({})
            expect.truthy(ns.IsMasterLooter(), group)
            expect.falsy(ns.IsFromMasterLooter("Intrus"), group)
        end
    end)

    it("uses the party unit outside a raid even when a raid index is given", function()
        WowStub.group = "party"
        WowStub.units = { party2 = "Chef" }
        C_PartyInfo = { GetLootMethod = function() return 2, 2, 3 end }
        local ns = boot({})
        expect.truthy(ns.IsFromMasterLooter("Chef"))
    end)

    it("falls back to the group leader when the loot method is secret", function()
        WowStub.leaders = { Chef = true }
        C_PartyInfo = { GetLootMethod = function() return "SECRET", nil, 3 end }
        issecretvalue = function(v) return v == "SECRET" end
        local ns = boot({})
        expect.truthy(ns.IsFromMasterLooter("Chef"))
        expect.falsy(ns.IsFromMasterLooter("Intrus"))
    end)

    it("stores SCORE replies in the master looter's session", function()
        local ns = boot({})
        local session = ns.Session.New("7-1", "Moi")
        session:AddItem(LINK)
        ns.sessions["7-1"] = session
        WowStub.Fire("CHAT_MSG_ADDON", "RaidLoot", "SCORE^7-1^100^0.08^-^arms^0.9", "WHISPER", "Bob")
        local entry = session:Entries(100)[1]
        expect.eq(entry.player, "Bob")
        expect.near(entry.gainMain, 0.08)
        expect.near(entry.pctBis, 0.9)
    end)
end)

describe("Core /raidloot test", function()
    it("prints the player's own score for a link", function()
        boot({ gains = { [100] = { 0.123 } }, totals = { worn = 90, best = 100 } })
        SlashCmdList.RAIDLOOT("test " .. LINK)
        local last = WowStub.printed[#WowStub.printed]
        expect.truthy(last:find("+12.3%", 1, true), last)
        expect.truthy(last:find("90%", 1, true), last)
    end)

    it("opens the interest popup and stores the choice in the test session", function()
        local ns = boot({ gains = { [100] = { 0.123 } } })
        ns.Config.Set("popupOnlyUpgrades", false)
        SlashCmdList.RAIDLOOT("test " .. LINK)
        expect.eq(ns.Popup.ActiveCount(), 1)
        local sid, session = next(ns.sessions)
        local request = ns.Interest.Consider(sid, 100, LINK, { gainMain = 0.123 }, nil)
        request.frame.buttons.need.scripts.OnClick()
        expect.eq(session:Entries(100)[1].choice, "need")
    end)

    it("prints usage without a link", function()
        boot({})
        SlashCmdList.RAIDLOOT("test")
        expect.truthy(WowStub.printed[#WowStub.printed]:find("Usage"))
    end)
end)

describe("Addon version", function()
    it("reads the packaged version from the toc", function()
        WowStub.metadata.Version = "v0.2.0-alpha"
        expect.eq(boot({}).VERSION, "v0.2.0-alpha")
    end)

    it("is dev in a git checkout, where the toc keeps its token", function()
        expect.eq(boot({}).VERSION, "dev")
    end)
end)
