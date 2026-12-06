-- Data layer: every enemy player the addon has met, account-wide.
-- MilkshaksonRivalsDB.enemies[key] (key = GUID, or "name-realm" when no GUID).
local _, ns = ...
local S = {}
ns.Store = S

local DEFAULTS = {
    enabled = true,        -- alerts on
    onlyPvP = true,        -- only while you are flagged for PvP
    inBattlegrounds = false, -- alerts inside battlegrounds / arenas (lots of enemies)
    sound = true,
    alertSeconds = 8,      -- how long the alert stays
    alertAgain = 5,        -- minutes before the same player alerts again
    autoRival = 3,         -- deaths by the same player that make him a rival (0 = off)
    gankLevels = 5,        -- he was this many levels above you when he killed you = gank
    maxEnemies = 3000,
    flagAlert = true,      -- warn when your own PvP flag turns on (PvE servers: you hit a guard...)
    flagIcon = true,       -- a sword on screen while you are flagged
    point = nil, winPoint = nil, locale = nil,
}
S.DEFAULTS = DEFAULTS
S.QUIET_DEFAULT = { "Booty Bay", "Gadgetzan", "Ratchet", "Everlook", "Steamwheedle Port",
    "Angra do Butim", "Vila Catraca", "Visteterna", "Porto Bondebico" }
S.QUIET_AREA_IDS = { 35, 976, 392, 2255 } -- Booty Bay, Gadgetzan, Ratchet, Everlook (AreaTable IDs)
local MAX_EVENTS = 20

local db

function S:Init()
    MilkshaksonRivalsDB = MilkshaksonRivalsDB or {}
    db = MilkshaksonRivalsDB
    db.enemies = db.enemies or {}
    db.settings = db.settings or {}
    -- towns where the guards punish PvP (goblin towns): enemies there are ignored.
    -- Subzone names as the game writes them (enUS + ptBR); /riv quiet adds or removes the current one.
    if db.settings.quietAreas == nil then
        db.settings.quietAreas = {}
        for _, n in ipairs(S.QUIET_DEFAULT) do db.settings.quietAreas[n] = true end
    end
    -- the same towns in the game's language (any client): names from the game by area ID,
    -- added once per client language (one you removed with /riv quiet stays removed)
    local loc = GetLocale and GetLocale() or "enUS"
    db.settings.quietSeeded = db.settings.quietSeeded or {}
    if not db.settings.quietSeeded[loc] and C_Map and C_Map.GetAreaInfo then
        db.settings.quietSeeded[loc] = true
        for _, id in ipairs(S.QUIET_AREA_IDS) do
            local ok, n = pcall(C_Map.GetAreaInfo, id)
            if ok and type(n) == "string" and n ~= "" then db.settings.quietAreas[n] = true end
        end
    end
    for k, v in pairs(DEFAULTS) do
        if db.settings[k] == nil then db.settings[k] = v end
    end
    return db
end

function S:DB() return db end
function S:Settings() return db.settings end

local function Key(info)
    if info.guid and info.guid ~= "" then return info.guid end
    return (info.name or "?") .. "-" .. (info.realm or "")
end
S.Key = Key

function S:Get(key) return db.enemies[key] end

-- Finds an enemy by name ("Name" or "Name-Realm"), most recently seen first.
function S:FindByName(name)
    if not name or name == "" then return nil end
    local short = name:match("^([^%-]+)") or name
    local best
    for _, e in pairs(db.enemies) do
        if e.name == short or (e.name .. "-" .. (e.realm or "")) == name then
            if not best or (e.last or 0) > (best.last or 0) then best = e end
        end
    end
    return best
end

