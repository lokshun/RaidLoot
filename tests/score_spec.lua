local LINK = "|cffa335ee|Hitem:100::::::::60:::::|h[Test]|h|r"

local function setup(opts)
    local ns = loadAddon(LOGIC_FILES)
    local api = WowStub.FakeFLB(opts)
    ns.Score.api = api
    return ns.Score, api
end

describe("Score availability", function()
    it("is unavailable without Forever Leveling BiS", function()
        local ns = loadAddon(LOGIC_FILES)
        expect.falsy(ns.Score.IsAvailable())
        expect.isNil(ns.Score.Evaluate(LINK))
    end)

    it("is unavailable below API v6", function()
        local Score = setup({ version = 5 })
        expect.falsy(Score.IsAvailable())
    end)
end)

describe("Score.Evaluate", function()
    it("reads the main spec gain and the best off spec gain", function()
        local Score = setup({
            lines = { { spec = "fury" }, { spec = "protection" }, { spec = "arms" } },
            gains = { [100] = { 0.02, 0.08, 0.11 } },
        })
        local r = Score.Evaluate(LINK)
        expect.near(r.gainMain, 0.02)
        expect.near(r.gainOff, 0.11)
        expect.eq(r.offSpec, "arms")
        expect.eq(r.spec, "fury")
        expect.truthy(r.upgrade, "off spec reaches UPGRADE_GAIN")
        expect.falsy(r.loading)
    end)

    it("is not an upgrade below UPGRADE_GAIN", function()
        local Score = setup({ gains = { [100] = { 0.049 } } })
        expect.falsy(Score.Evaluate(LINK).upgrade)
    end)

    it("leaves gains nil when no spec can use the item", function()
        local Score = setup({ lines = { { spec = "fury" }, { spec = "protection" } } })
        local r = Score.Evaluate(LINK)
        expect.isNil(r.gainMain)
        expect.isNil(r.gainOff)
        expect.falsy(r.upgrade)
    end)

    it("computes % of BiS from GetTotals once until invalidated", function()
        local Score, api = setup({ totals = { worn = 400, best = 500 } })
        expect.near(Score.Evaluate(LINK).pctBis, 0.8)
        Score.Evaluate(LINK)
        expect.eq(api.totalsCalls, 1)
        api.totals = { worn = 450, best = 500 }
        Score.Invalidate()
        expect.near(Score.Evaluate(LINK).pctBis, 0.9)
        expect.eq(api.totalsCalls, 2)
    end)

    it("leaves % of BiS nil without a BiS total", function()
        local Score = setup({ totals = { worn = 400 } })
        expect.isNil(Score.Evaluate(LINK).pctBis)
    end)
end)

describe("Score.EvaluateWhenReady", function()
    it("retries while the item is loading", function()
        local Score = setup({ gains = { [100] = { 0.1 } }, loading = { [100] = 2 } })
        local got
        Score.EvaluateWhenReady(LINK, function(r) got = r end)
        expect.isNil(got)
        WowStub.RunTimers()
        expect.isNil(got)
        WowStub.RunTimers()
        expect.near(got.gainMain, 0.1)
        expect.falsy(got.loading)
    end)

    it("gives up after MAX_TRIES and returns the loading result", function()
        local Score = setup({ loading = { [100] = 99 } })
        local got
        Score.EvaluateWhenReady(LINK, function(r) got = r end)
        for _ = 1, Score.MAX_TRIES do WowStub.RunTimers() end
        expect.truthy(got.loading)
    end)

    it("calls back with nil when FLB is missing", function()
        local ns = loadAddon(LOGIC_FILES)
        local called, got = false, "x"
        ns.Score.EvaluateWhenReady(LINK, function(r) called, got = true, r end)
        expect.truthy(called)
        expect.isNil(got)
    end)
end)
