local _, ns = ...

local L = setmetatable({}, { __index = function(_, key) return key end })
ns.L = L

L.NO_FLB = "Forever Leveling BiS is missing or too old (API v6 needed). RaidLoot is disabled."
L.NO_SCORE = "No score for this item (not gear, or your specs can't use it)."
L.TEST_USAGE = "Usage: /raidloot test <item link>"
L.TEST_RESULT = "%s: main spec %s, off spec %s, %s of your BiS."
L.HELP = "Commands: /raidloot test <item link>"
L.NONE = "none"
L.CHOICE_NEED = "Need"
L.CHOICE_OFF = "Off spec"
L.CHOICE_PASS = "Pass"
L.POPUP_GAINS = "Main spec %s, off spec %s"
