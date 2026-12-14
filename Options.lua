-- Options panel: Options > AddOns > Milkshakson > Rivals
local _, ns = ...
local L = ns.L

function ns:BuildOptions(db)
    local UI = MilkshaksonUI
    if not UI then return end
    local R = function() if ns.Refresh then ns.Refresh() end end

    local root = UI:NewPanel("Rivals", L.CFG_DESC)
    if UI.FairPlay then UI:FairPlay(root, ns.localeCode) end -- fair play notice (all Milkshakson addons)
    -- settings grouped in tabs (lib v16; older lib: one long page with sections)
    local function Tab(name, section)
        if UI.Tab then return UI:Tab(root, name) end
        UI:Section(root, section or name)
        return root
    end

    local p = Tab(L.CFG_ALERTS)
    UI:Check(p, L.CFG_ENABLED, nil, function() return db.enabled end, function(v) db.enabled = v end)
    UI:Check(p, L.CFG_ONLYPVP, L.CFG_ONLYPVP_TIP, function() return db.onlyPvP end, function(v) db.onlyPvP = v end)
    UI:Check(p, L.CFG_BG, nil, function() return db.inBattlegrounds end, function(v) db.inBattlegrounds = v end)
    UI:Check(p, L.CFG_SOUND, nil, function() return db.sound end, function(v) db.sound = v end)
    UI:Slider(p, L.CFG_SECONDS, 3, 30, 1, "%d s", function() return db.alertSeconds end, function(v) db.alertSeconds = v end)
    UI:Slider(p, L.CFG_AGAIN, 1, 60, 1, "%d min", function() return db.alertAgain end, function(v) db.alertAgain = v end,
        L.CFG_AGAIN_TIP)
    UI:Buttons(p, {
        { L.CFG_TEST, function() ns.Alert:Test() end },
        { L.CFG_RESET, function() ns:ResetPositions() end },
    })

    p = Tab(L.CFG_RIVALS)
    UI:Slider(p, L.CFG_AUTORIVAL, 0, 10, 1, "%d", function() return db.autoRival end, function(v) db.autoRival = v end,
        L.CFG_AUTORIVAL_TIP)
    UI:Slider(p, L.CFG_GANK, 1, 20, 1, "%d", function() return db.gankLevels end, function(v) db.gankLevels = v end,
        L.CFG_GANK_TIP)
    UI:Slider(p, L.CFG_MAX, 500, 10000, 500, "%d", function() return db.maxEnemies end,
        function(v) db.maxEnemies = v; ns.Store:Prune(); R() end)
    UI:Buttons(p, {
        { L.CFG_OPEN, function() ns:Toggle(true) end },
        { L.CFG_PROBE, function() ns:Probe() end },
    })
    UI:Note(p, L.CFG_HOW)
    p.y = p.y - 12

    p = Tab(L.TAB_EXTRAS, L.CFG_FLAG)
    if UI.Tab then UI:Section(p, L.CFG_FLAG) end
    UI:Check(p, L.CFG_FLAG_ALERT, L.CFG_FLAG_ALERT_TIP, function() return db.flagAlert end, function(v) db.flagAlert = v end)
    UI:Check(p, L.CFG_FLAG_ICON, nil, function() return db.flagIcon end, function(v) db.flagIcon = v; ns.Flag:Update() end)

    UI:Section(p, L.CFG_QUIET)
    UI:Note(p, L.CFG_QUIET_NOTE)
    UI:Buttons(p, { { L.CFG_QUIET_BTN, function() ns:ToggleQuiet() end } })

    p = Tab(L.TAB_GENERAL, L.CFG_LOOK)
    UI:Buttons(p, { { L.ABOUT, function() if ns.ShowAbout then ns:ShowAbout() end end }, { L.WHATS_NEW, function() if ns.ShowWhatsNew then ns:ShowWhatsNew(true) end end } })
    if UI.Tab then UI:Section(p, L.CFG_LOOK) end
    UI:Note(p, L.CFG_THEME)
    UI:Radio(p, { { "auto", L.CFG_THEME_AUTO }, { "alliance", L.CFG_THEME_ALLIANCE }, { "horde", L.CFG_THEME_HORDE } },
        function() return db.theme or "auto" end, function(v) db.theme = v; ns.Theme:Apply() end)

    UI:Section(p, L.CFG_LANGUAGE)
    UI:Language(p, ns, db, R)

    UI:Support(p)

    ns.optionsPanel = root
    ns.optionsCategory = UI:Register(root, "Rivals")
end

function ns:OpenOptions()
    if MilkshaksonUI then MilkshaksonUI:Open(ns.optionsCategory) end
end
