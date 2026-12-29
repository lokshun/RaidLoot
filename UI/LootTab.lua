local _, ns = ...

local L = ns.L
local UI = ns.UI
local Present = ns.Present

local Tab = {}
ns.LootTab = Tab

Tab.LIST_WIDTH = 210
Tab.ROW_HEIGHT = 26
Tab.ITEM_HEIGHT = 40
Tab.HEADER_HEIGHT = 22
Tab.GAIN_TEXT = 48
Tab.COLUMNS = {
    { key = "rank", width = 22 },
    { key = "player", width = 96 },
    { key = "spec", width = 76 },
    { key = "gain", width = 140 },
    { key = "choice", width = 74 },
    { key = "pctBis", width = 38, right = true },
    { key = "received", width = 34, right = true },
}
Tab.VIEWER_ROSTER = setmetatable({}, { __index = function() return { flb = 0 } end })
Tab.COUNTS = { "need", "off", "pass", "waiting" }
Tab.COUNT_LABELS = { need = "CHOICE_NEED", off = "CHOICE_OFF", pass = "CHOICE_PASS", waiting = "STATUS_WAITING" }

local page, left, right, divider, listContent, rankContent
local listHeaders, listItems, rankRows, columnHeaders = {}, {}, {}, {}

local function malus()
    return ns.Config.Get("equityMalus")
end

function Tab.IsOwner(session)
    session = session or Tab.session
    return session ~= nil and session.ml == UnitName("player")
end

local function buildRows(session, itemID)
    local roster = Tab.IsOwner(session) and ns.roster or Tab.VIEWER_ROSTER
    return ns.Ranking.BuildRows(session, itemID, ns.GroupMembers(), roster, malus(), ns.received)
end

local function columns()
    return Tab.columns or ns.Present.Columns(Tab.COLUMNS, 0, "gain")
end

local function applyColumns(row)
    for _, column in ipairs(columns()) do
        if column.key == "gain" then
            row.bar:ClearAllPoints()
            row.bar:SetPoint("LEFT", column.x, 0)
            row.bar.width = column.width - Tab.GAIN_TEXT - 8
            row.bar:SetWidth(row.bar.width)
            row.cells.gain:ClearAllPoints()
            row.cells.gain:SetPoint("LEFT", column.x + column.width - Tab.GAIN_TEXT - 4, 0)
        elseif column.key == "choice" then
            row.pill:ClearAllPoints()
            row.pill:SetPoint("LEFT", column.x, 0)
        else
            row.cells[column.key]:ClearAllPoints()
            row.cells[column.key]:SetPoint("LEFT", column.x, 0)
            row.cells[column.key]:SetWidth(column.width)
        end
    end
    if row.bar.fraction then UI.SetBar(row.bar, row.bar.fraction, row.bar.color) end
end

local function createHeader(parent)
    return UI.Text(parent, "GameFontHighlightSmall", UI.COLORS.muted)
end

local function createListItem()
    local b = CreateFrame("Button", nil, listContent)
    b:SetSize(Tab.LIST_WIDTH, Tab.ITEM_HEIGHT)
    UI.Fill(b, { 0, 0, 0, 0 })
    local hover = b:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints()
    hover:SetColorTexture(1, 1, 1, 0.05)
    b.accent = UI.Tex(b, "ARTWORK", UI.COLORS.accent)
    b.accent:SetPoint("TOPLEFT")
    b.accent:SetPoint("BOTTOMLEFT")
    b.accent:SetWidth(2)
    b.border = UI.Tex(b, "BORDER", UI.COLORS.border)
    b.border:SetSize(28, 28)
    b.border:SetPoint("LEFT", 12, 0)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetPoint("TOPLEFT", b.border, "TOPLEFT", 2, -2)
    b.icon:SetPoint("BOTTOMRIGHT", b.border, "BOTTOMRIGHT", -2, 2)
    b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.name = UI.Text(b, "GameFontHighlight")
    b.name:SetPoint("TOPLEFT", b.border, "TOPRIGHT", 8, 0)
    b.name:SetWidth(Tab.LIST_WIDTH - 60)
    b.status = UI.Text(b, "GameFontHighlightSmall", UI.COLORS.muted)
    b.status:SetPoint("BOTTOMLEFT", b.border, "BOTTOMRIGHT", 8, 0)
    b.status:SetWidth(Tab.LIST_WIDTH - 60)
    b:SetScript("OnClick", function(self) Tab.SelectItem(self.itemID, self.session) end)
    b:SetScript("OnEnter", function(self) UI.ShowItemTooltip(self, self.link) end)
    b:SetScript("OnLeave", UI.HideTooltip)
    return b
