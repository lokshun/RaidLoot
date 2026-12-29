local LINK = "|cffa335ee|Hitem:19019::::::::60:::::|h[Thunderfury, Blessed Blade of the Windseeker]|h|r"

describe("Comm encoding", function()
    local ns = loadAddon(LOGIC_FILES)
    local Comm = ns.Comm

    it("encodes nil, integers and fractions compactly", function()
        expect.eq(Comm.Encode(nil), "-")
        expect.eq(Comm.Encode(12), "12")
        expect.eq(Comm.Encode(0.125), "0.125")
        expect.eq(Comm.Encode(-0.05), "-0.05")
        expect.eq(Comm.Encode(1 / 3), "0.3333")
    end)

    it("refuses a field containing the separator", function()
        expect.raises(function() Comm.Encode("a^b") end, "separator")
    end)

    it("round-trips a message", function()
        local text = Comm.Serialize("CHOICE", "123-1", 19019, "need")
        local msgType, fields = Comm.Deserialize(text)
        expect.eq(msgType, "CHOICE")
        expect.same(fields, { "123-1", "19019", "need" })
    end)

    it("keeps empty fields", function()
        local _, fields = Comm.Deserialize("X^^b^")
        expect.same(fields, { "", "b", "" })
    end)

    it("refuses messages over 255 bytes", function()
        expect.raises(function() Comm.Serialize("X", string.rep("a", 300)) end, "too long")
    end)

    it("round-trips a score, nils included", function()
        local text = Comm.EncodeScore("9-2", 19019, { gainMain = 0.1234, spec = "fury", pctBis = 0.9 })
        local msgType, fields = Comm.Deserialize(text)
        expect.eq(msgType, "SCORE")
        local sid, itemID, data = Comm.DecodeScore(fields)
        expect.eq(sid, "9-2")
        expect.eq(itemID, 19019)
        expect.near(data.gainMain, 0.1234)
        expect.isNil(data.gainOff)
        expect.eq(data.spec, "fury")
        expect.near(data.pctBis, 0.9)
    end)
end)

describe("Comm.PackLoot", function()
    local ns = loadAddon(LOGIC_FILES)
    local Comm = ns.Comm

    it("splits item links over several messages of 255 bytes at most", function()
        local links = {}
        for i = 1, 6 do links[i] = LINK end
        local messages = Comm.PackLoot("1-1", links)
        expect.truthy(#messages > 1)
        local count = 0
        for _, text in ipairs(messages) do
            expect.truthy(#text <= 255, "length " .. #text)
            local msgType, fields = Comm.Deserialize(text)
            expect.eq(msgType, "LOOT")
            expect.eq(fields[1], "1-1")
            count = count + #fields - 1
        end
        expect.eq(count, 6)
    end)

    it("returns no message for no item", function()
        expect.same(Comm.PackLoot("1-1", {}), {})
    end)
end)

describe("Comm.Dispatch", function()
    it("calls the handler for the message type with sender and fields", function()
        local ns = loadAddon(LOGIC_FILES)
        local got
        ns.Comm.On("PING", function(sender, fields, channel) got = { sender, fields[1], channel } end)
        expect.truthy(ns.Comm.Dispatch("PING^42", "RAID", "Bob"))
        expect.same(got, { "Bob", "42", "RAID" })
    end)

    it("ignores unknown message types", function()
        local ns = loadAddon(LOGIC_FILES)
        expect.falsy(ns.Comm.Dispatch("NOPE^1", "RAID", "Bob"))
    end)
end)
