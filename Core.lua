local ADDON, ns = ...

local L = ns.L
local Comm, Score, Session = ns.Comm, ns.Score, ns.Session

ns.VERSION = "0.1.0"
ns.PREFIX = "RaidLoot"
ns.sessions = {}
ns.roster = {}

function ns.Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff33ccffRaidLoot|r " .. msg)
end

function ns.ShortName(name)
    if Ambiguate then return Ambiguate(name, "none") end
    return name
end

function ns.FormatGain(gain)
    if gain == nil then return L.NONE end
    return string.format("%+.1f%%", gain * 100)
end

function ns.FormatPct(pct)
    if pct == nil then return "?" end
    return string.format("%d%%", math.floor(pct * 100 + 0.5))
end

local function masterLooterUnit()
    if not GetLootMethod then return nil end
    local method, partyID, raidID = GetLootMethod()
    if method ~= "master" then return nil end
    if raidID then return "raid" .. raidID end
    if partyID == 0 then return "player" end
    if partyID then return "party" .. partyID end
end

function ns.IsFromMasterLooter(sender)
    local unit = masterLooterUnit()
    if unit then return UnitName(unit) == sender end
    return UnitIsGroupLeader(sender) and true or false
end

function ns.IsMasterLooter()
    return ns.IsFromMasterLooter(UnitName("player"))
end

function ns.ScoreLoot(sid, links, replyTo)
    local me = UnitName("player")
    for _, link in ipairs(links) do
        local itemID = Session.ItemID(link)
        if itemID then
            Score.EvaluateWhenReady(link, function(result)
                if replyTo then
                    Comm.SendRaw("WHISPER", replyTo, Comm.EncodeScore(sid, itemID, result or {}))
                elseif ns.sessions[sid] then
                    ns.sessions[sid]:SetScore(itemID, me, result or {})
                end
                ns.Interest.Consider(sid, itemID, link, result, replyTo)
            end)
        end
    end
end

Comm.On("HELLO", function(sender)
    local api = ForeverLevelingBiS_API
    Comm.Send("WHISPER", sender, "HI", ns.VERSION, api and api.version)
end)

Comm.On("HI", function(sender, fields)
    ns.roster[sender] = { version = Comm.Decode(fields[1]), flb = Comm.DecodeNumber(fields[2]) }
end)

Comm.On("LOOT", function(sender, fields)
    if sender == UnitName("player") or not ns.IsFromMasterLooter(sender) then return end
    local links = {}
    for i = 2, #fields do links[#links + 1] = fields[i] end
    ns.ScoreLoot(fields[1], links, sender)
end)

Comm.On("SCORE", function(sender, fields)
    local sid, itemID, data = Comm.DecodeScore(fields)
    local session = ns.sessions[sid]
    if session and session.ml == UnitName("player") then
        session:SetScore(itemID, sender, data)
    end
end)

Comm.On("CHOICE", function(sender, fields)
    local session = ns.sessions[fields[1]]
    if session and session.ml == UnitName("player") then
        session:SetChoice(Comm.DecodeNumber(fields[2]), sender, fields[3])
    end
end)

function ns.RunTest(link)
    if not link or not Session.ItemID(link) then
        ns.Print(L.TEST_USAGE)
        return
    end
    local me = UnitName("player")
    local session = Session.New(Session.NewId(time()), me)
    ns.sessions[session.id] = session
    local itemID = session:AddItem(link)
    Score.EvaluateWhenReady(link, function(result)
        if not result or (result.gainMain == nil and result.gainOff == nil) then
            ns.Print(L.NO_SCORE)
            return
        end
        session:SetScore(itemID, me, result)
        ns.Print(string.format(L.TEST_RESULT, link, ns.FormatGain(result.gainMain),
            ns.FormatGain(result.gainOff), ns.FormatPct(result.pctBis)))
        ns.Interest.Consider(session.id, itemID, link, result, nil)
    end)
end

SLASH_RAIDLOOT1 = "/raidloot"
SLASH_RAIDLOOT2 = "/rloot"
SlashCmdList.RAIDLOOT = function(input)
    local command, rest = (input or ""):match("^%s*(%S*)%s*(.-)%s*$")
    if command == "test" then
        ns.RunTest(rest)
    else
        ns.Print(L.HELP)
    end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("CHAT_MSG_ADDON")
frame:RegisterEvent("LOOT_OPENED")
frame:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" then
        if ... == ADDON then RaidLootDB = ns.Config.Init(RaidLootDB) end
    elseif event == "PLAYER_LOGIN" then
        C_ChatInfo.RegisterAddonMessagePrefix(ns.PREFIX)
        if Score.IsAvailable() then
            ForeverLevelingBiS_API.OnChanged(Score.Invalidate)
        else
            ns.Print(L.NO_FLB)
        end
    elseif event == "CHAT_MSG_ADDON" then
        local prefix, text, channel, sender = ...
        if prefix == ns.PREFIX then Comm.Dispatch(text, channel, ns.ShortName(sender)) end
    elseif event == "LOOT_OPENED" then
        ns.Loot.OnLootOpened()
    end
end)