end

local function createRankRow(i)
    local row = CreateFrame("Button", nil, rankContent)
    row:SetHeight(Tab.ROW_HEIGHT)
    row:SetPoint("TOPLEFT", 0, -(i - 1) * (Tab.ROW_HEIGHT + 2))
    row:SetPoint("RIGHT", rankContent, "RIGHT")
    UI.Fill(row, { 0, 0, 0, 0 })
    UI.Border(row, { 0, 0, 0, 0 })
    local hover = row:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints()
    hover:SetColorTexture(1, 1, 1, 0.05)
    row.cells = {}
    for _, column in ipairs(Tab.COLUMNS) do
        if column.key == "gain" then
            row.bar = UI.Bar(row, 84, 6)
            row.cells.gain = UI.Text(row, "GameFontHighlight")
            row.cells.gain:SetWidth(Tab.GAIN_TEXT)
            row.cells.gain:SetJustifyH("RIGHT")
        elseif column.key == "choice" then
            row.pill = UI.Pill(row)
        else
            local cell = UI.Text(row, "GameFontHighlight")
            if column.right then cell:SetJustifyH("RIGHT") end
            row.cells[column.key] = cell
        end
    end
    applyColumns(row)
    row:SetScript("OnClick", function(self) Tab.SelectPlayer(self.player) end)
    return row
end

local function createHeaderArea()
    right.item = UI.ItemButton(right, 44)
    right.item:SetPoint("TOPLEFT", 16, -14)
    right.name = UI.Text(right, "GameFontHighlightLarge")
    right.name:SetPoint("TOPLEFT", right.item, "TOPRIGHT", 12, -2)
    right.sub = UI.Text(right, "GameFontHighlightSmall", UI.COLORS.muted)
    right.sub:SetPoint("BOTTOMLEFT", right.name, "BOTTOMRIGHT", 8, 1)
    right.pills = {}
    local previous
    for _, kind in ipairs(Tab.COUNTS) do
        local pill = UI.Pill(right)
        if previous then
            pill:SetPoint("LEFT", previous, "RIGHT", 6, 0)
        else
            pill:SetPoint("BOTTOMLEFT", right.item, "BOTTOMRIGHT", 12, 0)
        end
        right.pills[kind] = pill
        previous = pill
    end
    right.timer = UI.Text(right, "GameFontHighlightSmall", UI.COLORS.muted)
    right.timer:SetPoint("TOPRIGHT", right, "TOPRIGHT", -16, -44)
    right.timerBar = UI.Bar(right, 70, 4)
    right.timerBar:SetPoint("RIGHT", right.timer, "LEFT", -6, 0)
end

local function createColumns()
    for i, column in ipairs(Tab.COLUMNS) do
        local fs = UI.Text(right, "GameFontHighlightSmall", UI.COLORS.muted)
        if column.right then fs:SetJustifyH("RIGHT") end
        fs:SetText(column.key == "rank" and "#" or L["COLUMN_" .. column.key:upper()])
        columnHeaders[i] = fs
    end
end

local function createActions()
    local line = UI.Tex(right, "BORDER", UI.COLORS.line)
    line:SetPoint("BOTTOMLEFT", 16, 46)
    line:SetPoint("BOTTOMRIGHT", -16, 46)
    line:SetHeight(1)
    right.missing = UI.Text(right, "GameFontHighlightSmall", UI.COLORS.muted)
    right.missing:SetPoint("BOTTOMLEFT", 24, 54)
    right.missing:SetPoint("RIGHT", right, "RIGHT", -16, 0)
    right.listButton = UI.Button(right, "<", "secondary", 28, 28)
    right.listButton:SetPoint("BOTTOMLEFT", 16, 10)
    right.listButton:SetScript("OnClick", function() Tab.SetCompact(not Tab.compact) end)
    right.listButton:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(Tab.compact and L.LIST_SHOW or L.LIST_HIDE)
        GameTooltip:Show()
    end)
    right.listButton:SetScript("OnLeave", UI.HideTooltip)
    right.hint = UI.Text(right, "GameFontHighlightSmall", UI.COLORS.muted)
    right.hint:SetPoint("LEFT", right.listButton, "RIGHT", 10, 0)
    right.giveButton = UI.Button(right, "", "primary", 160, 28)
    right.giveButton:SetPoint("BOTTOMRIGHT", -16, 10)
    right.giveButton:SetScript("OnClick", function() Tab.Give() end)
    right.announceButton = UI.Button(right, L.BUTTON_ANNOUNCE, "secondary", 130, 28)
    right.announceButton:SetPoint("RIGHT", right.giveButton, "LEFT", -8, 0)
    right.announceButton:SetScript("OnClick", function() Tab.Announce() end)
