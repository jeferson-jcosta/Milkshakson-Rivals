-- Release notes shown once after an update (MilkshaksonUI:WhatsNew) and by the
-- "What's new" button in Options. Newest first; en = English, pt = Portuguese.
-- At each release: add the new version on top (from CHANGELOG.md).
local ADDON, ns = ...

ns.NOTES = {
    { v = "1.0.0",
      en = {
        "**Welcome to Rivals!** A rare scanner, but for enemy players.",
        "**Enemy spotted:** while you are flagged for PvP, an alert with sound when an enemy-faction player shows up: class, level against yours, guild and your record against him. Click it to target him (out of combat).",
        "**Who killed you, who you killed:** every death and honorable kill is remembered, with both levels. **Ganks** (5+ levels above you) are marked.",
        "**Rivals:** mark anyone as rival, or let it happen after 3 deaths to the same player. Rivals get a louder alert and a RIVAL badge.",
        "**Everyone you met:** `/riv` lists Rivals / Last 24 h / Everyone, with search, notes and history.",
        "Alliance / Horde window colors. Try the alert with `/riv test`.",
      },
      pt = {
        "**Bem-vindo ao Rivals!** Um scanner de raros, mas para jogadores inimigos.",
        "**Inimigo à vista:** com PvP ativo, um alerta com som quando aparece um jogador da facção inimiga: classe, nível comparado ao seu, guilda e seu placar contra ele. Clique para pôr no alvo (fora de combate).",
        "**Quem te matou, quem você matou:** cada morte e abate honroso fica salvo, com os dois níveis. **Ganks** (5+ níveis acima) ficam marcados.",
        "**Rivais:** marque quem quiser como rival, ou deixe automático depois de 3 mortes para o mesmo jogador. Rivais têm alerta mais alto e o selo RIVAL.",
        "**Todos que você encontrou:** `/riv` lista Rivais / Últimas 24 h / Todos, com busca, notas e histórico.",
        "Cores da Aliança / Horda nas janelas. Teste o alerta com `/riv test`.",
      } },
}

local function Version()
    local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    return get and get(ADDON, "Version") or "?"
end

function ns:ShowWhatsNew(force)
    local UI = MilkshaksonUI
    if not (UI and UI.WhatsNew) then return end
    UI:WhatsNew({ title = "Rivals", addon = ADDON, accent = ns.Theme and ns.Theme:Get().accent, version = Version(), notes = ns.NOTES,
        db = MilkshaksonRivalsDB and MilkshaksonRivalsDB.settings, lang = ns.localeCode, force = force })
end

-- Options > About: the addon's description (About.lua, same text as the README / CurseForge page)
function ns:ShowAbout()
    local UI = MilkshaksonUI
    if not (UI and UI.About and ns.ABOUT) then return end
    UI:About({ title = "Rivals", addon = ADDON, accent = ns.Theme and ns.Theme:Get().accent, version = Version(), about = ns.ABOUT, lang = ns.localeCode })
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:SetScript("OnEvent", function()
    f:UnregisterAllEvents()
    ns:ShowWhatsNew(false)
end)
