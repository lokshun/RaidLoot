WowStub = {}

function WowStub.Reset()
    WowStub.sent = {}
    WowStub.chat = {}
    WowStub.printed = {}
    WowStub.frames = {}
    WowStub.locale = "enUS"
    WowStub.player = "Moi"
    WowStub.lootMethod = { "master", 0, nil }
    WowStub.leaders = {}
    WowStub.timers = {}

    ForeverLevelingBiS_API = nil
    RaidLootDB = nil
    SlashCmdList = {}

    GetLocale = function() return WowStub.locale end
    UnitName = function(unit)
        if unit == "player" then return WowStub.player end
        if unit == "target" and WowStub.target then return WowStub.target.name end
        return WowStub.units and WowStub.units[unit]
    end
    UnitIsGroupLeader = function(name) return WowStub.leaders[name] end
    GetLootMethod = function() return unpack(WowStub.lootMethod, 1, 3) end
    C_PartyInfo = nil
    issecretvalue = nil
    time = os.time
    date = os.date
    WowStub.target = nil
    UnitExists = function(unit) return unit == "target" and WowStub.target ~= nil end
    UnitIsDead = function(unit) return unit == "target" and WowStub.target ~= nil and WowStub.target.dead end
    ChatFontNormal = {}

    WowStub.raid = { { name = "Moi", class = "WARRIOR" } }
    WowStub.classes = { player = "WARRIOR" }
    GetNumGroupMembers = function() return #WowStub.raid end
    GetRaidRosterInfo = function(i)
        local m = WowStub.raid[i]
        if not m then return nil end
        return m.name, 0, 1, 60, m.class, m.class
    end
    GetNumSubgroupMembers = function() return 0 end
    UnitClass = function(unit)
        local class = WowStub.classes[unit]
        return class, class
    end
    RAID_CLASS_COLORS = { WARRIOR = { r = 0.78, g = 0.61, b = 0.43 }, MAGE = { r = 0.25, g = 0.78, b = 0.92 } }
    UISpecialFrames = {}
    WowStub.combat = false
    InCombatLockdown = function() return WowStub.combat end
    WowStub.settings = { registered = {}, opened = {} }
    Settings = {
        RegisterCanvasLayoutCategory = function(frame, name)
            return { frame = frame, name = name, GetID = function() return name end }
        end,
        RegisterAddOnCategory = function(category)
            table.insert(WowStub.settings.registered, category)
        end,
        OpenToCategory = function(id) table.insert(WowStub.settings.opened, id) end,
    }
    GiveMasterLoot = nil
    GetMasterLootCandidate = nil
    WowStub.now = 1000
    GetTime = function() return WowStub.now end
    WowStub.cursor = { 0, 0 }
    GetCursorPosition = function() return WowStub.cursor[1], WowStub.cursor[2] end
    WowStub.bindings = {}
    GetBindingKey = function(name) return WowStub.bindings[name] end

    WowStub.group = "raid"
    WowStub.loot = {}
    WowStub.equippable = {}
    IsInRaid = function() return WowStub.group == "raid" end
    IsInGroup = function() return WowStub.group ~= nil end
    GetNumLootItems = function() return #WowStub.loot end
    GetLootSlotLink = function(slot) return WowStub.loot[slot] and WowStub.loot[slot].link end
    GetLootSlotInfo = function(slot)
        local s = WowStub.loot[slot]
        return "icon", "name", 1, nil, s.quality, false, false, nil, true
    end
    GetLootSourceInfo = function(slot) return WowStub.loot[slot].source, 1 end
    IsEquippableItem = function(link)
        return WowStub.equippable[tonumber(link:match("item:(%d+)"))] == true
    end

    C_Timer = {
        After = function(_, fn) WowStub.timers[#WowStub.timers + 1] = fn end,
    }
    C_ChatInfo = {
        RegisterAddonMessagePrefix = function() return true end,
        SendAddonMessage = function(prefix, text, channel, target)
            WowStub.sent[#WowStub.sent + 1] = { prefix = prefix, text = text, channel = channel, target = target }
        end,
        SendChatMessage = function(text, channel)
            WowStub.chat[#WowStub.chat + 1] = { text = text, channel = channel }
        end,
    }
    DEFAULT_CHAT_FRAME = {
        AddMessage = function(_, msg) WowStub.printed[#WowStub.printed + 1] = msg end,
    }
    CreateFrame = function(frameType, _, _, template)
        local frame = WowStub.Widget({ frameType = frameType, template = template })
        WowStub.frames[#WowStub.frames + 1] = frame
        return frame
    end
    UIParent = WowStub.Widget()
    Minimap = WowStub.Widget()
    GameTooltip = WowStub.Widget()
    ItemRefTooltip = WowStub.Widget()
    WowStub.tooltipPostCalls = {}
    Enum = { TooltipDataType = { Item = 0 } }
    TooltipDataProcessor = {
        AddTooltipPostCall = function(dataType, fn)
            WowStub.tooltipPostCalls[#WowStub.tooltipPostCalls + 1] = { dataType = dataType, fn = fn }
        end,
    }
    WowStub.metadata = { Version = "@project-version@" }
    C_AddOns = {
        GetAddOnMetadata = function(_, key) return WowStub.metadata[key] end,
    }
    C_Item = {
        GetItemIconByID = function() return 134400 end,
    }
end

function WowStub.Widget(fields)
    local widget = fields or {}
    widget.events, widget.scripts, widget.shown = {}, {}, true
    function widget:RegisterEvent(event) self.events[event] = true end
    function widget:SetScript(name, fn) self.scripts[name] = fn end
    function widget:GetScript(name) return self.scripts[name] end
    function widget:SetText(text) self.text = text end
    function widget:GetText() return self.text end
    function widget:SetChecked(value) self.checked = value end
    function widget:GetChecked() return self.checked end
    widget.enabled = true
    function widget:Enable() self.enabled = true end
    function widget:Disable() self.enabled = false end
    function widget:Show() self.shown = true end
    function widget:Hide() self.shown = false end
    function widget:IsShown() return self.shown end
    widget.lines = {}
    function widget:AddLine(text) self.lines[#self.lines + 1] = text end
    function widget:HookScript(name, fn) self.scripts[name] = fn end
    function widget:CreateTexture() return WowStub.Widget() end
    function widget:CreateFontString() return WowStub.Widget() end
    return setmetatable(widget, {
        __index = function(t, key)
            if type(key) ~= "string" or not key:match("^%u") then return nil end
            local noop = function() end
            rawset(t, key, noop)
            return noop
        end,
    })
end

function WowStub.MasterLootAPI(candidates)
    WowStub.given = {}
    GetMasterLootCandidate = function(_, i) return candidates[i] end
    GiveMasterLoot = function(slot, index)
        WowStub.given[#WowStub.given + 1] = { slot = slot, index = index }
    end
end

function WowStub.HoverItem(tooltip, itemID)
    tooltip.lines = {}
    for _, call in ipairs(WowStub.tooltipPostCalls) do
        if call.dataType == Enum.TooltipDataType.Item then call.fn(tooltip, { id = itemID }) end
    end
    return tooltip.lines
end

function WowStub.RunTimers()
    local pending = WowStub.timers
    WowStub.timers = {}
    for _, fn in ipairs(pending) do fn() end
    return #pending
end

function WowStub.Fire(event, ...)
    for _, frame in ipairs(WowStub.frames) do
        if frame.events[event] and frame.scripts.OnEvent then frame.scripts.OnEvent(frame, event, ...) end
    end
end

function WowStub.FakeFLB(opts)
    opts = opts or {}
    local api = {
        version = opts.version or 9,
        UPGRADE_GAIN = 0.05,
        gains = opts.gains or {},
        loading = opts.loading or {},
        lines = opts.lines or { { spec = "fury" } },
        totals = opts.totals,
        totalsCalls = 0,
    }
    function api.GetGain(link, line)
        local id = tonumber(link:match("item:(%d+)"))
        local perLine = api.gains[id] or {}
        local loading = api.loading[id]
        if loading then api.loading[id] = loading - 1 > 0 and loading - 1 or nil end
        return perLine[line or 1], loading ~= nil
    end
    function api.GetSpecLines() return api.lines end
    function api.GetSpec() return api.lines[1].spec, "dualwield", "WARRIOR" end
    function api.GetTotals()
        api.totalsCalls = api.totalsCalls + 1
        return api.totals
    end
    function api.OnChanged(fn) api.onChanged = fn end
    return api
end
