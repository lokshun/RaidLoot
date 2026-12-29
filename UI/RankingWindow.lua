local _, ns = ...

local L = ns.L

local Window = {}
ns.RankingWindow = Window

Window.WIDTH = 460
Window.HEIGHT = 380
Window.ROW_HEIGHT = 18
Window.MAX_TABS = 8
Window.COLUMNS = {
    { key = "player", width = 120 },
    { key = "spec", width = 80 },
    { key = "gain", width = 60 },
    { key = "choice", width = 80 },
    { key = "pctBis", width = 40 },
    { key = "received", width = 30 },
}
Window.AWARD_DIALOG = "RAIDLOOT_AWARD"

local frame, content
local tabs, rowFrames = {}, {}

local function grey(row)
    return row.noaddon or row.choice == "pass" or (row.scored and ns.Ranking.RelevantGain(row) == nil)
end

function Window.FormatRow(row)
    local choice
    if row.noaddon then
        choice = row.reason == "noflb" and L.STATUS_NO_FLB or L.STATUS_NO_ADDON
    elseif row.choice then
        choice = L["CHOICE_" .. row.choice:upper()]
    elseif row.waiting then
        choice = L.STATUS_WAITING
    else
        choice = L.STATUS_NO_ANSWER
    end
    return {
        player = row.player,
        spec = row.spec or "",
        gain = row.scored and ns.FormatGain(ns.Ranking.RelevantGain(row)) or "",
        choice = choice,
        pctBis = row.pctBis and ns.FormatPct(row.pctBis) or "",
        received = (row.received and row.received > 0) and tostring(row.received) or "",
    }
end

local function createTab(i)
    local tab = CreateFrame("Button", nil, frame)
    tab:SetSize(28, 28)
    tab:SetPoint("TOPLEFT", 12 + (i - 1) * 32, -32)
    tab.icon = tab:CreateTexture(nil, "ARTWORK")
    tab.icon:SetAllPoints()
    tab:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    tab:SetScript("OnClick", function(self) Window.SelectItem(self.itemID) end)
    tab:SetScript("OnEnter", function(self)
        local item = Window.session and Window.session.items[self.itemID]
        if item then ns.UI.ShowItemTooltip(self, item.itemString) end
    end)
    tab:SetScript("OnLeave", ns.UI.HideTooltip)
    return tab
end

local function createRow(i)
    local row = CreateFrame("Button", nil, content)
    row:SetSize(Window.WIDTH - 50, Window.ROW_HEIGHT)
    row:SetPoint("TOPLEFT", 0, -(i - 1) * Window.ROW_HEIGHT)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row:SetScript("OnClick", function(self) Window.ConfirmAward(self.player) end)
    row.cells = {}
    local x = 4
    for _, column in ipairs(Window.COLUMNS) do
        local cell = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        cell:SetPoint("LEFT", x, 0)
        cell:SetWidth(column.width)
        cell:SetJustifyH("LEFT")
        row.cells[column.key] = cell
        x = x + column.width
    end
    return row
end

local function create()
    frame = CreateFrame("Frame", "RaidLootRankingFrame", UIParent, ns.UI.BACKDROP_TEMPLATE)
    frame:SetSize(Window.WIDTH, Window.HEIGHT)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("HIGH")
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    ns.UI.ApplyBackdrop(frame)
    if UISpecialFrames then table.insert(UISpecialFrames, "RaidLootRankingFrame") end

    StaticPopupDialogs[Window.AWARD_DIALOG] = {
        text = L.AWARD_CONFIRM,
        button1 = ACCEPT,
        button2 = CANCEL,
        OnAccept = function(_, data) ns.Award.GiveAndReport(data.session, data.itemID, data.player) end,
        timeout = 0,
        whileDead = 1,
        hideOnEscape = 1,
    }

    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", 12, -12)
    title:SetText(L.WINDOW_TITLE)

    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)

    frame.itemName = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.itemName:SetPoint("TOPLEFT", 12, -66)

    local x = 16
    for _, column in ipairs(Window.COLUMNS) do
        local header = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        header:SetPoint("TOPLEFT", x, -88)
        header:SetText(L["COLUMN_" .. column.key:upper()])
        x = x + column.width
    end

    frame.announceButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    frame.announceButton:SetSize(100, 22)
    frame.announceButton:SetPoint("BOTTOMLEFT", 12, 10)
    frame.announceButton:SetText(L.BUTTON_ANNOUNCE)
    frame.announceButton:SetScript("OnClick", function() Window.Announce() end)

    local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 12, -104)
    scroll:SetPoint("BOTTOMRIGHT", -32, 40)
    content = CreateFrame("Frame", nil, scroll)
    content:SetSize(Window.WIDTH - 50, 1)
    scroll:SetScrollChild(content)
