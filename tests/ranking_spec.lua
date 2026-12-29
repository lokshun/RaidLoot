local function names(entries)
    local out = {}
    for i, e in ipairs(entries) do out[i] = e.player end
    return out
end

describe("Ranking.Sort", function()
    local ns = loadAddon(LOGIC_FILES)
    local Ranking = ns.Ranking

    it("orders groups need, off, none, pass, no addon", function()
        local entries = {
            { player = "Pass", choice = "pass", gainMain = 0.5 },
            { player = "None", gainMain = 0.3 },
            { player = "Zed", noaddon = true },
            { player = "Off", choice = "off", gainOff = 0.4 },
            { player = "Need", choice = "need", gainMain = 0.01 },
        }
        expect.same(names(Ranking.Sort(entries)), { "Need", "Off", "None", "Pass", "Zed" })
    end)

    it("ranks by gain inside a group, nil gains last", function()
        local entries = {
            { player = "A", choice = "need", gainMain = 0.05 },
            { player = "B", choice = "need" },
            { player = "C", choice = "need", gainMain = 0.12 },
        }
        expect.same(names(Ranking.Sort(entries)), { "C", "A", "B" })
    end)

    it("uses the off spec gain for an off spec choice", function()
        local entries = {
            { player = "A", choice = "off", gainMain = 0.9, gainOff = 0.02 },
            { player = "B", choice = "off", gainOff = 0.07 },
        }
        expect.same(names(Ranking.Sort(entries)), { "B", "A" })
    end)

    it("breaks gain ties with the lowest % of BiS first", function()
        local entries = {
            { player = "A", choice = "need", gainMain = 0.1, pctBis = 0.95 },
            { player = "B", choice = "need", gainMain = 0.1, pctBis = 0.7 },
            { player = "C", choice = "need", gainMain = 0.1 },
        }
        expect.same(names(Ranking.Sort(entries)), { "B", "A", "C" })
    end)

    it("breaks full ties by name so the order is stable", function()
        local entries = {
            { player = "Bob", choice = "need", gainMain = 0.1 },
            { player = "Al", choice = "need", gainMain = 0.1 },
        }
        expect.same(names(Ranking.Sort(entries)), { "Al", "Bob" })
    end)

    it("applies the equity malus per item received", function()
        local entries = {
            { player = "Lucky", choice = "need", gainMain = 0.10, received = 2 },
            { player = "Fresh", choice = "need", gainMain = 0.08 },
        }
        expect.same(names(Ranking.Sort(entries, 0)), { "Lucky", "Fresh" })
        expect.same(names(Ranking.Sort(entries, 0.02)), { "Fresh", "Lucky" })
    end)
end)

describe("Ranking.Top", function()
    local ns = loadAddon(LOGIC_FILES)

    it("keeps the best candidates, without pass, no addon or nil gain", function()
        local entries = {
            { player = "A", choice = "need", gainMain = 0.1 },
            { player = "B", choice = "pass", gainMain = 0.9 },
            { player = "C", noaddon = true },
            { player = "D", gainMain = 0.2 },
            { player = "E", choice = "need" },
            { player = "F", choice = "off", gainOff = 0.3 },
        }
        expect.same(names(ns.Ranking.Top(entries, 3)), { "A", "F", "D" })
        expect.same(names(ns.Ranking.Top(entries, 1)), { "A" })
    end)
end)
