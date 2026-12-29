local T = { passed = 0, failed = 0, failures = {} }
local stack = {}

function describe(name, fn)
    stack[#stack + 1] = name
    fn()
    stack[#stack] = nil
end

function it(name, fn)
    local full = table.concat(stack, " > ") .. " > " .. name
    if T.beforeEach then T.beforeEach() end
    local ok, err = xpcall(fn, debug.traceback)
    if ok then
        T.passed = T.passed + 1
    else
        T.failed = T.failed + 1
        T.failures[#T.failures + 1] = { name = full, err = err }
    end
end

local function fail(msg, level)
    error(msg, (level or 1) + 2)
end

local function show(v)
    if type(v) == "string" then return string.format("%q", v) end
    return tostring(v)
end

local function deepEqual(a, b)
    if a == b then return true end
    if type(a) ~= "table" or type(b) ~= "table" then return false end
    for k, v in pairs(a) do
        if not deepEqual(v, b[k]) then return false end
    end
    for k in pairs(b) do
        if a[k] == nil then return false end
    end
    return true
end

expect = {}

function expect.eq(actual, expected, msg)
    if actual ~= expected then
        fail((msg and msg .. ": " or "") .. "expected " .. show(expected) .. ", got " .. show(actual))
    end
end

function expect.near(actual, expected, eps, msg)
    eps = eps or 1e-9
    if type(actual) ~= "number" or math.abs(actual - expected) > eps then
        fail((msg and msg .. ": " or "") .. "expected ~" .. show(expected) .. ", got " .. show(actual))
    end
end

function expect.same(actual, expected, msg)
    if not deepEqual(actual, expected) then
        fail((msg and msg .. ": " or "") .. "tables differ")
    end
end

function expect.isNil(actual, msg)
    if actual ~= nil then fail((msg and msg .. ": " or "") .. "expected nil, got " .. show(actual)) end
end

function expect.truthy(actual, msg)
    if not actual then fail((msg and msg .. ": " or "") .. "expected truthy, got " .. show(actual)) end
end

function expect.falsy(actual, msg)
    if actual then fail((msg and msg .. ": " or "") .. "expected falsy, got " .. show(actual)) end
end

function expect.raises(fn, pattern)
    local ok, err = pcall(fn)
    if ok then fail("expected an error") end
    if pattern and not tostring(err):find(pattern) then
        fail("error " .. show(tostring(err)) .. " does not match " .. show(pattern))
    end
end

LOGIC_FILES = {
    "Locales/enUS.lua", "Locales/frFR.lua", "Config.lua", "Comm.lua", "Score.lua", "Session.lua", "Ranking.lua", "Loot.lua", "Interest.lua", "UI/Theme.lua", "Present.lua",
    "UI/Popup.lua", "UI/LootTab.lua", "UI/HistoryTab.lua", "UI/OptionsTab.lua", "UI/MainWindow.lua",
    "UI/MinimapButton.lua", "UI/OptionsPanel.lua", "Tooltip.lua", "Announce.lua", "Award.lua", "History.lua",
    "Options.lua", "Check.lua", "Diag.lua",
}
ALL_FILES = { unpack(LOGIC_FILES) }
ALL_FILES[#ALL_FILES + 1] = "Core.lua"

function loadAddon(files, ns)
    ns = ns or {}
    for _, file in ipairs(files) do
        local chunk = assert(loadfile(file))
        chunk("RaidLoot", ns)
    end
    return ns
end

return T