local function AddEvent(e, ev)
    e.events = e.events or {}
    e.events[#e.events + 1] = ev
    while #e.events > MAX_EVENTS do table.remove(e.events, 1) end
end

-- info = { guid, name, realm, class, race, level, guild, zone, mapID, myLevel }
-- Returns the record and true when this is the first time ever.
function S:Seen(info)
    local key = Key(info)
    local e = db.enemies[key]
    local new = false
    if not e then
        e = { key = key, first = time(), seen = 0, kills = 0, deaths = 0, ganks = 0 }
        db.enemies[key] = e
        new = true
        AddEvent(e, { t = time(), k = "first", his = info.level, my = info.myLevel, zone = info.zone })
    end
    e.guid = info.guid or e.guid
    e.name, e.realm = info.name or e.name, info.realm or e.realm
    e.class, e.race = info.class or e.class, info.race or e.race
    if info.level and info.level ~= 0 then e.level = info.level end
    if info.guild then e.guild = info.guild end
    e.zone, e.mapID = info.zone or e.zone, info.mapID or e.mapID
    e.last = time()
    e.seen = (e.seen or 0) + 1
    -- trimming walks the whole list: once per 25 new enemies, not on each (busy PvP areas)
    if new then
        S.newSincePrune = (S.newSincePrune or 0) + 1
        if S.newSincePrune >= 25 then S.newSincePrune = 0; S:Prune() end
    end
    return e, new
end

-- He killed me. gank = he was far above my level (or skull).
function S:Death(e, myLevel, zone, how)
    local s = db.settings
    e.deaths = (e.deaths or 0) + 1
    local his = e.level
    local gank = his and myLevel and ((his == -1) or (his - myLevel >= (s.gankLevels or 5)))
    if gank then e.ganks = (e.ganks or 0) + 1 end
    AddEvent(e, { t = time(), k = gank and "gank" or "death", his = his, my = myLevel, zone = zone, how = how })
    local auto = false
    if (s.autoRival or 0) > 0 and not e.rival and e.deaths >= s.autoRival then
        e.rival, e.auto = true, true
        auto = true
    end
    return gank, auto
end

-- I killed him.
function S:Kill(e, myLevel, zone, how)
    e.kills = (e.kills or 0) + 1
    AddEvent(e, { t = time(), k = "kill", his = e.level, my = myLevel, zone = zone, how = how })
end

function S:SetRival(e, v)
    e.rival = v and true or nil
    e.auto = nil
end

function S:SetNote(e, note)
    note = note and note:gsub("^%s+", ""):gsub("%s+$", "") or ""
    e.note = note ~= "" and note or nil
end

function S:Delete(key) db.enemies[key] = nil end

-- Oldest non-rival, never-fought players go first when over the limit.
function S:Prune()
    local list = {}
    for k, e in pairs(db.enemies) do
        if not e.rival and (e.kills or 0) == 0 and (e.deaths or 0) == 0 and not e.note then
            list[#list + 1] = { k = k, t = e.last or 0 }
        end
    end
    local n = 0
    for _ in pairs(db.enemies) do n = n + 1 end
    local over = n - (db.settings.maxEnemies or 3000)
    if over <= 0 then return 0 end
    table.sort(list, function(a, b) return a.t < b.t end)
    for i = 1, math.min(over, #list) do db.enemies[list[i].k] = nil end
    return math.min(over, #list)
end

-- filter: "rivals" | "recent" (last 24 h) | "all"; search: text in name/guild/zone/note
function S:List(filter, search)
    local out, now = {}, time()
    search = (search or ""):lower()
    for _, e in pairs(db.enemies) do
        local ok = filter == "all" or (filter == "rivals" and e.rival) or (filter == "recent" and now - (e.last or 0) < 86400)
        if ok and search ~= "" then
            local hay = ((e.name or "") .. " " .. (e.guild or "") .. " " .. (e.zone or "") .. " " .. (e.note or "")):lower()
            ok = hay:find(search, 1, true) ~= nil
        end
        if ok then out[#out + 1] = e end
    end
    table.sort(out, function(a, b)
        if (a.rival and 1 or 0) ~= (b.rival and 1 or 0) then return a.rival and true or false end
        return (a.last or 0) > (b.last or 0)
    end)
    return out
end
