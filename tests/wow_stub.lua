WowStub = {}

function WowStub.Reset()
    WowStub.sent = {}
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
        return WowStub.units and WowStub.units[unit]
    end
    UnitIsGroupLeader = function(name) return WowStub.leaders[name] end
    GetLootMethod = function() return unpack(WowStub.lootMethod, 1, 3) end
    Ambiguate = function(name) return (name:gsub("%-.*$", "")) end
    time = os.time

    WowStub.group = "raid"
    WowStub.loot = {}
    WowStub.equippable = {}
    IsInRaid = function() return WowStub.group == "raid" end
    IsInGroup = function() return WowStub.group ~= nil end
    GetNumLootItems = function() return #WowStub.loot end
    GetLootSlotLink = function(slot) return WowStub.loot[slot].link end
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
    }
    DEFAULT_CHAT_FRAME = {
        AddMessage = function(_, msg) WowStub.printed[#WowStub.printed + 1] = msg end,
    }
    CreateFrame = function()
        local frame = { events = {} }
        function frame:RegisterEvent(event) self.events[event] = true end
        function frame:SetScript(_, fn) self.onEvent = fn end
        WowStub.frames[#WowStub.frames + 1] = frame
        return frame
    end
end

function WowStub.RunTimers()
    local pending = WowStub.timers
    WowStub.timers = {}
    for _, fn in ipairs(pending) do fn() end
    return #pending
end

function WowStub.Fire(event, ...)
    for _, frame in ipairs(WowStub.frames) do
        if frame.events[event] and frame.onEvent then frame.onEvent(frame, event, ...) end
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
