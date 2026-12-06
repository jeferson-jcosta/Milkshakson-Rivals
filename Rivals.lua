-- Milkshakson - Rivals
-- Enemy-faction players: alert when one shows up while you are flagged for
-- PvP, and a list of everyone you met, with kills / deaths / ganks and rivals.
local ADDON, ns = ...
local L = ns.L
local Store, Detect = ns.Store, ns.Detect

local PREFIX = "|cffff4040[Rivals]|r "
local W, H = 500, 420
local ROWS, ROW_H = 12, 26

local settings
local frame, search, rows, tabs, empty, countText = nil, nil, {}, {}, nil, nil
local list, offset, filter = {}, 0, "rivals"
local rowEntry = {}

-- Messages: the chat, plus the "Milkshakson-Addons" conversation of Milkshakson-Phone (optional).
local function Say(msg)
    print(PREFIX .. msg)
    if type(MilkshaksonPhone_AddonMessage) == "function" then pcall(MilkshaksonPhone_AddonMessage, "Rivals", msg) end
end
ns.Say = Say

local function Ago(t)
    if not t then return "-" end
    local d = time() - t
    if d < 60 then return L.AGO_NOW end
    if d < 3600 then return L.AGO_MIN:format(math.floor(d / 60)) end
    if d < 86400 then return L.AGO_H:format(math.floor(d / 3600)) end
    return L.AGO_D:format(math.floor(d / 86400))
end

---------------------------------------------------------------------------
-- Small dialogs (note, delete): own frames, nothing of the game's popups.
---------------------------------------------------------------------------
local dialog
local function Dialog(text, withEdit, value, onOK)
    if not dialog then
        dialog = CreateFrame("Frame", "MilkshaksonRivalsDialog", UIParent, "BackdropTemplate")
        dialog:SetSize(320, 120)
        dialog:SetPoint("CENTER", 0, 120)
        dialog:SetFrameStrata("FULLSCREEN_DIALOG")
        dialog:EnableMouse(true)
        if dialog.SetBackdrop then
            dialog:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
                edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
                insets = { left = 3, right = 3, top = 3, bottom = 3 } })
            dialog:SetBackdropColor(0, 0, 0, 0.95)
        end
        dialog.text = dialog:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        dialog.text:SetPoint("TOPLEFT", 14, -14)
        dialog.text:SetPoint("TOPRIGHT", -14, -14)
        dialog.edit = CreateFrame("EditBox", "MilkshaksonRivalsDialogEdit", dialog, "InputBoxTemplate")
        dialog.edit:SetSize(280, 20)
        dialog.edit:SetPoint("TOP", 0, -46)
        dialog.edit:SetAutoFocus(false)
        dialog.ok = CreateFrame("Button", "MilkshaksonRivalsDialogOK", dialog, "UIPanelButtonTemplate")
        dialog.ok:SetSize(110, 22)
        dialog.ok:SetPoint("BOTTOMRIGHT", dialog, "BOTTOM", -6, 12)
        dialog.ok:SetText(OKAY or "OK")
        dialog.cancel = CreateFrame("Button", "MilkshaksonRivalsDialogCancel", dialog, "UIPanelButtonTemplate")
        dialog.cancel:SetSize(110, 22)
        dialog.cancel:SetPoint("BOTTOMLEFT", dialog, "BOTTOM", 6, 12)
        dialog.cancel:SetText(CANCEL or "Cancel")
        dialog.cancel:SetScript("OnClick", function() dialog:Hide() end)
        dialog.ok:SetScript("OnClick", function()
            local f = dialog.onOK
            dialog:Hide()
            if f then f(dialog.edit:GetText()) end
        end)
        dialog.edit:SetScript("OnEnterPressed", function() dialog.ok:Click() end)
        dialog.edit:SetScript("OnEscapePressed", function() dialog:Hide() end)
        tinsert(UISpecialFrames, "MilkshaksonRivalsDialog")
        if ns.Theme then ns.Theme:Skin(dialog, "window", 0); ns.Theme:Skin(dialog, "tree") end
    end
    dialog.text:SetText(text)
    dialog.edit:SetShown(withEdit and true or false)
    dialog.edit:SetText(value or "")
    dialog.onOK = onOK
    dialog:Show()
    if withEdit then dialog.edit:SetFocus() end
end
ns.Dialog = Dialog

