local ADDON, ns = ...

local L = ns.L
local Comm, Score, Session = ns.Comm, ns.Score, ns.Session

function ns.AddonVersion()
    local read = C_AddOns and C_AddOns.GetAddOnMetadata
    local version = read and read(ADDON, "Version")
    if not version or version:find("^@") then return "dev" end
    return version
end

ns.VERSION = ns.AddonVersion()
ns.PREFIX = "RaidLoot"
ns.sessions = {}
ns.sessionOrder = {}
ns.roster = {}
ns.received = {}

function ns.Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff33ccffRaidLoot|r " .. msg)
end

function ns.ShortName(name)
    if not name then return nil end
    return (name:gsub("%-.*$", ""))
end

function ns.FormatGain(gain)
    if gain == nil then return L.NONE end
    return string.format("%+.1f%%", gain * 100)
end

function ns.FormatPct(pct)
    if pct == nil then return "?" end
    return string.format("%d%%", math.floor(pct * 100 + 0.5))
end

ns.LOOT_METHOD_MASTER = 2

function ns.IsSecret(value)
    if not issecretvalue then return false end
    local ok, secret = pcall(issecretvalue, value)
    return ok and secret == true
end

local function readLootMethod()
    local fn = (C_PartyInfo and C_PartyInfo.GetLootMethod) or GetLootMethod
    if not fn then return nil end
    local ok, method, partyID, raidID = pcall(fn)
    if not ok or ns.IsSecret(method) or ns.IsSecret(partyID) or ns.IsSecret(raidID) then return nil end
    return method, partyID, raidID
end

local function masterLooterUnit()
    local method, partyID, raidID = readLootMethod()
    if method ~= "master" and method ~= ns.LOOT_METHOD_MASTER then return nil end
    if partyID == 0 then return "player" end
    if raidID and IsInRaid() then return "raid" .. raidID end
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