end

function Tab.Create(parent, width, height)
    page = parent
    left = CreateFrame("Frame", nil, page)
    left:SetPoint("TOPLEFT")
    left:SetPoint("BOTTOMLEFT")
    left:SetWidth(Tab.LIST_WIDTH)
    UI.Fill(left, UI.COLORS.side)
    divider = UI.Tex(page, "BORDER", UI.COLORS.line)
    divider:SetWidth(1)

    local listScroll
    listScroll, listContent = UI.Scroll(left)
    listScroll:SetPoint("TOPLEFT", 0, -8)
    listScroll:SetPoint("BOTTOMRIGHT", 0, 8)
    listContent:SetWidth(Tab.LIST_WIDTH)

    right = CreateFrame("Frame", nil, page)
    createHeaderArea()
    createColumns()
    local rankScroll
    rankScroll, rankContent = UI.Scroll(right)
    rankScroll:SetPoint("TOPLEFT", 16, -88)
    rankScroll:SetPoint("BOTTOMRIGHT", -16, 72)
    createActions()

    page.empty = UI.Text(page, "GameFontHighlight", UI.COLORS.muted)
    page.empty:SetPoint("CENTER")
    page.empty:SetWordWrap(true)
    page.empty:SetWidth(420)
    page.empty:SetJustifyH("CENTER")
    page.empty:SetText(L.LOOT_EMPTY)

    local elapsed = 0
    page:SetScript("OnUpdate", function(_, dt)
        elapsed = elapsed + (dt or 0)
        if elapsed < 0.5 then return end
        elapsed = 0
        Tab.RefreshTimer()
    end)
    Tab.compact = ns.Config.db and ns.Config.db.window and ns.Config.db.window.compact or false
    Tab.Layout(width, height)
end

function Tab.ListWidth()
    return Tab.compact and 0 or Tab.LIST_WIDTH + 1
end

function Tab.Layout(width)
    if not page then return end
    Tab.width = width
    local listWidth = Tab.ListWidth()
    if Tab.compact then
        left:Hide()
        divider:Hide()
    else
        left:Show()
        divider:Show()
        divider:ClearAllPoints()
        divider:SetPoint("TOPLEFT", Tab.LIST_WIDTH, 0)
        divider:SetPoint("BOTTOMLEFT", Tab.LIST_WIDTH, 0)
    end
    right:ClearAllPoints()
    right:SetPoint("TOPLEFT", listWidth, 0)
    right:SetPoint("BOTTOMRIGHT")
    local contentWidth = width - listWidth - 32
    rankContent:SetWidth(contentWidth)
    Tab.columns = ns.Present.Columns(Tab.COLUMNS, contentWidth, "gain")
    for i, column in ipairs(Tab.columns) do
        local fs = columnHeaders[i]
        fs:ClearAllPoints()
        fs:SetPoint("TOPLEFT", 16 + column.x, -72)
        fs:SetWidth(column.width)
    end
    for _, row in ipairs(rankRows) do applyColumns(row) end
    right.listButton.label:SetText(Tab.compact and ">" or "<")
end

function Tab.SetCompact(on)
    Tab.compact = on and true or false
    if ns.Config.db then
        ns.Config.db.window = ns.Config.db.window or {}
        ns.Config.db.window.compact = Tab.compact
    end
    ns.MainWindow.UpdateBounds()
    Tab.Layout(Tab.width)
    Tab.Refresh()
end

