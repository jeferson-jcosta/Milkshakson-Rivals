-- The alert (like a rare-mob alert): class icon, name, level against yours,
-- guild, your record against him and a RIVAL badge. Movable; rival on/off and
-- close buttons. Clicking it targets the player: a separate secure button laid
-- over the alert (the alert itself stays a normal frame, so it can still show
-- and hide in combat). Secure buttons can't be changed in combat, so the click
-- targets only out of combat; in combat the button hides itself.
local _, ns = ...
local L = ns.L
local A = {}
ns.Alert = A

local W, H = 330, 74
local frame, shownKey, hideAt
local tb                       -- secure "click to target" button over the alert
local lastAlert = {}          -- key -> time() of the last alert

local CLASS_TEX = "Interface\\TargetingFrame\\UI-Classes-Circles"

local function ClassColor(class)
    local c = class and (C_ClassColor and C_ClassColor.GetClassColor and C_ClassColor.GetClassColor(class)
        or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]))
    if c and c.r then return c.r, c.g, c.b end
    return 1, 0.3, 0.3
end
A.ClassColor = ClassColor

-- level text, coloured by the difference to mine
function A.LevelText(his, my)
    if not his then return "?" end
    if his == -1 then return "|cffff2020??|r" end
    local d = my and (his - my) or 0
    local col = d >= 5 and "ff2020" or d >= 3 and "ff8040" or d >= -2 and "ffff00" or d >= -8 and "40c040" or "a0a0a0"
    return "|cff" .. col .. his .. "|r"
end

function A.Record(e)
    return L.RECORD:format(e.kills or 0, e.deaths or 0, e.ganks or 0)
end

local function Place()
    local s = ns.Store:Settings()
    frame:ClearAllPoints()
    if s.point then
        frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", s.point[1], s.point[2])
    else
        frame:SetPoint("TOP", UIParent, "TOP", 0, -140)
    end
end

local function Build()
    frame = CreateFrame("Frame", "MilkshaksonRivalsAlert", UIParent, "BackdropTemplate")
    frame:SetSize(W, H)
    frame:SetFrameStrata("HIGH")
    frame:SetClampedToScreen(true)
    if frame.SetBackdrop then
        frame:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
            insets = { left = 3, right = 3, top = 3, bottom = 3 } })
        frame:SetBackdropColor(0.15, 0, 0, 0.9)
        frame:SetBackdropBorderColor(1, 0.2, 0.2, 1)
    end
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local s = self:GetEffectiveScale() / UIParent:GetEffectiveScale()
        local l, t = self:GetLeft(), self:GetTop()
        if l and t then ns.Store:Settings().point = { l * s, t * s } end
        Place()
        local e = shownKey and ns.Store:Get(shownKey)
        if e then A.TargetOn(e) end
    end)
    frame.icon = frame:CreateTexture(nil, "ARTWORK")
    frame.icon:SetSize(44, 44)
    frame.icon:SetPoint("LEFT", 12, 0)
    frame.name = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    frame.name:SetPoint("TOPLEFT", frame.icon, "TOPRIGHT", 10, 2)
    frame.name:SetPoint("RIGHT", -56, 0)
    frame.name:SetJustifyH("LEFT")
    frame.sub = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.sub:SetPoint("TOPLEFT", frame.name, "BOTTOMLEFT", 0, -3)
    frame.sub:SetPoint("RIGHT", -12, 0)
    frame.sub:SetJustifyH("LEFT")
    frame.rec = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.rec:SetPoint("TOPLEFT", frame.sub, "BOTTOMLEFT", 0, -3)
    frame.rec:SetPoint("RIGHT", -12, 0)
    frame.rec:SetJustifyH("LEFT")
    frame.close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    frame.close:SetPoint("TOPRIGHT", 0, 0)
    frame.close:SetScript("OnClick", function() frame:Hide() end)
    frame.star = CreateFrame("Button", "MilkshaksonRivalsAlertRival", frame, "UIPanelButtonTemplate")
    frame.star:SetSize(56, 18)
    frame.star:SetPoint("BOTTOMRIGHT", -8, 8)
    frame.star:SetScript("OnClick", function()
        local e = shownKey and ns.Store:Get(shownKey)
        if not e then return end
        ns.Store:SetRival(e, not e.rival)
        A:Fill(e)
        if ns.Refresh then ns.Refresh() end
    end)
    frame:SetScript("OnUpdate", function(self)
        if hideAt and GetTime() > hideAt and not self:IsMouseOver() and not (tb and tb:IsShown() and tb:IsMouseOver()) then
            self:Hide()
        end
    end)
    frame:SetScript("OnHide", function() A.TargetOff() end)
    frame:Hide()
    Place()
end

-- Secure target button: only touched out of combat.
local function InCombat() return InCombatLockdown and InCombatLockdown() end