---------------------------------------------------------------------------
-- List window
---------------------------------------------------------------------------
local function Tooltip(owner, e)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    local r, g, b = ns.Alert.ClassColor(e.class)
    GameTooltip:SetText((e.name or "?") .. (e.realm and ("-" .. e.realm) or ""), r, g, b)
    GameTooltip:AddLine(L.TIP_LINE:format(ns.Alert.LevelText(e.level, nil), e.race or "", e.guild and ("<" .. e.guild .. ">") or ""), 1, 1, 1)
    GameTooltip:AddLine(ns.Alert.Record(e), 1, 0.82, 0)
    GameTooltip:AddLine(L.TIP_SEEN:format(e.seen or 0, Ago(e.first), Ago(e.last), e.zone or "-"), 0.8, 0.8, 0.8)
    if e.note then GameTooltip:AddLine(e.note, 0.6, 1, 0.6, true) end
    if e.events and #e.events > 0 then
        GameTooltip:AddLine(" ")
        for i = #e.events, math.max(1, #e.events - 7), -1 do
            local ev = e.events[i]
            GameTooltip:AddDoubleLine(L["EV_" .. ev.k] or ev.k,
                L.EV_LINE:format(tostring(ev.his or "?"), tostring(ev.my or "?"), ev.zone or "", Ago(ev.t)), 1, 0.82, 0, 1, 1, 1)
        end
    end
    GameTooltip:Show()
end