local function fillList()
    local y, h, n = 0, 0, 0
    for _, session in ipairs(ns.sessionOrder) do
        h = h + 1
        local header = listHeaders[h] or createHeader(listContent)
        listHeaders[h] = header
        header:ClearAllPoints()
        header:SetPoint("TOPLEFT", 12, -(y + 8))
        header:SetText(session.boss or L.LOOT_UNKNOWN_BOSS)
        header:Show()
        y = y + Tab.HEADER_HEIGHT
        for _, itemID in ipairs(session.order) do
            n = n + 1
            local b = listItems[n] or createListItem()
            listItems[n] = b
            local item = session.items[itemID]
            b.itemID, b.session, b.link = itemID, session, item.itemString
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", 0, -y)
            b.icon:SetTexture(UI.ItemIcon(itemID))
            b.border:SetColorTexture(unpack(UI.LinkColor(item.itemString)))
            local name = ns.History.ItemName(item.itemString)
            if item.count > 1 then name = name .. " x" .. item.count end
            b.name:SetText(name)
            b.name:SetTextColor(unpack(UI.LinkColor(item.itemString)))
            local status, kind = Present.ItemStatus(item, buildRows(session, itemID))
            b.status:SetText(status)
            b.status:SetTextColor(unpack(kind == "done" and UI.COLORS.need
                or kind == "waiting" and UI.COLORS.waiting or UI.COLORS.muted))
            local selected = session == Tab.session and itemID == Tab.itemID
            b.bg:SetColorTexture(unpack(selected and UI.COLORS.raised or { 0, 0, 0, 0 }))
            if selected then b.accent:Show() else b.accent:Hide() end
            b:Show()
            y = y + Tab.ITEM_HEIGHT
        end
    end
    for i = h + 1, #listHeaders do listHeaders[i]:Hide() end
    for i = n + 1, #listItems do listItems[i]:Hide() end
    listContent:SetHeight(math.max(1, y + 8))
end

local function fillHeader(item, rows)
    UI.SetItem(right.item, item.itemID, item.itemString)
    right.name:SetText(ns.History.ItemName(item.itemString))
    right.name:SetTextColor(unpack(UI.LinkColor(item.itemString)))
    local sub = Tab.session.boss or ""
    if item.count > 1 then sub = string.format(L.LOOT_COPIES, item.count, ns.Award.Remaining(item)) end
    right.sub:SetText(sub)
    local counts = Present.Counts(rows)
    for kind, pill in pairs(right.pills) do
        UI.SetPill(pill, L[Tab.COUNT_LABELS[kind]] .. " " .. counts[kind], kind)
    end
end

local function fillRankRow(rowFrame, row, rank, maxGain)
    rowFrame.player = row.player
    local texts = Present.FormatRow(row)
    local kind = Present.Kind(row)
    local faded = kind == "pass"
    rowFrame.cells.rank:SetText(rank)
    rowFrame.cells.rank:SetTextColor(unpack(UI.COLORS.muted))
    rowFrame.cells.player:SetText(texts.player)
    rowFrame.cells.player:SetTextColor(unpack(faded and UI.COLORS.muted or UI.ClassColor(row.class)))
    rowFrame.cells.spec:SetText(texts.spec)
    rowFrame.cells.spec:SetTextColor(unpack(UI.COLORS.muted))
    local gain = ns.Ranking.EffectiveGain(row, malus())
    rowFrame.cells.gain:SetText(texts.gain)
    rowFrame.cells.gain:SetTextColor(unpack((gain and gain < 0) and UI.COLORS.loss
        or faded and UI.COLORS.muted or UI.COLORS.text))
    UI.SetBar(rowFrame.bar, Present.GainBar(gain, maxGain), faded and UI.COLORS.noaddon or UI.COLORS.need)
    UI.SetPill(rowFrame.pill, texts.choice, kind)
    rowFrame.cells.pctBis:SetText(texts.pctBis)
    rowFrame.cells.pctBis:SetTextColor(unpack(UI.COLORS.muted))
    rowFrame.cells.received:SetText(texts.received)
    rowFrame.cells.received:SetTextColor(unpack(UI.COLORS.muted))
    local selected = row.player == Tab.selected
    rowFrame.bg:SetColorTexture(unpack(selected and UI.COLORS.selected or { 0, 0, 0, 0 }))
    UI.SetBorderColor(rowFrame, selected and UI.COLORS.accent or { 0, 0, 0, 0 })
end

