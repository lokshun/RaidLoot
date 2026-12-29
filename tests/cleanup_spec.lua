local function link(id)
    return "|cnIQ4:|Hitem:" .. id .. "::::::::60:::::|h[Item " .. id .. "]|h|r"
end

local function at(day, hour, min)
    return os.time({ year = 2026, month = 12, day = day, hour = hour, min = min or 0 })
end

local function boot()
    ForeverLevelingBiS_API = WowStub.FakeFLB({})
    WowStub.raid = { { name = "Moi", class = "WARRIOR" }, { name = "Bob-Méphisto", class = "MAGE" } }
    local ns = loadAddon(ALL_FILES)
    WowStub.Fire("ADDON_LOADED", "RaidLoot")
    WowStub.Fire("PLAYER_LOGIN")
    return ns
end

local function lootAndGive(ns, player)
    WowStub.loot = { { link = link(101), quality = 4, source = "boss" } }
    WowStub.equippable = { [101] = true }
    WowStub.Fire("LOOT_OPENED")
    local s = ns.currentSession
    ns.Award.Give(s, 101, player)
    return s
end

describe("History cleanup", function()
    it("removes a wrong award and frees the item to give again", function()
        local ns = boot()
        local s = lootAndGive(ns, "Bob")
        local key = ns.History.NightKey(time())
        expect.eq(ns.received.Bob, 1)
        expect.eq(ns.History.Night(key)[1].sid, s.id)
        expect.truthy(ns.History.Remove(key, 1))
        expect.same(ns.History.Nights(), {})
        expect.same(s.items[101].awarded, {})
        expect.isNil(ns.received.Bob)
        expect.eq(ns.Award.Remaining(s.items[101]), 1)
    end)

    it("ignores an unknown entry", function()
        local ns = boot()
        expect.falsy(ns.History.Remove("2026-12-29", 1))
        expect.falsy(ns.History.RemoveNight("2026-12-29"))
    end)

    it("keeps other entries of the night", function()
        local ns = boot()
        ns.History.Add({ time = at(29, 21), player = "Al", link = link(1) })
        ns.History.Add({ time = at(29, 22), player = "Bob", link = link(2) })
        ns.History.Remove("2026-12-29", 1)
        local night = ns.History.Night("2026-12-29")
        expect.eq(#night, 1)
        expect.eq(night[1].player, "Bob")
    end)

    it("deletes a row from the tab in two clicks", function()
        local ns = boot()
        ns.History.Add({ time = at(29, 21), player = "Al", link = link(1) })
        ns.History.Add({ time = at(29, 22), player = "Bob", link = link(2) })
        SlashCmdList.RAIDLOOT("history")
        local T = ns.HistoryTab
        expect.falsy(T.Delete(2))
        expect.eq(T.confirm, 2)
        expect.eq(#ns.History.Night("2026-12-29"), 2)
        expect.truthy(T.Delete(2))
        expect.isNil(T.confirm)
        expect.eq(#ns.History.Night("2026-12-29"), 1)
        expect.eq(#T.lines, 1)
    end)

    it("cancels the confirmation when another night is picked", function()
        local ns = boot()
        ns.History.Add({ time = at(22, 21), player = "Al", link = link(1) })
        ns.History.Add({ time = at(29, 21), player = "Bob", link = link(2) })
        SlashCmdList.RAIDLOOT("history")
        local T = ns.HistoryTab
        T.Delete(1)
        T.SelectNight("2026-12-22")
        expect.isNil(T.confirm)
        expect.falsy(T.Delete(1))
        expect.eq(#ns.History.Night("2026-12-22"), 1)
    end)

    it("deletes the whole night with its button, then shows the next one", function()
        local ns = boot()
        ns.History.Add({ time = at(22, 21), player = "Al", link = link(1) })
        ns.History.Add({ time = at(29, 21), player = "Bob", link = link(2) })
        SlashCmdList.RAIDLOOT("history")
        local button = ns.HistoryTab.Button("deleteNight")
        button.scripts.OnClick()
        expect.eq(button.label.text, "Confirm?")
        button.scripts.OnClick()
        expect.same(ns.History.Nights(), { "2026-12-22" })
        expect.eq(ns.HistoryTab.night, "2026-12-22")
        expect.eq(button.label.text, "Delete the night")
    end)
end)

describe("/raidloot diag", function()
    local function printed()
        return table.concat(WowStub.printed, "\n")
    end

    it("reports a missing master loot API as manual give", function()
        boot()
        SlashCmdList.RAIDLOOT("diag")
        local text = printed()
        expect.truthy(text:find("GiveMasterLoot: missing", 1, true))
        expect.truthy(text:find("GetLootMethod: master, 0, nil", 1, true))
        expect.truthy(text:find("You are master looter: yes", 1, true))
        expect.truthy(text:find("Give: manual", 1, true))
    end)

    it("lists the candidates when a corpse is open", function()
        boot()
        WowStub.MasterLootAPI({ "Moi", "Bob-Méphisto" })
        WowStub.loot = { { link = link(101), quality = 4, source = "boss" } }
        SlashCmdList.RAIDLOOT("diag")
        local text = printed()
        expect.truthy(text:find("Candidates for slot 1: Moi, Bob", 1, true))
        expect.truthy(text:find("Give: in game", 1, true))
    end)

    it("asks to open a corpse when none is open", function()
        boot()
        WowStub.MasterLootAPI({})
        SlashCmdList.RAIDLOOT("diag")
        expect.truthy(printed():find("Open a corpse", 1, true))
    end)

    it("shows secret values and errors without failing", function()
        local ns = boot()
        issecretvalue = function(v) return v == "hidden" end
        expect.eq(ns.Diag.Call(function() return "hidden", 1 end), "secret, 1")
        expect.eq(ns.Diag.Call(function() error("boom") end), "error")
        expect.eq(ns.Diag.Call(nil), "missing")
        expect.eq(ns.Diag.Call(function() end), "nil")
    end)
end)