local function Refresh()
    if not frame or not frame:IsShown() then return end
    list = Store:List(filter, search:GetText())
    offset = math.max(0, math.min(offset, #list - ROWS))
    for k, b in pairs(tabs) do if k == filter then b:LockHighlight() else b:UnlockHighlight() end end
    empty:SetShown(#list == 0)
    empty:SetText(filter == "rivals" and L.EMPTY_RIVALS or L.EMPTY)
    countText:SetText(L.COUNT:format(#list))
    local my = Detect.Safe(UnitLevel, "player")
    for i = 1, ROWS do
        local row, e = rows[i], list[i + offset]
        rowEntry[i] = e
        if not e then
            row:Hide()
        else
            row:Show()
            local coords = e.class and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[e.class]
            if coords then
                row.icon:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
                row.icon:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
            else
                row.icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
                row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            end
            local r, g, b = ns.Alert.ClassColor(e.class)
            row.name:SetText((e.rival and "|cffff2020*|r " or "") .. (e.name or "?") .. "  " .. ns.Alert.LevelText(e.level, my))
            row.name:SetTextColor(r, g, b)
            row.info:SetText(ns.Alert.Record(e) .. "  |cffaaaaaa" .. Ago(e.last) .. (e.guild and ("  <" .. e.guild .. ">") or "") .. "|r")
            row.star:SetText(e.rival and L.UNRIVAL or L.MAKE_RIVAL)
        end
    end
end
ns.Refresh = Refresh

local function Place()
    frame:ClearAllPoints()
    if settings.winPoint then
        frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", settings.winPoint[1], settings.winPoint[2])
    else
        frame:SetPoint("CENTER")
    end
end

local function Build()
    frame = CreateFrame("Frame", "MilkshaksonRivalsFrame", UIParent, "BackdropTemplate")
    frame:SetSize(W, H)
    frame:SetFrameStrata("MEDIUM")
    frame:SetClampedToScreen(true)
    if frame.SetBackdrop then
        frame:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
            insets = { left = 3, right = 3, top = 3, bottom = 3 } })
        frame:SetBackdropColor(0, 0, 0, 0.88)
    end
    frame:SetMovable(true)
    if MilkshaksonUI and MilkshaksonUI.Fit then MilkshaksonUI:Fit(frame) end
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local s = self:GetEffectiveScale() / UIParent:GetEffectiveScale()
        local l, t = self:GetLeft(), self:GetTop()
        if l and t then settings.winPoint = { l * s, t * s } end
        Place()
    end)
    frame:SetScript("OnShow", Refresh)
    tinsert(UISpecialFrames, "MilkshaksonRivalsFrame")
    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", 12, -10)
    title:SetText(L.TITLE)
    if ns.Theme then ns.Theme:Skin(title, "title") end
    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 0, 0)
    -- title bar: [title] ... [theme] [gear] [x], centered on the close button
    local opt = CreateFrame("Button", "MilkshaksonRivalsOptionsButton", frame)
    opt:SetSize(20, 20)
    opt:SetPoint("RIGHT", close, "LEFT", -2, 0)
    opt:SetNormalTexture("Interface\\Buttons\\UI-OptionsButton")
    opt:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    opt:SetScript("OnClick", function() ns:OpenOptions() end)
    opt:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText(L.OPTIONS, 1, 1, 1); GameTooltip:Show() end)
    opt:SetScript("OnLeave", function() GameTooltip:Hide() end)
    if ns.Theme then
        local theme = ns.Theme:Switch(frame)
        theme:SetPoint("RIGHT", opt, "LEFT", -6, 0)
        frame.theme = theme
    end
    local function Tab(key, label, x)
        local b = CreateFrame("Button", "MilkshaksonRivalsTab" .. key, frame, "UIPanelButtonTemplate")
        b:SetSize(110, 22)
        b:SetPoint("TOPLEFT", x, -32)
        b:SetText(label)
        b:SetScript("OnClick", function() filter = key; offset = 0; Refresh() end)
        tabs[key] = b
    end
    Tab("rivals", L.TAB_RIVALS, 10)
    Tab("recent", L.TAB_RECENT, 124)
    Tab("all", L.TAB_ALL, 238)
    search = CreateFrame("EditBox", "MilkshaksonRivalsSearch", frame, "InputBoxTemplate")
    search:SetSize(130, 20)
    search:SetPoint("TOPRIGHT", -16, -33)
    search:SetAutoFocus(false)
    search:SetScript("OnTextChanged", function() offset = 0; Refresh() end)
    search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    countText = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    countText:SetPoint("BOTTOMLEFT", 12, 10)
    empty = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    empty:SetPoint("TOPLEFT", 14, -68)
    empty:SetPoint("RIGHT", -14, 0)
    empty:SetJustifyH("LEFT")
    for i = 1, ROWS do
        local row = CreateFrame("Frame", nil, frame)
        row:SetSize(W - 20, ROW_H)
        row:SetPoint("TOPLEFT", 10, -62 - (i - 1) * ROW_H)
        row:EnableMouse(true)
        row:SetScript("OnEnter", function(self) if rowEntry[i] then Tooltip(self, rowEntry[i]) end end)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(22, 22)
        row.icon:SetPoint("LEFT", 0, 0)
        row.name = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        row.name:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 6, 1)
        row.name:SetPoint("RIGHT", -170, 0)
        row.name:SetJustifyH("LEFT")
        row.info = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.info:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -1)
        row.info:SetPoint("RIGHT", -170, 0)
        row.info:SetJustifyH("LEFT")
        row.del = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
        row.del:SetSize(24, 20)
        row.del:SetPoint("RIGHT", 0, 0)
        row.del:SetText("x")
        row.del:SetScript("OnClick", function()
            local e = rowEntry[i]
            if not e then return end
            Dialog(L.ASK_DELETE:format(e.name or "?"), false, nil, function() Store:Delete(e.key); Refresh() end)
        end)
        row.note = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
        row.note:SetSize(54, 20)
        row.note:SetPoint("RIGHT", row.del, "LEFT", -4, 0)
        row.note:SetText(L.NOTE)
        row.note:SetScript("OnClick", function()
            local e = rowEntry[i]
            if not e then return end
            Dialog(L.ASK_NOTE:format(e.name or "?"), true, e.note, function(t) Store:SetNote(e, t); Refresh() end)
        end)
        row.star = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
        row.star:SetSize(80, 20)
        row.star:SetPoint("RIGHT", row.note, "LEFT", -4, 0)
        row.star:SetScript("OnClick", function()
            local e = rowEntry[i]
            if not e then return end
            Store:SetRival(e, not e.rival)
            Refresh()
        end)
        rows[i] = row
    end
    frame:EnableMouseWheel(true)
    frame:SetScript("OnMouseWheel", function(_, d) offset = offset - d * 3; Refresh() end)
    if ns.Theme then ns.Theme:Skin(frame, "window", 220); ns.Theme:Skin(frame, "tree") end
    frame:Hide()
    Place()
end

function ns:Toggle(show)
    if not frame then return end
    if show == nil then show = not frame:IsShown() end
    -- Above the Settings window when opened from Options (it is HIGH strata).
    local onTop = SettingsPanel and SettingsPanel:IsShown()
    frame:SetFrameStrata(onTop and "DIALOG" or "MEDIUM")
    if show then frame:Raise() end
    frame:SetShown(show)
end

function ns:ResetPositions()
    settings.winPoint = nil
    if frame then Place() end
    ns.Alert:ResetPosition()
    Say(L.RESET)
end

