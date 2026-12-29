package.path = "./tests/?.lua;" .. package.path

local T = require("framework")
require("wow_stub")
T.beforeEach = WowStub.Reset
WowStub.Reset()
BASELINE_GLOBALS = {}
for k in pairs(_G) do BASELINE_GLOBALS[k] = true end

local specs = {
    "tests/config_spec.lua",
    "tests/comm_spec.lua",
    "tests/score_spec.lua",
    "tests/session_spec.lua",
    "tests/ranking_spec.lua",
    "tests/core_spec.lua",
    "tests/loot_spec.lua",
    "tests/interest_spec.lua",
    "tests/window_spec.lua",
    "tests/tooltip_spec.lua",
    "tests/announce_spec.lua",
    "tests/award_spec.lua",
    "tests/history_spec.lua",
    "tests/options_spec.lua",
    "tests/share_spec.lua",
    "tests/report_spec.lua",
    "tests/cleanup_spec.lua",
}

for _, spec in ipairs(specs) do
    WowStub.Reset()
    local chunk, err = loadfile(spec)
    if not chunk then
        T.failed = T.failed + 1
        T.failures[#T.failures + 1] = { name = spec, err = err }
    else
        chunk()
    end
end

for _, failure in ipairs(T.failures) do
    print("FAIL " .. failure.name)
    print("     " .. tostring(failure.err):gsub("\n", "\n     "))
end
print(string.format("%d passed, %d failed", T.passed, T.failed))
os.exit(T.failed == 0 and 0 or 1)
