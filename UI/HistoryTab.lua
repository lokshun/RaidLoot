local _, ns = ...

local L = ns.L
local UI = ns.UI

local Tab = {}
ns.HistoryTab = Tab

Tab.LIST_WIDTH = 210
Tab.ROW_HEIGHT = 30
Tab.NIGHT_HEIGHT = 34
Tab.COLUMNS = {
    { key = "time", width = 40 },
    { key = "item", width = 152 },
    { key = "player", width = 76 },
    { key = "gain", width = 48, right = true },
    { key = "choice", width = 76 },
    { key = "boss", width = 70 },
    { key = "delete", width = 22 },
}

local page, left, right, nightContent, tableContent, exportScroll
local nightButtons, rowFrames, columnHeaders = {}, {}, {}

local function columns()
    return Tab.columns or ns.Present.Columns(Tab.COLUMNS, 0, "item")
end

local function applyColumns(row)
    for _, column in ipairs(columns()) do
        if column.key == "item" then
            row.item:ClearAllPoints()
            row.item:SetPoint("LEFT", column.x, 0)
            row.cells.item:ClearAllPoints()
            row.cells.item:SetPoint("LEFT", column.x + 26, 0)
            row.cells.item:SetWidth(column.width - 30)
        elseif column.key == "choice" then
            row.pill:ClearAllPoints()
            row.pill:SetPoint("LEFT", column.x + 10, 0)
        elseif column.key == "delete" then
            row.delete:ClearAllPoints()
            row.delete:SetPoint("LEFT", column.x, 0)
        else
            row.cells[column.key]:ClearAllPoints()
            row.cells[column.key]:SetPoint("LEFT", column.x, 0)
            row.cells[column.key]:SetWidth(column.width)
        end
    end
end

local function createNightButton()
    local b = CreateFrame("Button", nil, nightContent)
    b:SetSize(Tab.LIST_WIDTH, Tab.NIGHT_HEIGHT)
    UI.Fill(b, { 0, 0, 0, 0 })
    local hover = b:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints()
    hover:SetColorTexture(1, 1, 1, 0.05)
    b.accent = UI.Tex(b, "ARTWORK", UI.COLORS.accent)
    b.accent:SetPoint("TOPLEFT")
    b.accent:SetPoint("BOTTOMLEFT")
    b.accent:SetWidth(2)
    b.label = UI.Text(b, "GameFontHighlight")
    b.label:SetPoint("LEFT", 12, 0)
    b.count = UI.Text(b, "GameFontHighlightSmall", UI.COLORS.muted)
    b.count:SetPoint("RIGHT", -12, 0)
    b:SetScript("OnClick", function(self) Tab.SelectNight(self.key) end)
    return b
end

local function createRow(i)
    local row = CreateFrame("Frame", nil, tableContent)
    row:SetHeight(Tab.ROW_HEIGHT)
    row:SetPoint("TOPLEFT", 0, -(i - 1) * (Tab.ROW_HEIGHT + 2))
    row:SetPoint("RIGHT", tableContent, "RIGHT")
    row.cells = {}
    for _, column in ipairs(Tab.COLUMNS) do
        if column.key == "item" then
            row.item = UI.ItemButton(row, 20)
            row.cells.item = UI.Text(row, "GameFontHighlight")
        elseif column.key == "choice" then
            row.pill = UI.Pill(row)
        elseif column.key == "delete" then
            row.delete = UI.Button(row, "x", "ghost", 20, 20)
            row.delete:SetScript("OnClick", function() Tab.Delete(i) end)
        else
            local cell = UI.Text(row, "GameFontHighlight")
            if column.right then cell:SetJustifyH("RIGHT") end
            row.cells[column.key] = cell
        end
    end
    applyColumns(row)
    return row
end

local function createExport()
    local box = CreateFrame("Frame", nil, right)
    box:SetPoint("TOPLEFT", 16, -74)
    box:SetPoint("BOTTOMRIGHT", -16, 56)
    UI.Fill(box, UI.COLORS.dark)
    UI.Border(box, UI.COLORS.accent)
    local content
    exportScroll, content = UI.Scroll(box)
    exportScroll:SetPoint("TOPLEFT", 8, -8)
    exportScroll:SetPoint("BOTTOMRIGHT", -8, 8)
    local editBox = CreateFrame("EditBox", nil, exportScroll)
    editBox:SetMultiLine(true)
    editBox:SetMaxLetters(0)
    editBox:SetFontObject(ChatFontNormal)
    editBox:SetAutoFocus(false)
    editBox:EnableMouse(true)
    editBox:SetScript("OnEscapePressed", function() Tab.SetExporting(false) end)
    exportScroll:SetScrollChild(editBox)
    box.editBox = editBox
    box:SetScript("OnHide", function() editBox:ClearFocus() end)
    box:Hide()
    right.export = box
end

