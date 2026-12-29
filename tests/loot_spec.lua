local function link(id)
    return "|cffa335ee|Hitem:" .. id .. "::::::::60:::::|h[Item " .. id .. "]|h|r"
end

local function boot(apiOpts)
    ForeverLevelingBiS_API = WowStub.FakeFLB(apiOpts or {})
    local ns = loadAddon(ALL_FILES)
    WowStub.Fire("ADDON_LOADED", "RaidLoot")
    WowStub.Fire("PLAYER_LOGIN")
    return ns
end

local function bossLoot()
    WowStub.loot = {
        { link = link(101), quality = 4, source = "Creature-boss-1" },
        { link = link(102), quality = 3, source = "Creature-boss-1" },
        { link = link(103), quality = 4, source = "Creature-boss-1" },
        { link = link(104), quality = 5, source = "Creature-boss-1" },
    }
    WowStub.equippable = { [101] = true, [102] = true, [104] = true }
end

describe("Loot.Filter", function()
    local ns = loadAddon(LOGIC_FILES)
    local yes = function() return true end

    it("keeps equippable items at or above the minimum quality", function()
        local slots = {
            { link = link(1), quality = 4 },
            { link = link(2), quality = 3 },
            { link = link(3), quality = 5 },
            { link = link(4) },
        }
        local kept = ns.Loot.Filter(slots, 4, yes)
        expect.eq(#kept, 2)
        expect.eq(kept[1].link, link(1))
        expect.eq(kept[2].link, link(3))
    end)

    it("drops items that can't be equipped", function()
        local kept = ns.Loot.Filter({ { link = link(1), quality = 4 } }, 4, function() return false end)
        expect.eq(#kept, 0)
    end)
end)

describe("Loot.SourceKey", function()
    local ns = loadAddon(LOGIC_FILES)

    it("uses the corpse GUID when known", function()
        expect.eq(ns.Loot.SourceKey({ { link = link(1), source = "G1" } }), "G1")
    end)

    it("falls back to the item links", function()
        expect.eq(ns.Loot.SourceKey({ { link = "a" }, { link = "b" } }), "a,b")
    end)
end)

describe("Loot.OnLootOpened", function()
    it("opens a session with the kept items and sends LOOT to the raid", function()
        bossLoot()
        local ns = boot()
        WowStub.Fire("LOOT_OPENED")
        local sid, session = next(ns.sessions)
        expect.truthy(session, "session created")
        expect.same(session.order, { 101, 104 })
        expect.same(session.items[104].slots, { 4 })
        expect.eq(WowStub.sent[1].text, "HELLO^" .. ns.VERSION)
        local msg = WowStub.sent[2]
        expect.eq(msg.channel, "RAID")
        expect.eq(msg.text, "LOOT^" .. sid .. "^" .. link(101) .. "^" .. link(104))
    end)

    it("scores the master looter's own items locally", function()
        bossLoot()
        local ns = boot({ gains = { [101] = { 0.07 } } })
        local session = ns.Loot.OnLootOpened()
        local entry = session:Entries(101)[1]
        expect.eq(entry.player, "Moi")
        expect.near(entry.gainMain, 0.07)
        expect.eq(#WowStub.sent, 2, "HELLO and LOOT only, no whisper to self")
    end)

    it("does not resend when the same corpse is opened again", function()
        bossLoot()
        local ns = boot()
        expect.truthy(ns.Loot.OnLootOpened())
        expect.isNil(ns.Loot.OnLootOpened())
        expect.eq(#WowStub.sent, 2)
    end)

    it("uses the party channel in a party", function()
        bossLoot()
        WowStub.group = "party"
        local ns = boot()
        ns.Loot.OnLootOpened()
        expect.eq(WowStub.sent[1].channel, "PARTY")
    end)

    it("does nothing solo", function()
        bossLoot()
        WowStub.group = nil
        local ns = boot()
        expect.isNil(ns.Loot.OnLootOpened())
        expect.eq(#WowStub.sent, 0)
    end)

    it("does nothing when someone else is master looter", function()
        bossLoot()
        WowStub.units = { raid3 = "Chef" }
        WowStub.lootMethod = { "master", nil, 3 }
        local ns = boot()
        expect.isNil(ns.Loot.OnLootOpened())
    end)

    it("does nothing when nothing passes the filter", function()
        WowStub.loot = { { link = link(102), quality = 3, source = "trash" } }
        WowStub.equippable = { [102] = true }
        local ns = boot()
        expect.isNil(ns.Loot.OnLootOpened())
        expect.eq(#WowStub.sent, 0)
    end)

    it("follows the minimum quality option", function()
        bossLoot()
        local ns = boot()
        ns.Config.Set("minQuality", 3)
        local session = ns.Loot.OnLootOpened()
        expect.same(session.order, { 101, 102, 104 })
    end)
end)
