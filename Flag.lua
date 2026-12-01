-- Your own PvP flag (PvE servers: you hit an enemy guard or player and the
-- game flags you): a loud warning when it turns on, a sword on screen while it
-- lasts, with the time left when the game gives it (GetPVPTimer).
local _, ns = ...
local L = ns.L
local F = {}
ns.Flag = F

local Safe = function(fn, ...) return ns.Detect.Safe(fn, ...) end
local sword, wasOn

local function Settings() return ns.Store:Settings() end

local function InBattle()
    local _, kind = Safe(IsInInstance)
    return kind == "pvp" or kind == "arena"
end

function F:IsOn() return Safe(UnitIsPVP, "player") == true end

local function Build()
    sword = CreateFrame("Button", "MilkshaksonRivalsFlag", UIParent)
    sword:SetSize(40, 40)
    sword:SetFrameStrata("HIGH")
    sword:SetClampedToScreen(true)
    sword:SetMovable(true)
    sword:RegisterForDrag("LeftButton")
    sword:SetScript("OnDragStart", function(self) self:StartMoving() end)
    sword:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local l, t = self:GetLeft(), self:GetTop()
        if l and t then Settings().flagPoint = { l, t } end
    end)
    sword.icon = sword:CreateTexture(nil, "ARTWORK")
    sword.icon:SetAllPoints()
    sword.icon:SetTexture("Interface\\Icons\\INV_Sword_04")
    sword.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    sword.glow = sword:CreateTexture(nil, "BACKGROUND")
    sword.glow:SetPoint("TOPLEFT", -3, 3)
    sword.glow:SetPoint("BOTTOMRIGHT", 3, -3)
    sword.glow:SetColorTexture(0.9, 0.1, 0.1, 0.9)
    sword.time = sword:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    sword.time:SetPoint("TOP", sword, "BOTTOM", 0, -2)
    sword:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText(L.FLAG_TITLE, 1, 0.2, 0.2)
        GameTooltip:AddLine(L.FLAG_TIP, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    sword:SetScript("OnLeave", function() GameTooltip:Hide() end)
    sword:SetScript("OnClick", function() ns:Toggle(true) end)
    sword:Hide()
end

function F:Place()
    if not sword then return end
    sword:ClearAllPoints()
    local p = Settings().flagPoint
    if p then sword:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", p[1], p[2])
    else sword:SetPoint("TOP", UIParent, "TOP", 0, -120) end
end

-- the time left on the flag (GetPVPTimer: milliseconds; 300000+ = it does not run out)
local function TimeLeft()
    local ms = Safe(GetPVPTimer)
    if type(ms) ~= "number" or ms <= 0 or ms >= 300000 then return nil end
    local s = math.floor(ms / 1000)
    return ("%d:%02d"):format(math.floor(s / 60), s % 60)
end

function F:Update()
    if not sword then Build(); F:Place() end
    local s = Settings()
    local on = F:IsOn() and not InBattle()
    if on and not wasOn and wasOn ~= nil and s.flagAlert then
        -- turned on: the raid warning in the middle of the screen, a sound and a chat line
        if RaidNotice_AddMessage and RaidWarningFrame then
            pcall(RaidNotice_AddMessage, RaidWarningFrame, L.FLAG_ON, ChatTypeInfo and ChatTypeInfo.RAID_WARNING or { r = 1, g = 0.3, b = 0.1 })
        end
        if s.sound and PlaySound then pcall(PlaySound, (SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959) end
        if ns.Say then ns.Say(L.FLAG_ON) end
    elseif not on and wasOn and s.flagAlert and ns.Say then
        ns.Say(L.FLAG_OFF)
    end
    wasOn = on
    sword:SetShown(on and s.flagIcon and true or false)
    sword.time:SetText(on and TimeLeft() or "")
end

local EVENTS = { PLAYER_ENTERING_WORLD = true, PLAYER_FLAGS_CHANGED = true, UNIT_FACTION = true, ZONE_CHANGED_NEW_AREA = true }
local ev = CreateFrame("Frame")
for e in pairs(EVENTS) do pcall(ev.RegisterEvent, ev, e) end
ev:SetScript("OnEvent", function(_, event, unit)
    if not EVENTS[event] or not ns.Store:DB() then return end
    if (event == "PLAYER_FLAGS_CHANGED" or event == "UNIT_FACTION") and unit and unit ~= "player" then return end
    F:Update()
end)

-- the time left under the sword, once a second (only while shown)
function F:Tick()
    if sword and sword:IsShown() then sword.time:SetText(TimeLeft() or "") end
end
