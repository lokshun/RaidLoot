local _, ns = ...

local Session = {}
Session.__index = Session
ns.Session = Session

Session.CHOICES = { need = true, off = true, pass = true }

local counter = 0

function Session.NewId(now)
    counter = counter + 1
    return string.format("%d-%d", now, counter)
end

function Session.ItemID(itemString)
    return tonumber(itemString and itemString:match("item:(%d+)"))
end

function Session.New(sid, masterLooter)
    return setmetatable({ id = sid, ml = masterLooter, items = {}, order = {} }, Session)
end

function Session:AddItem(itemString)
    local itemID = Session.ItemID(itemString)
    if not itemID then return nil end
    local item = self.items[itemID]
    if item then
        item.count = item.count + 1
    else
        self.items[itemID] = { itemID = itemID, itemString = itemString, count = 1, entries = {} }
        self.order[#self.order + 1] = itemID
    end
    return itemID
end

local function getEntry(self, itemID, player)
    local item = self.items[itemID]
    if not item then return nil end
    local entry = item.entries[player]
    if not entry then
        entry = { player = player }
        item.entries[player] = entry
    end
    return entry
end

function Session:SetScore(itemID, player, data)
    local entry = getEntry(self, itemID, player)
    if not entry then return false end
    entry.gainMain = data.gainMain
    entry.gainOff = data.gainOff
    entry.spec = data.spec
    entry.pctBis = data.pctBis
    entry.scored = true
    if Session.onChange then Session.onChange(self) end
    return true
end

function Session:SetChoice(itemID, player, choice)
    if not Session.CHOICES[choice] then return false end
    local entry = getEntry(self, itemID, player)
    if not entry then return false end
    entry.choice = choice
    if Session.onChange then Session.onChange(self) end
    return true
end

function Session:MarkNoAddon(player)
    for _, itemID in ipairs(self.order) do
        getEntry(self, itemID, player).noaddon = true
    end
end

function Session:Entries(itemID)
    local item = self.items[itemID]
    local list = {}
    if not item then return list end
    for _, entry in pairs(item.entries) do
        list[#list + 1] = entry
    end
    return list
end