local function BuildTarget()
    tb = CreateFrame("Button", "MilkshaksonRivalsAlertTarget", UIParent, "SecureActionButtonTemplate")
    tb:SetFrameStrata("HIGH")
    tb:RegisterForClicks("AnyUp", "AnyDown")
    tb:SetAttribute("type", "macro")
    tb:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText(L.CLICK_TARGET, 1, 1, 1)
        GameTooltip:Show()
    end)
    tb:SetScript("OnLeave", function() GameTooltip:Hide() end)
    tb:Hide()
end

local function TargetOn(e)
    if InCombat() or not frame then return false end
    if not tb then BuildTarget() end
    local who = e.name and (e.realm and (e.name .. "-" .. e.realm) or e.name)
    if not who or e.key == "test" then
        tb:SetAttribute("macrotext", nil)
        if UnregisterStateDriver then UnregisterStateDriver(tb, "visibility") end
        tb:Hide()
        return false
    end
    tb:SetAttribute("macrotext", "/targetexact " .. who)
    -- over the icon and the text, not over the buttons (the right side stays draggable)
    local l, t = frame:GetLeft(), frame:GetTop()
    if not (l and t) then return false end
    tb:ClearAllPoints()
    tb:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l + 6, t - 6)
    tb:SetSize(W - 76, H - 12)
    tb:SetFrameLevel(frame:GetFrameLevel() + 10)
    tb:Show()
    -- the game hides it by itself while you are in combat
    if RegisterStateDriver then RegisterStateDriver(tb, "visibility", "[combat] hide; show") end
    return true
end
A.TargetOn = TargetOn

local function TargetOff()
    if not tb or InCombat() then return end
    if UnregisterStateDriver then UnregisterStateDriver(tb, "visibility") end
    tb:SetAttribute("macrotext", nil)
    tb:Hide()
end
A.TargetOff = TargetOff

function A:TargetButton() return tb end

-- After combat: the state driver would show the button again; keep it only with the alert.
function A:OnRegenEnabled()
    if frame and frame:IsShown() and shownKey then
        local e = ns.Store:Get(shownKey)
        if e then TargetOn(e) return end
    end
    TargetOff()
end

function A:Fill(e)
    if not frame then Build() end
    shownKey = e.key
    local my = ns.Detect.Safe(UnitLevel, "player")
    local coords = e.class and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[e.class]
    if coords then
        frame.icon:SetTexture(CLASS_TEX)
        frame.icon:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
    else
        frame.icon:SetTexture("Interface\\Icons\\Ability_DualWield")
        frame.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end
    local r, g, b = ClassColor(e.class)
    frame.name:SetText((e.rival and ("|cffff2020" .. L.RIVAL_BADGE .. "|r ") or "") .. (e.name or "?")
        .. (InCombat() and "" or ("  |cff909090" .. L.CLICK_HINT .. "|r")))
    frame.name:SetTextColor(r, g, b)
    local guild = e.guild and ("  <" .. e.guild .. ">") or ""
    frame.sub:SetText(L.ALERT_SUB:format(A.LevelText(e.level, my), my or "?", e.race or "") .. guild)
    frame.rec:SetText(A.Record(e) .. ((e.note and ("  |cffaaaaaa" .. e.note .. "|r")) or ""))
    frame.star:SetText(e.rival and L.UNRIVAL or L.MAKE_RIVAL)
end

-- Shows the alert unless this player alerted recently.
function A:Maybe(e, new)
    local s = ns.Store:Settings()
    local now = time()
    if lastAlert[e.key] and now - lastAlert[e.key] < (s.alertAgain or 5) * 60 then return false end
    lastAlert[e.key] = now
    A:Show(e)
    if ns.Say then
        local my = ns.Detect.Safe(UnitLevel, "player")
        ns.Say((e.rival and L.MSG_RIVAL or L.MSG_ENEMY):format(e.name or "?", e.level == -1 and "??" or tostring(e.level or "?"),
            tostring(my or "?"), e.zone or "", A.Record(e)))
    end
    return true
end

function A:Show(e)
    local s = ns.Store:Settings()
    A:Fill(e)
    frame:Show()
    TargetOn(e)
    hideAt = GetTime() + (s.alertSeconds or 8)
    if s.sound and PlaySound then
        local kit = e.rival and (SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959) or (SOUNDKIT and SOUNDKIT.PVP_WARNING_HORDE) or 8174
        pcall(PlaySound, kit, "Master")
    end
end

function A:Test()
    A:Show({ key = "test", name = L.TEST_NAME, level = (ns.Detect.Safe(UnitLevel, "player") or 10) + 3,
        class = "ROGUE", race = "Human", guild = "Test Guild", kills = 1, deaths = 3, ganks = 2, rival = true })
end

function A:Frame() return frame end
function A:ResetPosition()
    ns.Store:Settings().point = nil
    if frame then Place() end
end
