local _, ns = ...

local L = ns.L
local UI = ns.UI

local Popup = {}
ns.Popup = Popup

Popup.WIDTH = 340
Popup.HEIGHT = 104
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

local function gainColor(gain)
    if gain == nil then return UI.COLORS.muted end
    if gain >= 0.05 then return UI.COLORS.need end
    if gain < 0 then return UI.COLORS.loss end
    return UI.COLORS.text
end

local function colored(gain)
    local c = gainColor(gain)
    return string.format("|cff%02x%02x%02x%s|r", math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5),
        math.floor(c[3] * 255 + 0.5), ns.FormatGain(gain))
end

function Popup.GainsText(result)
    return string.format(L.POPUP_GAINS, colored(result.gainMain), colored(result.gainOff))
end

function Popup.Update(frame, now)
    local request = frame.request
    if not request then return end
    local remaining = ns.Present.TimeLeft(frame.started, frame.duration, now)
    frame.left:SetText(string.format(L.SECONDS, remaining))
    UI.SetBar(frame.bar, frame.duration > 0 and remaining / frame.duration or 0, UI.COLORS.waiting)
end

local function createFrame()
    local frame = CreateFrame("Frame", nil, UIParent)
    frame:SetSize(Popup.WIDTH, Popup.HEIGHT)
    frame:SetFrameStrata("DIALOG")
    UI.Fill(frame, UI.COLORS.bg)
    UI.Border(frame)

    frame.item = UI.ItemButton(frame, 36)
    frame.item:SetPoint("TOPLEFT", 12, -12)

    frame.name = UI.Text(frame, "GameFontHighlight")
    frame.name:SetPoint("TOPLEFT", frame.item, "TOPRIGHT", 10, -2)
    frame.name:SetPoint("RIGHT", frame, "RIGHT", -56, 0)

    frame.gains = UI.Text(frame, "GameFontHighlightSmall", UI.COLORS.muted)
    frame.gains:SetPoint("BOTTOMLEFT", frame.item, "BOTTOMRIGHT", 10, 2)

    frame.left = UI.Text(frame, "GameFontHighlightSmall", UI.COLORS.muted)
    frame.left:SetPoint("TOPRIGHT", -12, -14)

    frame.bar = UI.Bar(frame, Popup.WIDTH - 24, 3)
    frame.bar:SetPoint("TOPLEFT", 12, -56)

    frame.buttons = {}
    local width = (Popup.WIDTH - 24 - 12) / 3
    for i, choice in ipairs(Popup.CHOICES) do
        local button = UI.Button(frame, L["CHOICE_" .. choice:upper()], choice, width, 28)
        button:SetPoint("BOTTOMLEFT", 12 + (i - 1) * (width + 6), 12)
        button:SetScript("OnClick", function() ns.Interest.Answer(frame.request, choice) end)
        frame.buttons[choice] = button
    end

    local elapsed = 0
    frame:SetScript("OnUpdate", function(self, dt)
        elapsed = elapsed + (dt or 0)
        if elapsed < 0.2 then return end
        elapsed = 0
        Popup.Update(self, GetTime())
    end)
    return frame
end

function Popup.Show(request)
    local frame = table.remove(pool) or createFrame()
    frame.request = request
    request.frame = frame
    frame.started = GetTime()
    frame.duration = ns.Config.Get("popupTimeout")
    UI.SetItem(frame.item, request.itemID, request.link)
    frame.name:SetText(request.link)
    frame.gains:SetText(Popup.GainsText(request.result))
    Popup.Update(frame, frame.started)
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
