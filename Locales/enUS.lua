local _, ns = ...

local L = setmetatable({}, { __index = function(_, key) return key end })
ns.L = L

L.NO_FLB = "Forever Leveling BiS is missing or too old (API v6 needed). RaidLoot is disabled."
L.NO_SCORE = "No score for this item (not gear, or your specs can't use it)."
L.TEST_USAGE = "Usage: /raidloot test <item link>"
L.TEST_RESULT = "%s: main spec %s, off spec %s, %s of your BiS."
L.HELP = "Commands: /raidloot show (ranking window), /raidloot test <item link>"
L.NO_SESSION = "No loot yet this session."
L.WINDOW_TITLE = "RaidLoot"
L.COLUMN_PLAYER = "Player"
L.COLUMN_SPEC = "Spec"
L.COLUMN_GAIN = "Gain"
L.COLUMN_CHOICE = "Choice"
L.COLUMN_PCTBIS = "BiS"
L.STATUS_NO_ADDON = "No addon"
L.STATUS_NO_FLB = "No FLB"
L.STATUS_WAITING = "Waiting"
L.STATUS_NO_ANSWER = "No answer"
L.TOOLTIP_HEADER = "RaidLoot: top 3"
L.TOOLTIP_NOBODY = "Nobody wants it yet"
L.NONE = "none"
L.CHOICE_NEED = "Need"
L.CHOICE_OFF = "Off spec"
L.CHOICE_PASS = "Pass"
L.POPUP_GAINS = "Main spec %s, off spec %s"