local function fillActions(item)
    local b = right.giveButton
    if not Tab.IsOwner() then
        b:Hide()
        right.announceButton:Hide()
        right.hint:SetText(string.format(L.SHARED_BY, Tab.session.ml))
        return
    end
    b:Show()
    right.announceButton:Show()
    if ns.Award.Remaining(item) <= 0 then
        b.label:SetText(L.GIVE_DONE)
        UI.SetStyle(b, "done")
        UI.SetEnabled(b, false)
        right.hint:SetText(string.format(L.STATUS_GIVEN, table.concat(item.awarded, ", ")))
    elseif not Tab.selected then
        b.label:SetText(L.GIVE)
        UI.SetStyle(b, "primary")
        UI.SetEnabled(b, false)
        right.hint:SetText(L.HINT_PICK)
    elseif Tab.confirming then
        b.label:SetText(L.GIVE_CONFIRM)
        UI.SetStyle(b, "warn")
        UI.SetEnabled(b, true)
        right.hint:SetText(string.format(L.HINT_CONFIRM, Tab.selected))
    else
        b.label:SetText(string.format(L.GIVE_TO, Tab.selected))
        UI.SetStyle(b, "primary")
        UI.SetEnabled(b, true)
        right.hint:SetText(L.HINT_GIVE)
    end
end

function Tab.RefreshTimer()
    if not (right and Tab.session) then return end
    local timeout = ns.Config.Get("popupTimeout")
    local remaining = Present.TimeLeft(Tab.session.started, timeout, GetTime())
    if remaining > 0 then
        right.timer:SetText(string.format(L.SECONDS, remaining))
        UI.SetBar(right.timerBar, remaining / timeout, UI.COLORS.waiting)
        right.timerBar:Show()
    else
        right.timer:SetText("")
        right.timerBar:Hide()
    end
end

function Tab.Refresh()
    if not page then return end
    if not Tab.session and #ns.sessionOrder > 0 then
        Tab.session = ns.sessionOrder[#ns.sessionOrder]
        Tab.itemID = Tab.session.order[1]
    end
    local session = Tab.session
    if session and not Tab.itemID then Tab.itemID = session.order[1] end
    local item = session and session.items[Tab.itemID]
    if not item then
        left:Hide()
        right:Hide()
        page.empty:Show()
        Tab.rows = {}
        return
    end
    page.empty:Hide()
    left:Show()
    right:Show()

    Tab.rows = buildRows(session, Tab.itemID)
    local ranked, noaddon, noflb = Present.Split(Tab.rows)
    Tab.ranked = ranked
    fillList()
    fillHeader(item, Tab.rows)
    local maxGain = Present.MaxGain(ranked, malus())
    for i, row in ipairs(ranked) do
        rankRows[i] = rankRows[i] or createRankRow(i)
        fillRankRow(rankRows[i], row, i, maxGain)
        rankRows[i]:Show()
    end
    for i = #ranked + 1, #rankRows do rankRows[i]:Hide() end
    rankContent:SetHeight(math.max(1, #ranked * (Tab.ROW_HEIGHT + 2)))
    right.missing:SetText(Present.MissingLine(noaddon, noflb))
    fillActions(item)
    Tab.RefreshTimer()
end

function Tab.SelectItem(itemID, session)
    if session then Tab.session = session end
    if itemID ~= Tab.itemID then Tab.selected = nil end
    Tab.itemID = itemID
    Tab.confirming = false
    Tab.Refresh()
end

function Tab.SelectPlayer(player)
    if not Tab.IsOwner() then return end
    Tab.selected = player
    Tab.confirming = false
    Tab.Refresh()
end

function Tab.Give()
    local session, itemID, player = Tab.session, Tab.itemID, Tab.selected
    if not (session and player) then return false end
    if not Tab.confirming then
        Tab.confirming = true
        Tab.Refresh()
        return false
    end
    Tab.confirming = false
    Tab.selected = nil
    local ok = ns.Award.GiveAndReport(session, itemID, player)
    Tab.Refresh()
    return ok
end

function Tab.Announce()
    return ns.Announce.Item(Tab.session, Tab.itemID)
end

function Tab.Button(name)
    return right and right[name .. "Button"]
end

function Tab.Track(session)
    if not Tab.session or not Tab.IsOwner(Tab.session) then
        Tab.session = session
        Tab.itemID = nil
        Tab.selected = nil
    end
    ns.MainWindow.Refresh()
end

function Tab.Show(session)
    if session and session ~= Tab.session then
        Tab.session = session
        Tab.itemID = session.order[1]
        Tab.selected = nil
        Tab.confirming = false
    end
    ns.MainWindow.ShowTab("loot")
end