function Tab.Create(parent, width, height)
    page = parent
    left = CreateFrame("Frame", nil, page)
    left:SetPoint("TOPLEFT")
    left:SetPoint("BOTTOMLEFT")
    left:SetWidth(Tab.LIST_WIDTH)
    UI.Fill(left, UI.COLORS.side)
    local divider = UI.Tex(page, "BORDER", UI.COLORS.line)
    divider:SetPoint("TOPLEFT", Tab.LIST_WIDTH, 0)
    divider:SetPoint("BOTTOMLEFT", Tab.LIST_WIDTH, 0)
    divider:SetWidth(1)

    local heading = UI.Text(left, "GameFontHighlightSmall", UI.COLORS.muted)
    heading:SetPoint("TOPLEFT", 12, -14)
    heading:SetText(L.HISTORY_NIGHTS)
    local nightScroll
    nightScroll, nightContent = UI.Scroll(left)
    nightScroll:SetPoint("TOPLEFT", 0, -32)
    nightScroll:SetPoint("BOTTOMRIGHT", 0, 8)
    nightContent:SetWidth(Tab.LIST_WIDTH)

    right = CreateFrame("Frame", nil, page)
    right:SetPoint("TOPLEFT", Tab.LIST_WIDTH + 1, 0)
    right:SetPoint("BOTTOMRIGHT")
    right.title = UI.Text(right, "GameFontHighlightLarge")
    right.title:SetPoint("TOPLEFT", 16, -16)
    right.sub = UI.Text(right, "GameFontHighlightSmall", UI.COLORS.muted)
    right.sub:SetPoint("BOTTOMLEFT", right.title, "BOTTOMRIGHT", 10, 1)
    right.deleteNightButton = UI.Button(right, L.HISTORY_DELETE_NIGHT, "ghost", 150, 24)
    right.deleteNightButton:SetPoint("TOPRIGHT", -16, -12)
    right.deleteNightButton:SetScript("OnClick", function() Tab.DeleteNight() end)

    right.columns = CreateFrame("Frame", nil, right)
    right.columns:SetPoint("TOPLEFT", 16, -52)
    right.columns:SetPoint("TOPRIGHT", -16, -52)
    right.columns:SetHeight(14)
    for i, column in ipairs(Tab.COLUMNS) do
        local fs = UI.Text(right.columns, "GameFontHighlightSmall", UI.COLORS.muted)
        if column.right then fs:SetJustifyH("RIGHT") end
        fs:SetText(L["HISTORY_COLUMN_" .. column.key:upper()])
        columnHeaders[i] = fs
    end
    local tableScroll
    tableScroll, tableContent = UI.Scroll(right)
    tableScroll:SetPoint("TOPLEFT", 16, -70)
    tableScroll:SetPoint("BOTTOMRIGHT", -16, 56)
    right.table = tableScroll
    createExport()

    local line = UI.Tex(right, "BORDER", UI.COLORS.line)
    line:SetPoint("BOTTOMLEFT", 16, 46)
    line:SetPoint("BOTTOMRIGHT", -16, 46)
    line:SetHeight(1)
    right.exportButton = UI.Button(right, L.BUTTON_EXPORT, "secondary", 150, 28)
    right.exportButton:SetPoint("BOTTOMRIGHT", -16, 10)
    right.exportButton:SetScript("OnClick", function() Tab.SetExporting(not Tab.exporting) end)
    right.announceButton = UI.Button(right, L.BUTTON_ANNOUNCE, "secondary", 110, 28)
    right.announceButton:SetPoint("RIGHT", right.exportButton, "LEFT", -8, 0)
    right.announceButton:SetScript("OnClick", function() ns.History.Announce(Tab.night) end)
    right.hint = UI.Text(right, "GameFontHighlightSmall", UI.COLORS.muted)
    right.hint:SetPoint("LEFT", right, "BOTTOMLEFT", 16, 24)
    right.hint:SetPoint("RIGHT", right.announceButton, "LEFT", -12, 0)
    right.hint:SetJustifyH("LEFT")
    right.hint:SetWordWrap(true)

    page.empty = UI.Text(page, "GameFontHighlight", UI.COLORS.muted)
    page.empty:SetPoint("CENTER")
    page.empty:SetText(L.HISTORY_EMPTY)
    Tab.Layout(width, height)
end

function Tab.Layout(width)
    if not page then return end
    local contentWidth = width - Tab.LIST_WIDTH - 33
    tableContent:SetWidth(contentWidth)
    right.export.editBox:SetWidth(contentWidth - 16)
    Tab.columns = ns.Present.Columns(Tab.COLUMNS, contentWidth, "item")
    for i, column in ipairs(Tab.columns) do
        local fs = columnHeaders[i]
        fs:ClearAllPoints()
        fs:SetPoint("LEFT", column.key == "choice" and column.x + 10 or column.x, 0)
        fs:SetWidth(column.width)
    end
    for _, row in ipairs(rowFrames) do applyColumns(row) end
end

