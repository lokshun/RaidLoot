local _, ns = ...

local L = ns.L

local Options = {}
ns.Options = Options

Options.QUALITY_COLORS = { [2] = "ff1eff00", [3] = "ff0070dd", [4] = "ffa335ee", [5] = "ffff8000" }

Options.ITEMS = {
    {
        key = "minQuality", section = "loot", kind = "stepper", min = 2, max = 5, step = 1,
        format = function(v)
            return string.format("|c%s%s|r", Options.QUALITY_COLORS[v], L["QUALITY_" .. v])
        end,
    },
    { key = "rankingVisibleToRaid", section = "loot", kind = "toggle" },
    { key = "popupOnlyUpgrades", section = "popup", kind = "toggle" },
    {
        key = "popupTimeout", section = "popup", kind = "stepper", min = 15, max = 120, step = 15,
        format = function(v) return string.format(L.SECONDS, v) end,
    },
    {
        key = "equityMalus", section = "equity", kind = "stepper", min = 0, max = 0.10, step = 0.01,
        format = function(v)
            if v == 0 then return L.OFF end
            return string.format("%d%%", math.floor(v * 100 + 0.5))
        end,
    },
    { key = "minimapButton", section = "access", kind = "toggle" },
}

Options.SECTIONS = { "loot", "popup", "equity", "access" }

function Options.InSection(section)
    local items = {}
    for _, item in ipairs(Options.ITEMS) do
        if item.section == section then items[#items + 1] = item end
    end
    return items
end

function Options.Find(key)
    for _, item in ipairs(Options.ITEMS) do
        if item.key == key then return item end
    end
    return nil
end

local function changed()
    ns.MinimapButton.Update()
    ns.MainWindow.Refresh()
end

function Options.Step(key, direction)
    local item = Options.Find(key)
    if not item or item.kind ~= "stepper" then return nil end
    local steps = math.floor(ns.Config.Get(key) / item.step + 0.5) + direction
    local value = math.max(item.min, math.min(item.max, steps * item.step))
    ns.Config.Set(key, value)
    changed()
    return value
end

function Options.Toggle(key)
    local item = Options.Find(key)
    if not item or item.kind ~= "toggle" then return nil end
    local value = not ns.Config.Get(key)
    ns.Config.Set(key, value)
    changed()
    return value
end

function Options.Text(key)
    local item = Options.Find(key)
    local value = ns.Config.Get(key)
    if item and item.format then return item.format(value) end
    return tostring(value)
end

function Options.CanStep(key, direction)
    local item = Options.Find(key)
    local value = ns.Config.Get(key)
    if direction < 0 then return value > item.min + item.step / 2 end
    return value < item.max - item.step / 2
end