function ns:Probe()
    local ok, missing = Detect:Probe()
    Say(L.PROBE_OK:format(#ok, table.concat(ok, ", ")))
    Say(L.PROBE_MISSING:format(#missing, #missing > 0 and table.concat(missing, ", ") or "-"))
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
local ticker

-- a kill seen (the enemy you were fighting is dead)
function ns.OnKill(e)
    Say(L.MSG_KILL:format(e.name or "?", ns.Alert.Record(e)))
    Refresh()
end

-- /riv quiet: the current area in / out of the list of areas where enemies are ignored
function ns:ToggleQuiet()
    local area = Detect:AreaName()
    if not area or area == "" then return end
    local list = settings.quietAreas
    if list[area] then list[area] = nil; Say(L.QUIET_OFF:format(area))
    else list[area] = true; Say(L.QUIET_ON:format(area)) end
end

local function OnDeath()
    local e, gank, auto = Detect:OnDeath()
    if not e then return end
    Say((gank and L.MSG_GANKED or L.MSG_KILLED_BY):format(e.name or "?", tostring(e.level or "?"), ns.Alert.Record(e)))
    if auto then Say(L.MSG_AUTO_RIVAL:format(e.name or "?", e.deaths or 0)) end
    Refresh()
end

ev:SetScript("OnEvent", function(self, event, ...)
    if event == "ADDON_LOADED" then
        if ... ~= ADDON then return end
        self:UnregisterEvent("ADDON_LOADED")
        Store:Init()
        settings = Store:Settings()
        ns:ApplyLocale(settings.locale)
        if ns.Theme then ns.Theme:Init(settings) end
        Build()
        for _, e in ipairs({ "NAME_PLATE_UNIT_ADDED", "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT",
            "PLAYER_FOCUS_CHANGED", "PLAYER_DEAD", "CHAT_MSG_COMBAT_HONOR_GAIN", "PLAYER_REGEN_ENABLED" }) do
            pcall(self.RegisterEvent, self, e)
        end
        -- (timed: MilkshaksonRivalsDB.perf, to find lag)
        local perf = MilkshaksonUI and MilkshaksonUI.Perf and MilkshaksonUI:Perf()
        if perf then perf:Attach(Store:DB()) end
        local function Scan() Detect:ScanPlates(); if ns.Flag then ns.Flag:Tick() end end
        ticker = C_Timer.NewTicker(0.5, perf and perf:Wrap("nameplate scan", Scan) or Scan)
        if ns.Flag then ns.Flag:Update() end
        ns:BuildOptions(settings)
    elseif event == "NAME_PLATE_UNIT_ADDED" then
        Detect:Check((...))
    elseif event == "PLAYER_TARGET_CHANGED" then
        Detect:Check("target")
    elseif event == "UPDATE_MOUSEOVER_UNIT" then
        Detect:Check("mouseover")
    elseif event == "PLAYER_FOCUS_CHANGED" then
        Detect:Check("focus")
    elseif event == "PLAYER_REGEN_ENABLED" then
        ns.Alert:OnRegenEnabled()
    elseif event == "PLAYER_DEAD" then
        OnDeath()
    elseif event == "CHAT_MSG_COMBAT_HONOR_GAIN" then
        local e = Detect:OnHonor((...))
        if e then
            Say(L.MSG_KILL:format(e.name or "?", ns.Alert.Record(e)))
            Refresh()
        end
    end
end)

SLASH_MILKSHAKSONRIVALS1 = "/riv"
SLASH_MILKSHAKSONRIVALS2 = "/mriv"
SLASH_MILKSHAKSONRIVALS3 = "/rivals"
SLASH_MILKSHAKSONRIVALS4 = "/mrivals"
SlashCmdList.MILKSHAKSONRIVALS = function(msg)
    msg = strtrim((msg or ""):lower())
    if msg == "" or msg == "show" then
        ns:Toggle()
    elseif msg == "config" or msg == "options" then
        ns:OpenOptions()
    elseif msg == "test" then
        ns.Alert:Test()
    elseif msg == "reset" then
        ns:ResetPositions()
    elseif msg == "probe" then
        ns:Probe()
    elseif msg == "quiet" then
        ns:ToggleQuiet()
    elseif msg:match("^lang") then
        local arg = strtrim(msg:sub(5))
        if arg == "" or arg == "auto" then settings.locale = nil else
            for c in pairs(ns.Locales) do if c:lower() == arg then settings.locale = c end end
        end
        local code = ns:ApplyLocale(settings.locale)
        Say(L.LANG_SET:format(ns.Locales[code]._name, code))
        Refresh()
    else
        Say(L.HELP1)
        Say(L.HELP2)
    end
end

function MilkshaksonRivals_OnAddonCompartmentClick(_, button)
    if button == "RightButton" then ns:OpenOptions() else ns:Toggle() end
end