function ns.GroupMembers()
    local members = {}
    local function addUnit(unit)
        local name = UnitName(unit)
        if name then
            local _, class = UnitClass(unit)
            members[#members + 1] = { name = name, class = class }
        end
    end
    if IsInRaid() then
        for i = 1, GetNumGroupMembers() do
            local name, _, _, _, _, class = GetRaidRosterInfo(i)
            if name then members[#members + 1] = { name = ns.ShortName(name), class = class } end
        end
    else
        addUnit("player")
        for i = 1, GetNumSubgroupMembers() do addUnit("party" .. i) end
    end
    return members
end

function ns.ClassOf(player)
    for _, member in ipairs(ns.GroupMembers()) do
        if member.name == player then return member.class end
    end
    return nil
end

function ns.SetCurrentSession(session)
    ns.AddSession(session)
    ns.LootTab.Show(session)
end

function ns.AddSession(session)
    ns.sessions[session.id] = session
    ns.sessionOrder[#ns.sessionOrder + 1] = session
    ns.currentSession = session
    session.started = session.started or GetTime()
end

function ns.Reply(sid, replyTo, text)
    local session = ns.sessions[sid]
    local channel = session and session.shared and ns.Loot.GroupChannel()
    if channel then
        Comm.SendRaw(channel, nil, text)
    elseif replyTo then
        Comm.SendRaw("WHISPER", replyTo, text)
    else
        return false
    end
    return true
end

Session.onChange = function()
    if ns.MainWindow.tab == "loot" then ns.MainWindow.Refresh() end
end

function ns.ScoreLoot(sid, links, replyTo)
    local me = UnitName("player")
    for _, link in ipairs(links) do
        local itemID = Session.ItemID(link)
        if itemID then
            Score.EvaluateWhenReady(link, function(result)
                local session = ns.sessions[sid]
                if session then session:SetScore(itemID, me, result or {}) end
                ns.Reply(sid, replyTo, Comm.EncodeScore(sid, itemID, result or {}))
                ns.Interest.Consider(sid, itemID, link, result, replyTo)
            end)
        end
    end
end

local function flbVersion()
    local api = ForeverLevelingBiS_API
    return api and api.version
end

Comm.On("HELLO", function(sender)
    if sender == UnitName("player") then return end
    Comm.Send("WHISPER", sender, "HI", ns.VERSION, flbVersion())
end)

Comm.On("HI", function(sender, fields)
    ns.roster[sender] = { version = Comm.Decode(fields[1]), flb = Comm.DecodeNumber(fields[2]) }
    ns.MainWindow.Refresh()
end)

Comm.On("SHARE", function(sender, fields)
    if sender == UnitName("player") or not ns.IsFromMasterLooter(sender) then return end
    if ns.sessions[fields[1]] then return end
    local session = Session.New(fields[1], sender)
    session.shared = true
    session.boss = Comm.Decode(fields[2])
    ns.AddSession(session)
    ns.LootTab.Track(session)
end)

Comm.On("LOOT", function(sender, fields)
    if sender == UnitName("player") or not ns.IsFromMasterLooter(sender) then return end
    local links = {}
    for i = 2, #fields do links[#links + 1] = fields[i] end
    local session = ns.sessions[fields[1]]
    if session and session.shared then
        for _, link in ipairs(links) do session:AddItem(link) end
        ns.MainWindow.Refresh()
    end
    ns.ScoreLoot(fields[1], links, sender)
end)

local function receives(session, sender)
    if not session or sender == UnitName("player") then return false end
    return session.ml == UnitName("player") or session.shared == true
end

Comm.On("SCORE", function(sender, fields)
    local sid, itemID, data = Comm.DecodeScore(fields)
    local session = ns.sessions[sid]
    if receives(session, sender) then session:SetScore(itemID, sender, data) end
end)

Comm.On("CHOICE", function(sender, fields)
    local session = ns.sessions[fields[1]]
    if receives(session, sender) then session:SetChoice(Comm.DecodeNumber(fields[2]), sender, fields[3]) end
end)

Comm.On("AWARD", function(sender, fields)
    local session = ns.sessions[fields[1]]
    if not (session and session.shared and session.ml == sender) or sender == UnitName("player") then return end
    ns.Award.Apply(session, Comm.DecodeNumber(fields[2]), Comm.Decode(fields[3]))
end)

function ns.RunTest(link)
    if not link or not Session.ItemID(link) then
        ns.Print(L.TEST_USAGE)
        return
    end
    local me = UnitName("player")
    local session = Session.New(Session.NewId(time()), me)
    local itemID = session:AddItem(link)
    ns.SetCurrentSession(session)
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

BINDING_HEADER_RAIDLOOT = L.WINDOW_TITLE
BINDING_NAME_RAIDLOOT_TOGGLE = L.BINDING_TOGGLE

function RaidLoot_OnAddonCompartmentClick(_, input)
    ns.MinimapButton.OnClick(type(input) == "table" and input.buttonName or input)
end

SLASH_RAIDLOOT1 = "/raidloot"
SLASH_RAIDLOOT2 = "/rloot"
SlashCmdList.RAIDLOOT = function(input)
    local command, rest = (input or ""):match("^%s*(%S*)%s*(.-)%s*$")
    if command == "test" then
        ns.RunTest(rest)
    elseif command == "announce" then
        if not (ns.LootTab.session and ns.LootTab.Announce()) then ns.Print(L.NO_SESSION) end
    elseif command == "report" then
        if not ns.History.Announce(ns.History.NightKey(time())) then ns.Print(L.REPORT_EMPTY) end
    elseif command == "check" then
        ns.Check.Run()
    elseif command == "diag" then
        ns.Diag.Run()
    elseif command == "options" then
        ns.MainWindow.Toggle("options")
    elseif command == "history" then
        ns.MainWindow.Toggle("history")
    elseif command == "show" or command == "" then
        ns.MainWindow.Toggle("loot")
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
        if ... == ADDON then
            RaidLootDB = ns.Config.Init(RaidLootDB)
            ns.received = ns.History.ReceivedTonight(time())
        end
    elseif event == "PLAYER_LOGIN" then
        C_ChatInfo.RegisterAddonMessagePrefix(ns.PREFIX)
        ns.roster[UnitName("player")] = { version = ns.VERSION, flb = flbVersion() }
        ns.Tooltip.Install()
        ns.OptionsPanel.Register()
        ns.MinimapButton.Update()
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
