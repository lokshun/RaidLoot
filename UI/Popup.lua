local _, ns = ...

local L = ns.L

local Popup = {}
ns.Popup = Popup

Popup.WIDTH = 320
Popup.HEIGHT = 96
Popup.GAP = 8
Popup.TOP_OFFSET = -160
Popup.CHOICES = { "need", "off", "pass" }

local pool, active = {}, {}

local function layout()
    for i, frame in ipairs(active) do
        frame:ClearAllPoints()
        frame:SetPoint("TOP", UIParent, "TOP", 0, Popup.TOP_OFFSET - (i - 1) * (Popup.HEIGHT + Popup.GAP))
    end
end

local function createFrame()
    local frame = CreateFrame("Frame", nil, UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    frame:SetSize(Popup.WIDTH, Popup.HEIGHT)
    frame:SetFrameStrata("DIALOG")
    if frame.SetBackdrop then
        frame:SetBackdrop({
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            edgeSize = 16,
            insets = { left = 4, right = 4, top = 4, bottom = 4 },
        })
        frame:SetBackdropColor(0, 0, 0, 0.9)
    end

    frame.icon = frame:CreateTexture(nil, "ARTWORK")
    frame.icon:SetSize(36, 36)
    frame.icon:SetPoint("TOPLEFT", 12, -12)

    frame.iconButton = CreateFrame("Button", nil, frame)
    frame.iconButton:SetAllPoints(frame.icon)
    frame.iconButton:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink(frame.request.link)
        GameTooltip:Show()
    end)
    frame.iconButton:SetScript("OnLeave", function() GameTooltip:Hide() end)

    frame.name = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.name:SetPoint("TOPLEFT", frame.icon, "TOPRIGHT", 8, 0)
    frame.name:SetPoint("RIGHT", frame, "RIGHT", -12, 0)
    frame.name:SetJustifyH("LEFT")

    frame.gains = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.gains:SetPoint("TOPLEFT", frame.name, "BOTTOMLEFT", 0, -4)

    frame.buttons = {}
    for i, choice in ipairs(Popup.CHOICES) do
        local button = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
        button:SetSize(92, 22)
        button:SetPoint("BOTTOMLEFT", 12 + (i - 1) * 100, 10)
        button:SetText(L["CHOICE_" .. choice:upper()])
        button:SetScript("OnClick", function() ns.Interest.Answer(frame.request, choice) end)
        frame.buttons[choice] = button
    end
    return frame
end

function Popup.Show(request)
    local frame = table.remove(pool) or createFrame()
    frame.request = request
    request.frame = frame
    frame.icon:SetTexture(GetItemIcon(request.itemID))
    frame.name:SetText(request.link)
    frame.gains:SetText(string.format(L.POPUP_GAINS,
        ns.FormatGain(request.result.gainMain), ns.FormatGain(request.result.gainOff)))
    active[#active + 1] = frame
    layout()
    frame:Show()
end

function Popup.Hide(request)
    local frame = request.frame
    if not frame then return end
    frame:Hide()
    frame.request = nil
    request.frame = nil
    for i, f in ipairs(active) do
        if f == frame then
            table.remove(active, i)
            break
        end
    end
    pool[#pool + 1] = frame
    layout()
end

function Popup.ActiveCount()
    return #active
end
