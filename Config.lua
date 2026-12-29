local _, ns = ...

local Config = {}
ns.Config = Config

Config.DEFAULTS = {
    minQuality = 4,
    popupOnlyUpgrades = true,
    popupTimeout = 60,
    equityMalus = 0,
    rankingVisibleToRaid = false,
    minimapButton = true,
    minimapAngle = 225,
}

function Config.Init(db)
    if type(db) ~= "table" then db = {} end
    db.options = db.options or {}
    db.history = db.history or {}
    for key, value in pairs(Config.DEFAULTS) do
        if db.options[key] == nil then db.options[key] = value end
    end
    Config.db = db
    return db
end

function Config.Get(key)
    local db = Config.db
    if db and db.options[key] ~= nil then return db.options[key] end
    return Config.DEFAULTS[key]
end

function Config.Set(key, value)
    if Config.DEFAULTS[key] == nil then return false end
    if not Config.db then Config.Init(nil) end
    Config.db.options[key] = value
    return true
end
