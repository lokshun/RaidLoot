local _, ns = ...

local L = ns.L
local UI = ns.UI

local Button = {}
ns.MinimapButton = Button

Button.SIZE = 31
Button.MARGIN = 10

local button

function Button.Position(angle, width, height)
    local a = math.rad(angle)
    local w = (width or 140) / 2 + Button.MARGIN
    local h = (height or 140) / 2 + Button.MARGIN
    return math.floor(math.cos(a) * w + 0.5), math.floor(math.sin(a) * h + 0.5)
end

function Button.AngleTo(cx, cy, mx, my)
    return math.deg(math.atan2(cy - my, cx - mx)) % 360
end

local function place()
    local x, y = Button.Position(ns.Config.Get("minimapAngle"), Minimap:GetWidth(), Minimap:GetHeight())
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

function Button.OnDragUpdate()
    local mx, my = Minimap:GetCenter()
    if not (mx and my) then return end
    local scale = Minimap:GetEffectiveScale() or 1
    local cx, cy = GetCursorPosition()
    local angle = Button.AngleTo(cx / scale, cy / scale, mx, my)
    ns.Config.Set("minimapAngle", math.floor(angle * 10 + 0.5) / 10)
    place()
end

function Button.OnClick(mouseButton)
    if mouseButton == "RightButton" then
        ns.MainWindow.Toggle("options")
    else
        ns.MainWindow.Toggle("loot")
    end
end

local function showTooltip(owner)
    GameTooltip:SetOwner(owner, "ANCHOR_LEFT")
    GameTooltip:SetText(L.WINDOW_TITLE, 1, 1, 1)
    GameTooltip:AddLine(L.MINIMAP_LEFT, 0.8, 0.8, 0.8)
    GameTooltip:AddLine(L.MINIMAP_RIGHT, 0.8, 0.8, 0.8)
    GameTooltip:AddLine(L.MINIMAP_DRAG, 0.5, 0.5, 0.5)
    GameTooltip:Show()
end

local function create()
    button = CreateFrame("Button", nil, Minimap)
    button:SetSize(Button.SIZE, Button.SIZE)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel((Minimap:GetFrameLevel() or 0) + 8)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")

    local back = button:CreateTexture(nil, "BACKGROUND")
    back:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    back:SetSize(20, 20)
    back:SetPoint("TOPLEFT", 7, -5)
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetSize(18, 18)
    icon:SetPoint("TOPLEFT", 7, -6)
    icon:SetTexture(UI.ICON)
    icon:SetTexCoord(0.05, 0.95, 0.05, 0.95)
    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")
    local light = button:CreateTexture(nil, "HIGHLIGHT")
    light:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    light:SetBlendMode("ADD")
    light:SetAllPoints()

    button:SetScript("OnClick", function(_, mouseButton) Button.OnClick(mouseButton) end)
    button:SetScript("OnEnter", showTooltip)
    button:SetScript("OnLeave", UI.HideTooltip)
    button:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", Button.OnDragUpdate) end)
    button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    place()
end

function Button.Update()
    if not Minimap then return end
    if ns.Config.Get("minimapButton") then
        if not button then create() end
        button:Show()
    elseif button then
        button:Hide()
    end
end

function Button.Frame()
    return button
end
