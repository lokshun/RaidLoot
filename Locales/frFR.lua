local _, ns = ...

if GetLocale() ~= "frFR" then return end

local L = ns.L

L.NO_FLB = "Forever Leveling BiS est absent ou trop ancien (API v6 requise). RaidLoot est désactivé."
L.NO_SCORE = "Pas de score pour cet objet (pas un équipement, ou aucune de vos spés ne peut l'utiliser)."
L.TEST_USAGE = "Usage : /raidloot test <lien de l'objet>"
L.TEST_RESULT = "%s : main spé %s, off-spé %s, %s de votre BiS."
L.HELP = "Commandes : /raidloot show (fenêtre de classement), /raidloot announce (top 3 de l'objet affiché), /raidloot test <lien de l'objet>"
L.BUTTON_ANNOUNCE = "Annoncer"
L.ANNOUNCE_HEADER = "RaidLoot - %s : top 3"
L.NO_SESSION = "Pas encore de loot pendant cette session."
L.WINDOW_TITLE = "RaidLoot"
L.COLUMN_PLAYER = "Joueur"
L.COLUMN_SPEC = "Spé"
L.COLUMN_GAIN = "Gain"
L.COLUMN_CHOICE = "Choix"
L.COLUMN_PCTBIS = "BiS"
L.STATUS_NO_ADDON = "Sans addon"
L.STATUS_NO_FLB = "Sans FLB"
L.STATUS_WAITING = "En attente"
L.STATUS_NO_ANSWER = "Sans réponse"
L.TOOLTIP_HEADER = "RaidLoot : top 3"
L.TOOLTIP_NOBODY = "Personne n'en veut pour l'instant"
L.NONE = "aucun"
L.CHOICE_NEED = "Besoin"
L.CHOICE_OFF = "Off-spé"
L.CHOICE_PASS = "Passer"
L.POPUP_GAINS = "Main spé %s, off-spé %s"
