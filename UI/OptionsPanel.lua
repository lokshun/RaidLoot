local _, ns = ...

local L = ns.L

local Panel = {}
ns.OptionsPanel = Panel

local frame

function Panel.Create()
    if frame then return frame end
    frame = CreateFrame("Frame")
    local title = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText(L.WINDOW_TITLE)
    local text = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    text:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -12)
    text:SetText(L.OPTIONS_MOVED)
    frame.openButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    frame.openButton:SetSize(180, 24)
    frame.openButton:SetPoint("TOPLEFT", text, "BOTTOMLEFT", 0, -12)
    frame.openButton:SetText(L.OPTIONS_OPEN)
    frame.openButton:SetScript("OnClick", function()
        if HideUIPanel and SettingsPanel then HideUIPanel(SettingsPanel) end
        ns.MainWindow.Show("options")
    end)
    return frame
end

function Panel.Register()
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
    Panel.category = Settings.RegisterCanvasLayoutCategory(Panel.Create(), L.WINDOW_TITLE)
    Settings.RegisterAddOnCategory(Panel.category)
end

function Panel.Button()
    return frame and frame.openButton
end
