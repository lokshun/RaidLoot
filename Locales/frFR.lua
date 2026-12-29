local _, ns = ...

if GetLocale() ~= "frFR" then return end

local L = ns.L

L.NO_FLB = "Forever Leveling BiS est absent ou trop ancien (API v6 requise). RaidLoot est désactivé."
L.NO_SCORE = "Pas de score pour cet objet (pas un équipement, ou aucune de vos spés ne peut l'utiliser)."
L.TEST_USAGE = "Usage : /raidloot test <lien de l'objet>"
L.TEST_RESULT = "%s : main spé %s, off-spé %s, %s de votre BiS."
L.HELP = "Commandes : /raidloot test <lien de l'objet>"
L.NONE = "aucun"
L.CHOICE_NEED = "Besoin"
L.CHOICE_OFF = "Off-spé"
L.CHOICE_PASS = "Passer"
L.POPUP_GAINS = "Main spé %s, off-spé %s"
