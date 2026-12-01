-- Detection, from the game API only:
--   * enemy-faction players on nameplates, target, mouseover and focus;
--   * who killed you: there is no combat log for addons on Forever, so the
--     killer is the enemy player that was targeting you in the last seconds
--     before PLAYER_DEAD (from the nameplates / target);
--   * who you killed: the game's honorable-kill message (CHAT_MSG_COMBAT_HONOR_GAIN).
-- The Midnight/Forever client can hide values ("secret values"): those are skipped.
local _, ns = ...
local D = {}
ns.Detect = D

local THREAT_WINDOW = 8     -- seconds: who was on you before you died
local issecret = issecretvalue or function() return false end

local function Safe(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, v, v2 = pcall(fn, ...)
    if not ok or v == nil or issecret(v) then return nil end
    if v2 ~= nil and issecret(v2) then v2 = nil end
    return v, v2
end
D.Safe = Safe

local threat = {}           -- key -> { at = GetTime(), level = n }

local function MyLevel() return Safe(UnitLevel, "player") end
local function Zone() return Safe(GetRealZoneText) end
local function MapID() return C_Map and Safe(C_Map.GetBestMapForUnit, "player") or nil end

local function IsEnemyPlayer(unit)
    if not Safe(UnitExists, unit) or not Safe(UnitIsPlayer, unit) then return false end
    if Safe(UnitIsUnit, unit, "player") then return false end
    local mine, theirs = Safe(UnitFactionGroup, "player"), Safe(UnitFactionGroup, unit)
    if mine and theirs and theirs ~= "Neutral" then return mine ~= theirs end
    return Safe(UnitIsEnemy, "player", unit) == true
end
D.IsEnemyPlayer = IsEnemyPlayer

function D:Info(unit)
    local name, realm = Safe(UnitName, unit)
    if not name or name == "" or name == UNKNOWNOBJECT then return nil end
    local _, class = Safe(UnitClass, unit)
    local guild = Safe(GetGuildInfo, unit)
    return {
        guid = Safe(UnitGUID, unit), name = name, realm = (realm and realm ~= "") and realm or nil,
        class = class, race = Safe(UnitRace, unit), level = Safe(UnitLevel, unit), guild = guild,
        zone = Zone(), mapID = MapID(), myLevel = MyLevel(),
    }
end

-- Is the alert allowed now (PvP flag, battlegrounds)?
function D:Active()
    local s = ns.Store:Settings()
    if not s.enabled then return false end
    local _, kind = Safe(IsInInstance)
    if (kind == "pvp" or kind == "arena") and not s.inBattlegrounds then return false end
    if s.onlyPvP and not Safe(UnitIsPVP, "player") and kind ~= "pvp" and kind ~= "arena" then return false end
    return true
end

-- Where PvP is punished by the guards (goblin towns) or forbidden (sanctuary):
-- enemies there are ignored. The game gives the subzone name and the zone's PvP type.
function D:Quiet()
    local pvpType = Safe(GetZonePVPInfo)
    if pvpType == "sanctuary" then return true end
    local list = ns.Store:Settings().quietAreas or {}
    local sub = Safe(GetSubZoneText)
    if sub and sub ~= "" and list[sub] then return true end
    local mini = Safe(GetMinimapZoneText)
    if mini and mini ~= "" and list[mini] then return true end
    return false
end

-- The current area's name for the quiet list (the subzone, else the zone).
function D:AreaName()
    local sub = Safe(GetSubZoneText)
    if sub and sub ~= "" then return sub end
    return Safe(GetMinimapZoneText) or Zone()
end

function D:Check(unit)
    if not IsEnemyPlayer(unit) then return end
    if D:Quiet() then return end
    local info = D:Info(unit)
    if not info then return end
    local e, new = ns.Store:Seen(info)
    -- on me right now? (for the death guess)
    if Safe(UnitIsUnit, unit .. "target", "player") then
        threat[e.key] = { at = GetTime(), level = info.level }
    end
    if D:Active() and ns.Alert then ns.Alert:Maybe(e, new) end
    return e
end

-- Every half second: which enemy players are on me (for the death guess). No saving.
-- Enemies you were fighting (your target while in combat, or on you): when one
-- of them is seen dead, it is your kill (the honor message does not always come:
-- grey levels, diminishing returns, or a format this client writes differently).
local fight = {}            -- key -> { at = GetTime(), alive = bool }
local recentKill = {}       -- key -> GetTime() (one kill counted once, from either source)
local FIGHT_WINDOW = 15

function D:Track(unit)
    if not IsEnemyPlayer(unit) then return end
    local name, realm = Safe(UnitName, unit)
    if not name then return end
    local key = ns.Store.Key({ guid = Safe(UnitGUID, unit), name = name, realm = (realm and realm ~= "") and realm or nil })
    local now = GetTime()
    local onMe = Safe(UnitIsUnit, unit .. "target", "player")
    if onMe then threat[key] = { at = now, level = Safe(UnitLevel, unit) } end
    local dead = Safe(UnitIsDeadOrGhost, unit) == true
    local f = fight[key]
    if not dead then
        local mine = Safe(UnitIsUnit, "target", unit) and Safe(UnitAffectingCombat, "player")
        if onMe or mine then fight[key] = { at = now, alive = true }
        elseif f then f.alive = true end
    elseif f and f.alive and now - f.at <= FIGHT_WINDOW then
        f.alive = false
        local e = ns.Store:Get(key) or D:Check(unit)
        if e and D:CountKill(e, "seen") and ns.OnKill then ns.OnKill(e) end
    end
end

-- Counts a kill unless the same one was just counted (honor message + seen dead).
function D:CountKill(e, how)
    local now = GetTime()
    if recentKill[e.key] and now - recentKill[e.key] < 60 then return false end
    recentKill[e.key] = now
    ns.Store:Kill(e, MyLevel(), Zone(), how)
    return true
end

function D:ScanPlates()
    if D:Quiet() then return end
    if C_NamePlate and C_NamePlate.GetNamePlates then
        for _, plate in ipairs(Safe(C_NamePlate.GetNamePlates) or {}) do
            local unit = plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
            if unit then D:Track(unit) end
        end
    end
    D:Track("target")
    D:Track("focus")
end

-- Death: the most recent enemy player that was on me.
function D:OnDeath()
    local now, bestKey, bestAt = GetTime(), nil, -math.huge
    for key, t in pairs(threat) do
        if now - t.at <= THREAT_WINDOW and t.at > bestAt then bestKey, bestAt = key, t.at end
    end
    wipe(threat)
    if not bestKey then return nil end
    local e = ns.Store:Get(bestKey)
    if not e then return nil end
    local gank, auto = ns.Store:Death(e, MyLevel(), Zone(), "targeting")
    return e, gank, auto
end

-- "Name dies, honorable kill Rank: X (N Honor Points)" -> Name
local function Pattern(fmt)
    if type(fmt) ~= "string" then return nil end
    local p = fmt:gsub("%%%d?%$?s", "\1"):gsub("%%%d?%$?d", "\2")
    p = p:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
    p = p:gsub("\1", "(.-)"):gsub("\2", "%%d+")
    return "^" .. p .. "$"
end
D.Pattern = Pattern

function D:KillName(msg)
    if type(msg) ~= "string" or issecret(msg) then return nil end
    for _, g in ipairs({ "COMBATLOG_HONORGAIN", "COMBATLOG_HONORGAIN_NO_RANK", "COMBATLOG_HONORGAIN_EXHAUSTION1" }) do
        local p = Pattern(_G[g])
        if p then
            local name = msg:match(p)
            if name then return name end
        end
    end
end

function D:OnHonor(msg)
    -- the last raw messages are kept (diagnostics: the format on this client)
    local s = ns.Store:Settings()
    if type(msg) == "string" and not issecret(msg) then
        s.honorLog = s.honorLog or {}
        table.insert(s.honorLog, 1, msg)
        for i = #s.honorLog, 11, -1 do s.honorLog[i] = nil end
    end
    local name = D:KillName(msg)
    if not name then return nil end
    name = name:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    local e = ns.Store:FindByName(name)
    if not e then
        e = ns.Store:Seen({ name = name:match("^([^%-]+)") or name, zone = Zone(), mapID = MapID(), myLevel = MyLevel() })
    end
    if not D:CountKill(e, "honor") then return nil end
    return e
end

function D:ThreatFor(key) return threat[key] end

---------------------------------------------------------------------------
-- /riv probe: what this client gives.
---------------------------------------------------------------------------
D.PROBE = { "C_NamePlate.GetNamePlates", "UnitIsPVP", "GetPVPTimer", "GetZonePVPInfo", "GetSubZoneText", "UnitIsDeadOrGhost", "UnitFactionGroup", "UnitIsEnemy", "GetGuildInfo",
    "UnitRace", "UnitClass", "UnitLevel", "UnitGUID", "IsInInstance", "C_DeathRecap.GetRecapEvents",
    "DeathRecap_GetEvents", "GetPVPLifetimeStats", "issecretvalue" }
D.PROBE_EVENTS = { "NAME_PLATE_UNIT_ADDED", "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT", "PLAYER_DEAD",
    "CHAT_MSG_COMBAT_HONOR_GAIN", "PLAYER_PVP_KILLS_CHANGED", "UNIT_FACTION" }

function D:Probe()
    local ok, missing = {}, {}
    for _, path in ipairs(D.PROBE) do
        local v = _G
        for part in path:gmatch("[^%.]+") do v = type(v) == "table" and v[part] or nil end
        if type(v) == "function" then ok[#ok + 1] = path else missing[#missing + 1] = path end
    end
    local f = CreateFrame("Frame")
    for _, e in ipairs(D.PROBE_EVENTS) do
        if pcall(f.RegisterEvent, f, e) then ok[#ok + 1] = e else missing[#missing + 1] = e end
    end
    f:UnregisterAllEvents()
    for _, g in ipairs({ "COMBATLOG_HONORGAIN", "COMBATLOG_HONORGAIN_NO_RANK" }) do
        if type(_G[g]) == "string" then ok[#ok + 1] = g .. '="' .. _G[g] .. '"' else missing[#missing + 1] = g end
    end
    return ok, missing
end
