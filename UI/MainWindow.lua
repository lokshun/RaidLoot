local _, ns = ...

local L = ns.L
local UI = ns.UI

local Window = {}
ns.MainWindow = Window

Window.NAME = "RaidLootFrame"
Window.WIDTH = 740
Window.HEIGHT = 480
Window.COMPACT_WIDTH = 530
Window.MAX_WIDTH = 1400
Window.MAX_HEIGHT = 1000
Window.TITLE_HEIGHT = 36
Window.TABS = { "loot", "history", "options" }

local frame
local tabButtons = {}

local function module(tab)
    if tab == "loot" then return ns.LootTab end
    if tab == "history" then return ns.HistoryTab end
    return ns.OptionsTab
end

local function saved()
    local db = ns.Config.db
    if not db then return {} end
    db.window = db.window or {}
    return db.window
end

local function savePosition()
    local pos = saved()
    local point, _, relativePoint, x, y = frame:GetPoint()
    pos.point, pos.relativePoint, pos.x, pos.y = point, relativePoint, x, y
    pos.width, pos.height = frame:GetWidth(), frame:GetHeight()
end

local function restorePosition()
    local pos = saved()
    frame:ClearAllPoints()
    if pos.point then
        frame:SetPoint(pos.point, UIParent, pos.relativePoint, pos.x, pos.y)
    else
        frame:SetPoint("CENTER")
    end
    if pos.width and pos.height then frame:SetSize(pos.width, pos.height) end
end

function Window.MinWidth()
    return ns.LootTab.compact and Window.COMPACT_WIDTH or Window.WIDTH
end

function Window.UpdateBounds()
    if not frame then return end
    local minWidth = Window.MinWidth()
    if frame.SetResizeBounds then
        frame:SetResizeBounds(minWidth, Window.HEIGHT, Window.MAX_WIDTH, Window.MAX_HEIGHT)
    elseif frame.SetMinResize then
        frame:SetMinResize(minWidth, Window.HEIGHT)
    end
    local width = frame:GetWidth()
    if width and width < minWidth then frame:SetWidth(minWidth) end
end

function Window.Layout(width, height)
    Window.width, Window.height = width, height
    local bodyWidth, bodyHeight = width - 2, height - Window.TITLE_HEIGHT - 2
    for _, tab in ipairs(Window.TABS) do module(tab).Layout(bodyWidth, bodyHeight) end
end

local function createGrip()
    local grip = CreateFrame("Button", nil, frame)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", -2, 2)
    grip:SetFrameLevel((frame:GetFrameLevel() or 0) + 10)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:SetScript("OnMouseDown", function() frame:StartSizing("BOTTOMRIGHT") end)
    grip:SetScript("OnMouseUp", function()
        frame:StopMovingOrSizing()
        savePosition()
    end)
    frame.grip = grip
end

local function createTabButton(i, tab)
    local b = CreateFrame("Button", nil, frame)
    b:SetHeight(Window.TITLE_HEIGHT)
    b.label = UI.Text(b, "GameFontHighlight", UI.COLORS.muted)
    b.label:SetPoint("CENTER")
    b.label:SetText(L["TAB_" .. tab:upper()])
    b:SetWidth(UI.Width(b.label, 60) + 24)
    b.underline = UI.Tex(b, "ARTWORK", UI.COLORS.accent)
    b.underline:SetPoint("BOTTOMLEFT")
    b.underline:SetPoint("BOTTOMRIGHT")
    b.underline:SetHeight(2)
    if i == 1 then
        b:SetPoint("LEFT", frame.title, "RIGHT", 18, 0)
    else
        b:SetPoint("LEFT", tabButtons[Window.TABS[i - 1]], "RIGHT", 0, 0)
    end
    b:SetScript("OnClick", function() Window.ShowTab(tab) end)
    tabButtons[tab] = b
end

local function create()
    frame = CreateFrame("Frame", Window.NAME, UIParent)
    frame:SetSize(Window.WIDTH, Window.HEIGHT)
    frame:SetFrameStrata("HIGH")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:SetResizable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        savePosition()
    end)
    UI.Fill(frame, UI.COLORS.bg)
    UI.Border(frame)
    if UISpecialFrames then table.insert(UISpecialFrames, Window.NAME) end

    local line = UI.Tex(frame, "BORDER", UI.COLORS.line)
    line:SetPoint("TOPLEFT", 1, -Window.TITLE_HEIGHT)
    line:SetPoint("TOPRIGHT", -1, -Window.TITLE_HEIGHT)
    line:SetHeight(1)

    local logo = frame:CreateTexture(nil, "ARTWORK")
    logo:SetSize(20, 20)
    logo:SetPoint("TOPLEFT", 12, -8)
    logo:SetTexture(UI.ICON)
    logo:SetTexCoord(0.07, 0.93, 0.07, 0.93)

    frame.title = UI.Text(frame, "GameFontNormalLarge", UI.COLORS.text)
    frame.title:SetPoint("LEFT", logo, "RIGHT", 8, 0)
    frame.title:SetText(L.WINDOW_TITLE)

    for i, tab in ipairs(Window.TABS) do createTabButton(i, tab) end

    frame.closeButton = UI.Button(frame, "x", "ghost", 28, 28)
    frame.closeButton:SetPoint("TOPRIGHT", -4, -4)
    frame.closeButton:SetScript("OnClick", function() Window.Hide() end)

    frame.body = CreateFrame("Frame", nil, frame)
    frame.body:SetPoint("TOPLEFT", 1, -Window.TITLE_HEIGHT - 1)
    frame.body:SetPoint("BOTTOMRIGHT", -1, 1)
    frame.body.width = Window.WIDTH - 2
    frame.body.height = Window.HEIGHT - Window.TITLE_HEIGHT - 2

    frame.pages = {}
    for _, tab in ipairs(Window.TABS) do
        local page = CreateFrame("Frame", nil, frame.body)
        page:SetAllPoints()
        page:Hide()
        frame.pages[tab] = page
        module(tab).Create(page, frame.body.width, frame.body.height)
    end
    createGrip()
    restorePosition()
    Window.UpdateBounds()
    frame:SetScript("OnSizeChanged", function(_, width, height) Window.Layout(width, height) end)
    Window.Layout(frame:GetWidth() or Window.WIDTH, frame:GetHeight() or Window.HEIGHT)
end

function Window.IsShown()
    return frame ~= nil and frame:IsShown()
end

function Window.Refresh()
    if not Window.IsShown() then return end
    module(Window.tab).Refresh()
end

function Window.ShowTab(tab)
    if not frame then create() end
    Window.tab = tab
    for name, page in pairs(frame.pages) do
        local active = name == tab
        if active then page:Show() else page:Hide() end
        local b = tabButtons[name]
        b.label:SetTextColor(unpack(active and UI.COLORS.text or UI.COLORS.muted))
        if active then b.underline:Show() else b.underline:Hide() end
    end
    frame:Show()
    module(tab).Refresh()
end

function Window.Show(tab)
    Window.ShowTab(tab or Window.tab or "loot")
end

function Window.Hide()
    if frame then frame:Hide() end
end

function Window.Toggle(tab)
    if Window.IsShown() and (tab == nil or tab == Window.tab) then
        Window.Hide()
    else
        Window.Show(tab)
    end
end

function Window.TabButton(tab)
    return tabButtons[tab]
end
