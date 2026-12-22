-- Release notes shown once after an update (MilkshaksonUI:WhatsNew) and by the
-- "What's new" button in Options. Newest first; en = English, pt = Portuguese.
-- At each release: add the new version on top (from CHANGELOG.md).
local ADDON, ns = ...

ns.NOTES = {
    { v = "1.1.1",
      en = {
        "**Options in tabs:** the settings page is grouped by subject instead of one long page; the open tab is kept when you change the language.",
      },
      pt = {
        "**Opções em abas:** a página de configurações fica agrupada por assunto, em vez de uma página longa; a aba aberta continua ao trocar o idioma.",
      } },
    { v = "1.1.0",
      en = {
        "**Quiet areas:** no alerts and nothing recorded in sanctuaries and goblin towns (Booty Bay, Gadgetzan, Ratchet, Everlook...), in any client language. `/riv quiet` (or the button in Options) adds or removes the area you are in.",
        "**PvP flag warning** (PvE servers): when your own PvP flag turns on, a warning with sound, and a sword on screen with the time left while you are flagged.",
        "**Kills counted when you see them:** the enemy you were fighting dead = your kill, also when the game sends no honor message.",
        "**Theme switch** (faction crest) beside the gear in the window header; windows fit your monitor; redesigned What's new; fair play notice in Options.",
        "**Translation packs:** a separate addon can add a new language; the language picker lists it.",
      },
      pt = {
        "**Áreas tranquilas:** sem alertas e nada salvo em santuários e cidades goblin (Angra do Butim, Geringontzan, Vila Catraca, Visteterna...), em qualquer idioma do jogo. `/riv quiet` (ou o botão nas Opções) adiciona ou remove a área onde você está.",
        "**Aviso de PvP ativado** (servidores PvE): quando seu PvP liga, um aviso com som, e uma espada na tela com o tempo restante enquanto estiver ativo.",
        "**Abates contados quando você vê:** o inimigo que você enfrentava morreu = abate seu, mesmo sem mensagem de honra do jogo.",
        "**Troca de tema** (brasão da facção) ao lado da engrenagem no topo da janela; janelas cabem no monitor; Novidades redesenhadas; aviso de jogo limpo nas Opções.",
        "**Pacotes de tradução:** um addon separado pode adicionar um idioma novo; o seletor de idioma mostra ele.",
      } },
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
