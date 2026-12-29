local _, ns = ...

local Comm = {}
ns.Comm = Comm

Comm.SEP = "^"
Comm.NIL = "-"
Comm.MAX_LEN = 255

local handlers = {}

local function split(text, sep)
    local out, start = {}, 1
    while true do
        local i = text:find(sep, start, true)
        if not i then
            out[#out + 1] = text:sub(start)
            return out
        end
        out[#out + 1] = text:sub(start, i - 1)
        start = i + #sep
    end
end

function Comm.Encode(value)
    if value == nil then return Comm.NIL end
    if type(value) == "number" then
        if value == math.floor(value) then return string.format("%d", value) end
        return (string.format("%.4f", value):gsub("0+$", ""))
    end
    local s = tostring(value)
    if s:find(Comm.SEP, 1, true) then error("field contains separator: " .. s, 2) end
    return s
end

function Comm.Decode(field)
    if field == nil or field == Comm.NIL then return nil end
    return field
end

function Comm.DecodeNumber(field)
    return tonumber(Comm.Decode(field))
end

function Comm.Serialize(msgType, ...)
    local parts = { msgType }
    for i = 1, select("#", ...) do
        parts[#parts + 1] = Comm.Encode((select(i, ...)))
    end
    local text = table.concat(parts, Comm.SEP)
    if #text > Comm.MAX_LEN then error("message too long: " .. #text .. " bytes", 2) end
    return text
end

function Comm.Deserialize(text)
    local parts = split(text, Comm.SEP)
    local msgType = table.remove(parts, 1)
    return msgType, parts
end

function Comm.PackLoot(sid, itemStrings)
    local head = "LOOT" .. Comm.SEP .. Comm.Encode(sid)
    local messages, current = {}, head
    for _, itemString in ipairs(itemStrings) do
        local field = Comm.SEP .. Comm.Encode(itemString)
        if #head + #field > Comm.MAX_LEN then error("item string too long: " .. itemString, 2) end
        if #current + #field > Comm.MAX_LEN then
            messages[#messages + 1] = current
            current = head
        end
        current = current .. field
    end
    if current ~= head then messages[#messages + 1] = current end
    return messages
end

function Comm.EncodeScore(sid, itemID, result)
    return Comm.Serialize("SCORE", sid, itemID, result.gainMain, result.gainOff, result.spec, result.pctBis)
end

function Comm.DecodeScore(fields)
    return Comm.Decode(fields[1]), Comm.DecodeNumber(fields[2]), {
        gainMain = Comm.DecodeNumber(fields[3]),
        gainOff = Comm.DecodeNumber(fields[4]),
        spec = Comm.Decode(fields[5]),
        pctBis = Comm.DecodeNumber(fields[6]),
    }
end

function Comm.On(msgType, handler)
    handlers[msgType] = handler
end

function Comm.Dispatch(text, channel, sender)
    local msgType, fields = Comm.Deserialize(text)
    local handler = handlers[msgType]
    if not handler then return false end
    handler(sender, fields, channel)
    return true
end

function Comm.Send(channel, target, msgType, ...)
    C_ChatInfo.SendAddonMessage(ns.PREFIX, Comm.Serialize(msgType, ...), channel, target)
end

function Comm.SendRaw(channel, target, text)
    C_ChatInfo.SendAddonMessage(ns.PREFIX, text, channel, target)
end
