local _, ns = ...

local L = ns.L

local Window = {}
ns.HistoryWindow = Window

Window.WIDTH = 520
Window.HEIGHT = 380
Window.LINE_HEIGHT = 16

local frame, content, exportFrame
local lineStrings = {}

local function button(parent, text, width, onClick)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(width, 22)
    b:SetText(text)
    b:SetScript("OnClick", onClick)
    return b
end

local function create()
    frame = CreateFrame("Frame", "RaidLootHistoryFrame", UIParent, ns.UI.BACKDROP_TEMPLATE)
    frame:SetSize(Window.WIDTH, Window.HEIGHT)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("HIGH")
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    ns.UI.ApplyBackdrop(frame)
    if UISpecialFrames then table.insert(UISpecialFrames, "RaidLootHistoryFrame") end

    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", 12, -12)
    title:SetText(L.HISTORY_TITLE)

    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)

    frame.prevButton = button(frame, "<", 28, function() Window.Step(1) end)
    frame.prevButton:SetPoint("TOPLEFT", 12, -34)
    frame.night = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.night:SetPoint("LEFT", frame.prevButton, "RIGHT", 8, 0)
    frame.nextButton = button(frame, ">", 28, function() Window.Step(-1) end)
    frame.nextButton:SetPoint("LEFT", frame.night, "RIGHT", 8, 0)

    frame.exportButton = button(frame, L.BUTTON_EXPORT, 100, function() Window.ShowExport() end)
    frame.exportButton:SetPoint("BOTTOMLEFT", 12, 10)

    local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 12, -64)
    scroll:SetPoint("BOTTOMRIGHT", -32, 40)
    content = CreateFrame("Frame", nil, scroll)
    content:SetSize(Window.WIDTH - 50, 1)
    scroll:SetScrollChild(content)
end

local function createExportFrame()
    exportFrame = CreateFrame("Frame", "RaidLootExportFrame", UIParent, ns.UI.BACKDROP_TEMPLATE)
    exportFrame:SetSize(Window.WIDTH, 260)
    exportFrame:SetPoint("CENTER")
    exportFrame:SetFrameStrata("DIALOG")
    ns.UI.ApplyBackdrop(exportFrame)
    if UISpecialFrames then table.insert(UISpecialFrames, "RaidLootExportFrame") end

    local close = CreateFrame("Button", nil, exportFrame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)

    local scroll = CreateFrame("ScrollFrame", nil, exportFrame, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 12, -28)
    scroll:SetPoint("BOTTOMRIGHT", -32, 12)

    local editBox = CreateFrame("EditBox", nil, scroll)
    editBox:SetMultiLine(true)
    editBox:SetMaxLetters(0)
    editBox:SetFontObject(ChatFontNormal)
    editBox:SetWidth(Window.WIDTH - 50)
    editBox:SetAutoFocus(false)
    editBox:EnableMouse(true)
    editBox:SetScript("OnEscapePressed", function() exportFrame:Hide() end)
    scroll:SetScrollChild(editBox)
    exportFrame.editBox = editBox
end

function Window.IsShown()
    return frame ~= nil and frame:IsShown()
end

function Window.Refresh()
    if not Window.IsShown() then return end
    local nights = ns.History.Nights()
    Window.index = math.max(1, math.min(Window.index or 1, #nights))
    local key = nights[Window.index]
    frame.night:SetText(key or "")
    if Window.index < #nights then frame.prevButton:Enable() else frame.prevButton:Disable() end
    if Window.index > 1 then frame.nextButton:Enable() else frame.nextButton:Disable() end

    Window.lines = {}
    for i, entry in ipairs(ns.History.Night(key)) do Window.lines[i] = ns.History.FormatEntry(entry) end
    for i, text in ipairs(Window.lines) do
        local line = lineStrings[i]
        if not line then
            line = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            line:SetPoint("TOPLEFT", 4, -(i - 1) * Window.LINE_HEIGHT)
            line:SetWidth(Window.WIDTH - 60)
            line:SetJustifyH("LEFT")
            lineStrings[i] = line
        end
        line:SetText(text)
        line:Show()
    end
    for i = #Window.lines + 1, #lineStrings do lineStrings[i]:Hide() end
    content:SetHeight(math.max(1, #Window.lines * Window.LINE_HEIGHT))
end

function Window.Step(delta)
    Window.index = (Window.index or 1) + delta
    Window.Refresh()
end

function Window.Show()
    if #ns.History.Nights() == 0 then
        ns.Print(L.HISTORY_EMPTY)
        return false
    end
    if not frame then create() end
    Window.index = 1
    frame:Show()
    Window.Refresh()
    return true
end

function Window.Toggle()
    if Window.IsShown() then
        frame:Hide()
    else
        Window.Show()
    end
end

function Window.ShowExport()
    local key = ns.History.Nights()[Window.index or 1]
    if not key then return end
    if not exportFrame then createExportFrame() end
    exportFrame.editBox:SetText(ns.History.Export(key))
    exportFrame:Show()
    exportFrame.editBox:SetFocus()
    exportFrame.editBox:HighlightText()
    Window.exportText = exportFrame.editBox:GetText()
end

function Window.Button(name)
    return frame and frame[name .. "Button"]
end