local function fillNights(nights)
    for i, key in ipairs(nights) do
        local b = nightButtons[i] or createNightButton()
        nightButtons[i] = b
        b.key = key
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", 0, -(i - 1) * Tab.NIGHT_HEIGHT)
        b.label:SetText(ns.History.NightLabel(key))
        b.count:SetText(string.format(L.HISTORY_COUNT, #ns.History.Night(key)))
        local selected = key == Tab.night
        b.bg:SetColorTexture(unpack(selected and UI.COLORS.raised or { 0, 0, 0, 0 }))
        if selected then b.accent:Show() else b.accent:Hide() end
        b:Show()
    end
    for i = #nights + 1, #nightButtons do nightButtons[i]:Hide() end
    nightContent:SetHeight(math.max(1, #nights * Tab.NIGHT_HEIGHT))
end

local function fillRow(row, entry)
    local choice = entry.choice or "noanswer"
    row.cells.time:SetText(date("%H:%M", entry.time))
    row.cells.time:SetTextColor(unpack(UI.COLORS.muted))
    UI.SetItem(row.item, entry.itemID, entry.link)
    row.cells.item:SetText(ns.History.ItemName(entry.link))
    row.cells.item:SetTextColor(unpack(UI.LinkColor(entry.link)))
    row.cells.player:SetText(entry.player)
    row.cells.player:SetTextColor(unpack(UI.ClassColor(entry.class)))
    row.cells.gain:SetText(ns.FormatGain(entry.gain))
    UI.SetPill(row.pill, entry.choice and L["CHOICE_" .. choice:upper()] or L.STATUS_NO_ANSWER, choice)
    row.cells.boss:SetText(entry.boss or "")
    row.cells.boss:SetTextColor(unpack(UI.COLORS.muted))
    local confirming = Tab.confirm == row.index
    UI.SetStyle(row.delete, confirming and "warn" or "ghost")
    row.delete.label:SetText(confirming and "?" or "x")
end

function Tab.Refresh()
    if not page then return end
    local nights = ns.History.Nights()
    if #nights == 0 then
        left:Hide()
        right:Hide()
        page.empty:Show()
        Tab.lines = {}
        return
    end
    page.empty:Hide()
    left:Show()
    right:Show()
    if not Tab.night or #ns.History.Night(Tab.night) == 0 then Tab.night = nights[1] end
    fillNights(nights)

    local entries = ns.History.Night(Tab.night)
    right.title:SetText(ns.History.NightLabel(Tab.night))
    right.sub:SetText(string.format(L.HISTORY_COUNT, #entries))
    Tab.lines = {}
    for i, entry in ipairs(entries) do
        Tab.lines[i] = ns.History.FormatEntry(entry)
        rowFrames[i] = rowFrames[i] or createRow(i)
        rowFrames[i].index = i
        fillRow(rowFrames[i], entry)
        rowFrames[i]:Show()
    end
    for i = #entries + 1, #rowFrames do rowFrames[i]:Hide() end
    tableContent:SetHeight(math.max(1, #entries * (Tab.ROW_HEIGHT + 2)))
    local confirmNight = Tab.confirm == "night"
    UI.SetStyle(right.deleteNightButton, confirmNight and "warn" or "ghost")
    right.deleteNightButton.label:SetText(confirmNight and L.GIVE_CONFIRM or L.HISTORY_DELETE_NIGHT)

    if Tab.exporting then
        right.columns:Hide()
        right.table:Hide()
        right.export:Show()
        right.export.editBox:SetText(ns.History.Export(Tab.night))
        right.export.editBox:SetFocus()
        right.export.editBox:HighlightText()
        Tab.exportText = right.export.editBox:GetText()
        right.exportButton.label:SetText(L.BUTTON_BACK)
        right.hint:SetText(L.HISTORY_COPY_HINT)
    else
        right.columns:Show()
        right.table:Show()
        right.export:Hide()
        right.exportButton.label:SetText(L.BUTTON_EXPORT)
        right.hint:SetText(L.HISTORY_NIGHT_HINT)
    end
    if confirmNight then
        right.hint:SetText(string.format(L.HISTORY_DELETE_NIGHT_HINT, #entries))
    elseif entries[Tab.confirm] then
        right.hint:SetText(string.format(L.HISTORY_DELETE_HINT, ns.History.ItemName(entries[Tab.confirm].link),
            entries[Tab.confirm].player))
    end
end

function Tab.SelectNight(key)
    Tab.night = key
    Tab.exporting = false
    Tab.confirm = nil
    Tab.Refresh()
end

function Tab.SetExporting(on)
    Tab.exporting = on and true or false
    Tab.confirm = nil
    Tab.Refresh()
end

function Tab.Delete(index)
    if Tab.confirm ~= index then
        Tab.confirm = index
        Tab.Refresh()
        return false
    end
    Tab.confirm = nil
    return ns.History.Remove(Tab.night, index)
end

function Tab.DeleteNight()
    if Tab.confirm ~= "night" then
        Tab.confirm = "night"
        Tab.Refresh()
        return false
    end
    Tab.confirm = nil
    return ns.History.RemoveNight(Tab.night)
end

function Tab.Button(name)
    return right and right[name .. "Button"]
end