end

local function fillRow(rowFrame, row)
    rowFrame.player = row.player
    local texts = Window.FormatRow(row)
    for key, cell in pairs(rowFrame.cells) do
        cell:SetText(texts[key])
        if grey(row) then
            cell:SetTextColor(0.5, 0.5, 0.5)
        else
            cell:SetTextColor(1, 1, 1)
        end
    end
    local color = row.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[row.class]
    if color and not grey(row) then rowFrame.cells.player:SetTextColor(color.r, color.g, color.b) end
end

function Window.IsShown()
    return frame ~= nil and frame:IsShown()
end

function Window.Refresh()
    if not Window.IsShown() or not Window.session then return end
    local session = Window.session

    local shownTabs = 0
    for i, itemID in ipairs(session.order) do
        if i > Window.MAX_TABS then break end
        tabs[i] = tabs[i] or createTab(i)
        local tab = tabs[i]
        tab.itemID = itemID
        tab.icon:SetTexture(ns.UI.ItemIcon(itemID))
        if itemID == Window.itemID then tab:LockHighlight() else tab:UnlockHighlight() end
        tab:Show()
        shownTabs = i
    end
    for i = shownTabs + 1, #tabs do tabs[i]:Hide() end

    frame.itemName:SetText(Window.ItemTitle(session.items[Window.itemID]))

    Window.rows = ns.Ranking.BuildRows(session, Window.itemID, ns.GroupMembers(), ns.roster,
        ns.Config.Get("equityMalus"), ns.received)
    for i, row in ipairs(Window.rows) do
        rowFrames[i] = rowFrames[i] or createRow(i)
        fillRow(rowFrames[i], row)
        rowFrames[i]:Show()
    end
    for i = #Window.rows + 1, #rowFrames do rowFrames[i]:Hide() end
    content:SetHeight(math.max(1, #Window.rows * Window.ROW_HEIGHT))
end

function Window.ItemTitle(item)
    if not item then return "" end
    if item.awarded and #item.awarded > 0 then
        return string.format(L.AWARDED_TO, item.itemString, table.concat(item.awarded, ", "))
    end
    return item.itemString
end

function Window.ConfirmAward(player)
    local session, itemID = Window.session, Window.itemID
    local item = session and session.items[itemID]
    if not (item and player) then return end
    StaticPopup_Show(Window.AWARD_DIALOG, item.itemString, player,
        { session = session, itemID = itemID, player = player })
end

function Window.Announce()
    return ns.Announce.Item(Window.session, Window.itemID)
end

function Window.Button(name)
    return frame and frame[name .. "Button"]
end

function Window.SelectItem(itemID)
    Window.itemID = itemID
    Window.Refresh()
end

function Window.Show(session)
    if not frame then create() end
    if session ~= Window.session then
        Window.session = session
        Window.itemID = session.order[1]
    end
    frame:Show()
    Window.Refresh()
end

function Window.Hide()
    if frame then frame:Hide() end
end

function Window.Toggle(session)
    if Window.IsShown() then
        Window.Hide()
    elseif session then
        Window.Show(session)
    end
end
