local _, ns = ...

local Interest = {}
ns.Interest = Interest

local pending = {}

function Interest.ShouldAsk(result, onlyUpgrades)
    if not result then return false end
    if result.gainMain == nil and result.gainOff == nil then return false end
    if onlyUpgrades then return result.upgrade == true end
    return true
end

function Interest.Consider(sid, itemID, link, result, replyTo)
    if not Interest.ShouldAsk(result, ns.Config.Get("popupOnlyUpgrades")) then return nil end
    local key = sid .. ":" .. itemID
    if pending[key] then return pending[key] end
    local request = { key = key, sid = sid, itemID = itemID, link = link, result = result, replyTo = replyTo }
    pending[key] = request
    ns.Popup.Show(request)
    C_Timer.After(ns.Config.Get("popupTimeout"), function() Interest.Expire(request) end)
    return request
end

local function close(request)
    if pending[request.key] ~= request then return false end
    pending[request.key] = nil
    ns.Popup.Hide(request)
    return true
end

function Interest.Answer(request, choice)
    if not ns.Session.CHOICES[choice] or not close(request) then return false end
    request.choice = choice
    if request.replyTo then
        ns.Comm.Send("WHISPER", request.replyTo, "CHOICE", request.sid, request.itemID, choice)
    else
        local session = ns.sessions[request.sid]
        if session then session:SetChoice(request.itemID, UnitName("player"), choice) end
    end
    return true
end

function Interest.Expire(request)
    if close(request) then request.expired = true end
end

function Interest.PendingCount()
    local count = 0
    for _ in pairs(pending) do count = count + 1 end
    return count
end
