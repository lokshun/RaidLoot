local _, ns = ...

local UI = {}
ns.UI = UI

UI.WHITE = "Interface\\Buttons\\WHITE8X8"
UI.ICON = "Interface\\Icons\\INV_Misc_Coin_01"

UI.COLORS = {
    bg = { 0.07, 0.07, 0.09, 0.96 },
    side = { 0.06, 0.06, 0.075, 1 },
    panel = { 0.095, 0.095, 0.12, 1 },
    raised = { 0.14, 0.14, 0.17, 1 },
    border = { 0.22, 0.22, 0.25, 1 },
    line = { 0.165, 0.165, 0.19, 1 },
    selected = { 0.12, 0.165, 0.23, 1 },
    text = { 0.92, 0.92, 0.92, 1 },
    muted = { 0.6, 0.6, 0.64, 1 },
    dark = { 0.04, 0.04, 0.055, 1 },
    accent = { 0.29, 0.62, 1, 1 },
    need = { 0.3, 0.77, 0.47, 1 },
    off = { 0.35, 0.65, 0.95, 1 },
    pass = { 0.64, 0.64, 0.67, 1 },
    waiting = { 0.88, 0.64, 0.23, 1 },
    noaddon = { 0.45, 0.45, 0.5, 1 },
    loss = { 0.9, 0.4, 0.4, 1 },
}

UI.PILLS = {
    need = { { 0.09, 0.2, 0.13, 1 }, UI.COLORS.need },
    off = { { 0.086, 0.165, 0.25, 1 }, UI.COLORS.off },
    pass = { { 0.15, 0.15, 0.17, 1 }, UI.COLORS.pass },
    waiting = { { 0.23, 0.17, 0.07, 1 }, UI.COLORS.waiting },
    noanswer = { { 0.15, 0.15, 0.17, 1 }, UI.COLORS.muted },
    noaddon = { { 0.12, 0.12, 0.14, 1 }, UI.COLORS.noaddon },
}

UI.BUTTONS = {
    primary = { UI.COLORS.accent, UI.COLORS.dark },
    secondary = { UI.COLORS.raised, UI.COLORS.text },
    need = { { 0.18, 0.62, 0.35, 1 }, { 1, 1, 1, 1 } },
    off = { { 0.18, 0.45, 0.75, 1 }, { 1, 1, 1, 1 } },
    pass = { UI.COLORS.raised, UI.COLORS.text },
    warn = { UI.COLORS.waiting, UI.COLORS.dark },
    done = { UI.COLORS.need, UI.COLORS.dark },
    ghost = { { 0, 0, 0, 0 }, UI.COLORS.muted },
}

function UI.Tex(parent, layer, color)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND")
    t:SetColorTexture(unpack(color or UI.COLORS.panel))
    return t
end

function UI.Fill(frame, color)
    local t = UI.Tex(frame, "BACKGROUND", color)
    t:SetAllPoints()
    frame.bg = t
    return t
end

function UI.Border(frame, color)
    color = color or UI.COLORS.border
    local edges = {
        { "TOPLEFT", "TOPRIGHT", "SetHeight" },
        { "BOTTOMLEFT", "BOTTOMRIGHT", "SetHeight" },
        { "TOPLEFT", "BOTTOMLEFT", "SetWidth" },
        { "TOPRIGHT", "BOTTOMRIGHT", "SetWidth" },
    }
    frame.edges = {}
    for i, e in ipairs(edges) do
        local t = UI.Tex(frame, "BORDER", color)
        t:SetPoint(e[1])
        t:SetPoint(e[2])
        t[e[3]](t, 1)
        frame.edges[i] = t
    end
end

function UI.SetBorderColor(frame, color)
    for _, t in ipairs(frame.edges or {}) do t:SetColorTexture(unpack(color)) end
end

function UI.Text(parent, font, color)
    local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    fs:SetTextColor(unpack(color or UI.COLORS.text))
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    return fs
end

function UI.Width(fs, fallback)
    return fs:GetStringWidth() or fallback or 40
end

function UI.SetStyle(button, style)
    local colors = UI.BUTTONS[style] or UI.BUTTONS.secondary
    button.style = style
    button.bg:SetColorTexture(unpack(colors[1]))
    button.label:SetTextColor(unpack(colors[2]))
end

function UI.Button(parent, text, style, width, height)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width or 100, height or 26)
    UI.Fill(b)
    local hover = b:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints()
    hover:SetColorTexture(1, 1, 1, 0.08)
    b.label = UI.Text(b, "GameFontHighlight")
    b.label:SetPoint("CENTER")
    b.label:SetText(text)
    UI.SetStyle(b, style)
    return b
end

