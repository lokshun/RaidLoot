local _, ns = ...

local L = ns.L
local UI = ns.UI

local Tab = {}
ns.OptionsTab = Tab

Tab.PADDING = 16
Tab.GAP = 14
Tab.ITEM_HEIGHT = 52
Tab.BINDING = "RAIDLOOT_TOGGLE"

local page
local rows = {}

local function refreshRow(row)
    local item = row.item
    if row.keyText then
        local key = GetBindingKey and GetBindingKey(Tab.BINDING)
        row.keyText:SetText(key or L.KEY_UNSET)
    elseif item.kind == "toggle" then
        UI.SetToggle(row.toggle, ns.Config.Get(item.key))
    else
        row.value:SetText(ns.Options.Text(item.key))
        UI.SetEnabled(row.minus, ns.Options.CanStep(item.key, -1))
        UI.SetEnabled(row.plus, ns.Options.CanStep(item.key, 1))
    end
end

function Tab.Refresh()
    for _, row in ipairs(rows) do refreshRow(row) end
end

local function createStepper(row, panel, y)
    local box = CreateFrame("Frame", nil, panel)
    box:SetSize(136, 26)
    box:SetPoint("TOPRIGHT", -14, y + 2)
    UI.Fill(box, UI.COLORS.side)
    UI.Border(box)
    row.minus = UI.Button(box, "-", "ghost", 26, 26)
    row.minus:SetPoint("LEFT")
    row.minus.label:SetTextColor(unpack(UI.COLORS.text))
    row.plus = UI.Button(box, "+", "ghost", 26, 26)
    row.plus:SetPoint("RIGHT")
    row.plus.label:SetTextColor(unpack(UI.COLORS.text))
    row.value = UI.Text(box, "GameFontHighlight")
    row.value:SetPoint("CENTER")
    row.value:SetJustifyH("CENTER")
    row.minus:SetScript("OnClick", function()
        ns.Options.Step(row.item.key, -1)
        refreshRow(row)
    end)
    row.plus:SetScript("OnClick", function()
        ns.Options.Step(row.item.key, 1)
        refreshRow(row)
    end)
end

local function createRow(panel, item, y, width)
    local row = { item = item }
    local id = item.key:upper()
    row.label = UI.Text(panel, "GameFontHighlight")
    row.label:SetPoint("TOPLEFT", 14, y)
    row.label:SetText(L["OPTION_" .. id])
    row.help = UI.Text(panel, "GameFontHighlightSmall", UI.COLORS.muted)
    row.help:SetPoint("TOPLEFT", row.label, "BOTTOMLEFT", 0, -4)
    row.help:SetWidth(width - 180)
    row.help:SetWordWrap(true)
    row.help:SetText(L["OPTION_HELP_" .. id])

    if item.kind == "toggle" then
        row.toggle = UI.Toggle(panel, function()
            ns.Options.Toggle(item.key)
            refreshRow(row)
        end)
        row.toggle:SetPoint("TOPRIGHT", -14, y)
    elseif item.kind == "binding" then
        local box = CreateFrame("Frame", nil, panel)
        box:SetSize(110, 22)
        box:SetPoint("TOPRIGHT", -14, y + 2)
        UI.Fill(box, UI.COLORS.side)
        UI.Border(box)
        row.keyText = UI.Text(box, "GameFontHighlightSmall", UI.COLORS.muted)
        row.keyText:SetPoint("CENTER")
    else
        createStepper(row, panel, y)
    end
    rows[#rows + 1] = row
end

local function createSection(index, section, width, height)
    local column, line = (index - 1) % 2, math.floor((index - 1) / 2)
    local panel = CreateFrame("Frame", nil, page)
    panel:SetSize(width, height)
    panel:SetPoint("TOPLEFT", Tab.PADDING + column * (width + Tab.GAP), -Tab.PADDING - line * (height + Tab.GAP))
    UI.Fill(panel, UI.COLORS.panel)
    UI.Border(panel, UI.COLORS.line)
    local title = UI.Text(panel, "GameFontHighlightSmall", UI.COLORS.muted)
    title:SetPoint("TOPLEFT", 14, -12)
    title:SetText(L["SECTION_" .. section:upper()])
    local items = ns.Options.InSection(section)
    if section == "access" then items[#items + 1] = { key = "keybinding", kind = "binding" } end
    for i, item in ipairs(items) do createRow(panel, item, -34 - (i - 1) * Tab.ITEM_HEIGHT, width) end
end

function Tab.Create(parent, width, height)
    page = parent
    local panelWidth = (width - 2 * Tab.PADDING - Tab.GAP) / 2
    local panelHeight = (height - 2 * Tab.PADDING - Tab.GAP - 24) / 2
    for i, section in ipairs(ns.Options.SECTIONS) do createSection(i, section, panelWidth, panelHeight) end
    local footer = UI.Text(page, "GameFontHighlightSmall", UI.COLORS.muted)
    footer:SetPoint("BOTTOMLEFT", Tab.PADDING, 14)
    footer:SetText(L.OPTIONS_FOOTER)
end

function Tab.Row(key)
    for _, row in ipairs(rows) do
        if row.item.key == key then return row end
    end
    return nil
end
