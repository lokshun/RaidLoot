local _, ns = ...

local L = ns.L

local Tooltip = {}
ns.Tooltip = Tooltip

Tooltip.TOP = 3

function Tooltip.FindSession(itemID)
    local order = ns.sessionOrder or {}
    for i = #order, 1, -1 do
        if order[i].items[itemID] then return order[i] end
    end
    return nil
end

function Tooltip.TopLines(session, itemID)
    local malus = ns.Config.Get("equityMalus")
    local rows = ns.Ranking.BuildRows(session, itemID, {}, {}, malus, ns.received)
    local top = ns.Ranking.Top(rows, Tooltip.TOP, malus)
    local lines = {}
    for i, entry in ipairs(top) do
        lines[i] = string.format("%d. %s %s (%s)", i, entry.player,
            ns.FormatGain(ns.Ranking.RelevantGain(entry)), ns.RankingWindow.FormatRow(entry).choice)
    end
    if #lines == 0 then lines[1] = L.TOOLTIP_NOBODY end
    return lines
end

function Tooltip.Lines(itemID)
    local session = Tooltip.FindSession(itemID)
    if not session then return nil end
    local lines = { L.TOOLTIP_HEADER }
    for _, line in ipairs(Tooltip.TopLines(session, itemID)) do lines[#lines + 1] = line end
    return lines
end

function Tooltip.OnItem(tooltip, itemID)
    local lines = itemID and Tooltip.Lines(itemID)
    if not lines then return end
    tooltip:AddLine(" ")
    for i, text in ipairs(lines) do
        if i == 1 then
            tooltip:AddLine(text, 0.2, 0.8, 1)
        else
            tooltip:AddLine(text, 1, 1, 1)
        end
    end
end

local function isMainTooltip(tooltip)
    return tooltip == GameTooltip or tooltip == ItemRefTooltip
end

function Tooltip.Install()
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
            if isMainTooltip(tooltip) then Tooltip.OnItem(tooltip, data and data.id) end
        end)
        return
    end
    for _, tooltip in ipairs({ GameTooltip, ItemRefTooltip }) do
        if tooltip and tooltip.HookScript then
            tooltip:HookScript("OnTooltipSetItem", function(self)
                local _, link = self:GetItem()
                Tooltip.OnItem(self, ns.Session.ItemID(link))
            end)
        end
    end
end
