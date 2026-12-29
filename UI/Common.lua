local _, ns = ...

local UI = {}
ns.UI = UI

UI.BACKDROP_TEMPLATE = BackdropTemplateMixin and "BackdropTemplate" or nil

function UI.ApplyBackdrop(frame)
    if not frame.SetBackdrop then return end
    frame:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    frame:SetBackdropColor(0, 0, 0, 0.9)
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