function UI.SetEnabled(button, enabled)
    if enabled then
        button:Enable()
        button:SetAlpha(1)
    else
        button:Disable()
        button:SetAlpha(0.4)
    end
end

function UI.Pill(parent)
    local p = CreateFrame("Frame", nil, parent)
    p:SetHeight(18)
    UI.Fill(p)
    p.text = UI.Text(p, "GameFontHighlightSmall")
    p.text:SetPoint("CENTER")
    return p
end

function UI.SetPill(pill, text, kind)
    local colors = UI.PILLS[kind] or UI.PILLS.noanswer
    pill.kind = kind
    pill.text:SetText(text)
    pill.bg:SetColorTexture(unpack(colors[1]))
    pill.text:SetTextColor(unpack(colors[2]))
    pill:SetWidth(UI.Width(pill.text) + 16)
end

function UI.Bar(parent, width, height)
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetSize(width, height)
    bar.width = width
    UI.Fill(bar, UI.COLORS.line)
    bar.fill = UI.Tex(bar, "ARTWORK", UI.COLORS.need)
    bar.fill:SetPoint("TOPLEFT")
    bar.fill:SetPoint("BOTTOMLEFT")
    return bar
end

function UI.SetBar(bar, fraction, color)
    bar.fraction = fraction
    bar.color = color
    if not fraction or fraction <= 0 then
        bar.fill:Hide()
        return
    end
    bar.fill:SetWidth(math.max(1, bar.width * math.min(1, fraction)))
    bar.fill:SetColorTexture(unpack(color or UI.COLORS.need))
    bar.fill:Show()
end

UI.QUALITY_HEX = {
    [0] = "9d9d9d", [1] = "ffffff", [2] = "1eff00", [3] = "0070dd",
    [4] = "a335ee", [5] = "ff8000", [6] = "e6cc80", [7] = "00ccff",
}

local function hexColor(hex)
    return { tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255, 1 }
end

function UI.QualityColor(quality)
    local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    if c then return { c.r, c.g, c.b, 1 } end
    local hex = UI.QUALITY_HEX[quality]
    return hex and hexColor(hex) or { 0.8, 0.8, 0.8, 1 }
end

function UI.LinkColor(link)
    link = link or ""
    local quality = tonumber(link:match("|cnIQ(%d+):"))
    if quality then return UI.QualityColor(quality) end
    local hex = link:match("|c%x%x(%x%x%x%x%x%x)")
    if hex then return hexColor(hex) end
    return { 0.8, 0.8, 0.8, 1 }
end

function UI.ClassColor(class)
    local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if not c then return UI.COLORS.text end
    return { c.r, c.g, c.b, 1 }
end

function UI.ItemIcon(item)
    if C_Item and C_Item.GetItemIconByID then return C_Item.GetItemIconByID(item) end
    local _, _, _, _, icon = GetItemInfoInstant(item)
    return icon
end

function UI.ShowItemTooltip(owner, link)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetHyperlink(link)
    GameTooltip:Show()
end

function UI.HideTooltip()
    GameTooltip:Hide()
end

function UI.ItemButton(parent, size)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(size, size)
    b.border = UI.Tex(b, "BACKGROUND", UI.COLORS.border)
    b.border:SetAllPoints()
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetPoint("TOPLEFT", 2, -2)
    b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b:SetScript("OnEnter", function(self)
        if self.link then UI.ShowItemTooltip(self, self.link) end
    end)
    b:SetScript("OnLeave", UI.HideTooltip)
    return b
end

function UI.SetItem(button, itemID, link)
    button.link = link
    button.icon:SetTexture(UI.ItemIcon(itemID))
    button.border:SetColorTexture(unpack(UI.LinkColor(link)))
end

function UI.Scroll(parent)
    local scroll = CreateFrame("ScrollFrame", nil, parent)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(1, 1)
    scroll:SetScrollChild(content)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local range = self:GetVerticalScrollRange() or 0
        local value = (self:GetVerticalScroll() or 0) - delta * 30
        self:SetVerticalScroll(math.max(0, math.min(range, value)))
    end)
    scroll.content = content
    return scroll, content
end

function UI.Toggle(parent, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(36, 20)
    UI.Fill(b, UI.COLORS.border)
    b.knob = UI.Tex(b, "ARTWORK", UI.COLORS.text)
    b.knob:SetSize(16, 16)
    b:SetScript("OnClick", onClick)
    return b
end

function UI.SetToggle(toggle, on)
    toggle.checked = on and true or false
    toggle.bg:SetColorTexture(unpack(on and UI.COLORS.accent or UI.COLORS.border))
    toggle.knob:ClearAllPoints()
    toggle.knob:SetPoint("LEFT", on and 18 or 2, 0)
end
