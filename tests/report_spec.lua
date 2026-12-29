local function link(id, name)
    return "|cnIQ4:|Hitem:" .. id .. "::::::::60:::::|h[" .. (name or "Item " .. id) .. "]|h|r"
end

local function at(day, hour, min)
    return os.time({ year = 2026, month = 12, day = day, hour = hour, min = min or 0 })
end

local function boot()
    ForeverLevelingBiS_API = WowStub.FakeFLB({})
    WowStub.raid = { { name = "Moi", class = "WARRIOR" }, { name = "Bob-Méphisto", class = "MAGE" },
        { name = "Al-Méphisto", class = "MAGE" }, { name = "Zed-Méphisto", class = "MAGE" } }
    local ns = loadAddon(ALL_FILES)
    WowStub.Fire("ADDON_LOADED", "RaidLoot")
    WowStub.Fire("PLAYER_LOGIN")
    return ns
end

local function chatTexts()
    local out = {}
    for i, m in ipairs(WowStub.chat) do out[i] = m.text end
    return out
end

describe("Night report", function()
    it("lists players by items received, then by name", function()
        local ns = boot()
        ns.History.Add({ time = at(29, 21), player = "Bob", link = link(1) })
        ns.History.Add({ time = at(29, 21, 30), player = "Al", link = link(2) })
        ns.History.Add({ time = at(29, 22), player = "Bob", link = link(3) })
        ns.History.Add({ time = at(29, 22, 10), player = "Moi", link = link(4) })
        expect.same(ns.History.Summary("2026-12-29", at(29, 23)), {
            "RaidLoot - Tonight - 29/12: 4 items, 3 players",
            "Bob (2): Item 1, Item 3",
            "Al (1): Item 2",
            "Moi (1): Item 4",
        })
    end)

    it("is nil for a night without items", function()
        local ns = boot()
        expect.isNil(ns.History.Summary("2026-12-29"))
        expect.falsy(ns.History.Announce("2026-12-29"))
        expect.falsy(ns.History.Announce(nil))
    end)

    it("splits a player's line before the chat limit", function()
        local ns = boot()
        local long = string.rep("x", 100)
        for i = 1, 4 do ns.History.Add({ time = at(29, 21, i), player = "Bob", link = link(i, long .. i) }) end
        local lines = ns.History.Summary("2026-12-29", at(29, 23))
        expect.eq(#lines, 3)
        for _, line in ipairs(lines) do expect.truthy(#line <= ns.History.CHAT_LIMIT, line) end
        expect.truthy(lines[2]:find("^Bob %(4%): x+1, x+2,$"), lines[2])
        expect.truthy(lines[3]:find("^  x+3, x+4$"), lines[3])
    end)

    it("is sent to the raid with /raidloot report", function()
        local ns = boot()
        ns.History.Add({ time = time(), player = "Bob", link = link(1) })
        SlashCmdList.RAIDLOOT("report")
        local texts = chatTexts()
        expect.eq(#texts, 2)
        expect.eq(WowStub.chat[1].channel, "RAID")
        expect.eq(texts[2], "Bob (1): Item 1")
    end)

    it("says so when nothing was given tonight", function()
        boot()
        SlashCmdList.RAIDLOOT("report")
        expect.eq(#WowStub.chat, 0)
        expect.eq(WowStub.printed[#WowStub.printed], "|cff33ccffRaidLoot|r No item given tonight.")
    end)

    it("announces the selected night from the history tab", function()
        local ns = boot()
        ns.History.Add({ time = at(22, 21), player = "Al", link = link(1) })
        ns.History.Add({ time = at(29, 21), player = "Bob", link = link(2) })
        SlashCmdList.RAIDLOOT("history")
        ns.HistoryTab.SelectNight("2026-12-22")
        ns.HistoryTab.Button("announce").scripts.OnClick()
        expect.eq(chatTexts()[2], "Al (1): Item 1")
    end)
end)

describe("Install check", function()
    local ns = loadAddon(LOGIC_FILES)

    it("compares versions by number", function()
        expect.truthy(ns.Check.Older("0.1.0", "0.2.0"))
        expect.truthy(ns.Check.Older("0.9", "0.10.0"))
        expect.falsy(ns.Check.Older("0.1.0", "0.1"))
        expect.falsy(ns.Check.Older("1.0.0", "0.9.9"))
    end)

    it("sorts members into ready, without addon, without FLB and outdated", function()
        local members = { { name = "Moi" }, { name = "Bob" }, { name = "Al" }, { name = "Zed" }, { name = "Old" } }
        local roster = {
            Moi = { version = "0.1.0", flb = 9 },
            Bob = { version = "0.1.0" },
            Zed = { version = "0.1.0", flb = 5 },
            Old = { version = "0.0.9", flb = 9 },
        }
        local report = ns.Check.Classify(members, roster, "0.1.0")
        expect.same(report.ok, { "Moi" })
        expect.same(report.noaddon, { "Al" })
        expect.same(report.noflb, { "Bob", "Zed" })
        expect.same(report.outdated, { "Old (0.0.9)" })
        expect.same(ns.Check.Lines(report, "0.1.0"), {
            "Install check: 1/5 ready",
            "Without RaidLoot: Al",
            "Without Forever Leveling BiS (API v6+): Bob, Zed",
            "Old RaidLoot (current 0.1.0): Old (0.0.9)",
        })
    end)

    it("says everyone is ready", function()
        local report = ns.Check.Classify({ { name = "Moi" } }, { Moi = { version = "0.1.0", flb = 9 } }, "0.1.0")
        expect.same(ns.Check.Lines(report, "0.1.0"), { "Install check: 1/1 ready", "Everyone is ready." })
    end)
end)

describe("/raidloot check", function()
    it("asks the group, then reports the answers", function()
        local ns = boot()
        SlashCmdList.RAIDLOOT("check")
        local hello = WowStub.sent[#WowStub.sent]
        expect.eq(hello.channel, "RAID")
        expect.truthy(hello.text:find("^HELLO"))
        WowStub.Fire("CHAT_MSG_ADDON", "RaidLoot", "HI^" .. ns.VERSION .. "^9", "WHISPER", "Bob-Méphisto")
        WowStub.Fire("CHAT_MSG_ADDON", "RaidLoot", "HI^" .. ns.VERSION .. "^-", "WHISPER", "Zed-Méphisto")
        expect.eq(WowStub.RunTimers(), 1)
        local printed = table.concat(WowStub.printed, "\n")
        expect.truthy(printed:find("Install check: 2/4 ready", 1, true))
        expect.truthy(printed:find("Without RaidLoot: Al", 1, true))
        expect.truthy(printed:find("API v6+): Zed", 1, true))
    end)

    it("does nothing outside a group", function()
        boot()
        WowStub.group = nil
        local before = #WowStub.sent
        SlashCmdList.RAIDLOOT("check")
        expect.eq(#WowStub.sent, before)
        expect.eq(WowStub.RunTimers(), 0)
        expect.eq(WowStub.printed[#WowStub.printed], "|cff33ccffRaidLoot|r You are not in a group.")
    end)
end)
