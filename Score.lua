local _, ns = ...

local Score = {}
ns.Score = Score

Score.MIN_API = 6
Score.DEFAULT_UPGRADE_GAIN = 0.05
Score.RETRY_DELAY = 1
Score.MAX_TRIES = 5

local pctBisCache, pctBisValid

local function getAPI()
    return Score.api or ForeverLevelingBiS_API
end

function Score.IsAvailable()
    local api = getAPI()
    return api ~= nil and (api.version or 1) >= Score.MIN_API
end

function Score.Invalidate()
    pctBisValid = false
end

function Score.GetPctBis()
    if not pctBisValid then
        local api = getAPI()
        local totals = api and api.GetTotals and api.GetTotals(1)
        pctBisCache = nil
        if totals and totals.worn and totals.best and totals.best > 0 then
            pctBisCache = totals.worn / totals.best
        end
        pctBisValid = true
    end
    return pctBisCache
end

function Score.Evaluate(link)
    if not Score.IsAvailable() then return nil end
    local api = getAPI()
    local gainMain, loading = api.GetGain(link, 1)
    local result = { gainMain = gainMain, loading = loading and true or false }

    local lines = api.GetSpecLines() or {}
    for line = 2, #lines do
        local gain, lineLoading = api.GetGain(link, line)
        if lineLoading then result.loading = true end
        if gain and (result.gainOff == nil or gain > result.gainOff) then
            result.gainOff = gain
            result.offSpec = lines[line].spec
        end
    end

    result.spec = (api.GetSpec())
    result.pctBis = Score.GetPctBis()

    local threshold = api.UPGRADE_GAIN or Score.DEFAULT_UPGRADE_GAIN
    result.upgrade = (result.gainMain ~= nil and result.gainMain >= threshold)
        or (result.gainOff ~= nil and result.gainOff >= threshold)
    return result
end

function Score.EvaluateWhenReady(link, callback, tries)
    tries = tries or 1
    local result = Score.Evaluate(link)
    if result and result.loading and tries < Score.MAX_TRIES then
        C_Timer.After(Score.RETRY_DELAY, function()
            Score.EvaluateWhenReady(link, callback, tries + 1)
        end)
        return
    end
    callback(result)
end
