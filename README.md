# ⚔️ Milkshakson - Rivals

> **PvP rival tracker and enemy player alert for WoW: Forever** — like a rare scanner, but for enemy players: who showed up, who ganked you, who you killed, and your rivals.

![WoW: Forever](https://img.shields.io/badge/WoW-Forever%201.60.1-orange) ![License: MIT](https://img.shields.io/badge/license-MIT-blue) ![Languages](https://img.shields.io/badge/lang-English%20%7C%20Portugu%C3%AAs-green)

## ⚔️ Enemy alert
- While you are flagged for PvP, an alert with sound when an **enemy-faction player** appears: class, **level against yours**, guild and **your record against him**.
- **Click the alert to target him** (out of combat). Re-alerts only after a few minutes; off in battlegrounds unless you want it.

## 📜 Your PvP history
- **Who killed you** and **ganks** (5+ levels above you), **who you killed** (honorable kills), with both levels and the zone.
- **Rivals:** mark anyone, or automatically after 3 deaths to the same player — louder alert and a RIVAL badge.
- **Everyone you met:** Rivals / Last 24 h / Everyone, search, notes.

## 🎨 Your way
- **Alliance / Horde** colors, **What's new** after each update, English and Português.

## 🤝 Fair play
This addon follows the game's rules: it only shows what the game already tells you, and every action needs your own click. No automation, no unfair advantage: play fair and respect the other players.

## ⌨️ Commands
| Command | |
| --- | --- |
| `/riv` (`/mriv`, `/rivals`) | show / hide the list |
| `/riv test` | test alert (drag it where you want) |
| `/riv config` | options |

Every command is also a button in the addon's window or options page (Options > AddOns > Milkshakson).

## 🔌 Optional integrations
Milkshakson-Phone (messages in its chat). Everything works with the game alone.

## 📦 Install
CurseForge app, or download the zip from [Releases](../../releases) and extract it into `World of Warcraft\_forever_\Interface\AddOns`.

---

## 🇧🇷 Português (Brasil)

**Rastreador de rivais de PvP e alerta de jogador inimigo para o WoW: Forever** — como um scanner de raros, mas para jogadores inimigos: quem apareceu, quem te gankou, quem você matou e seus rivais.

### ⚔️ Alerta de inimigo
- Com PvP ativo, um alerta com som quando aparece um **jogador da facção inimiga**: classe, **nível comparado ao seu**, guilda e **seu placar contra ele**.
- **Clique no alerta para pôr no alvo** (fora de combate). Alerta de novo só depois de alguns minutos; desligado em campos de batalha, se quiser.

### 📜 Seu histórico de PvP
- **Quem te matou** e **ganks** (5+ níveis acima), **quem você matou** (abates honrosos), com os dois níveis e a zona.
- **Rivais:** marque quem quiser, ou automático após 3 mortes para o mesmo jogador — alerta mais alto e selo RIVAL.
- **Todos que você encontrou:** Rivais / Últimas 24 h / Todos, busca, notas.

### 🎨 Do seu jeito
- Cores da **Aliança / Horda**, **Novidades** a cada atualização, inglês e português.

### 🤝 Jogo limpo
Este addon segue as regras do jogo: só mostra o que o próprio jogo já informa, e toda ação precisa do seu clique. Sem automação, sem vantagem injusta: jogue limpo e respeite os outros jogadores.

**Comandos:** `/riv` (`/mriv`, `/rivals`) mostrar / esconder a lista · `/riv test` alerta de teste (arraste para onde quiser) · `/riv config` opções

---

**More Milkshakson addons for WoW: Forever / Mais addons Milkshakson:** Ready Quests, Run Away Little Girl, Phone, Ninjas, Trader.

MIT License · by JJC

## 🌐 Translation packs

English and Portuguese come with the addon (Options > Language; Auto follows your game client). Another language can come from a separate addon, without changing this one: it fills

```lua
MilkshaksonLocalePacks = MilkshaksonLocalePacks or {}
MilkshaksonLocalePacks["Milkshakson-Rivals"] = MilkshaksonLocalePacks["Milkshakson-Rivals"] or {}
MilkshaksonLocalePacks["Milkshakson-Rivals"].deDE = { _name = "Deutsch", --[[ keys of Locales/enUS.lua ]] }
```

Missing keys stay in English. Named `Milkshakson-Translations`, it loads before the addon. Names of the game's things (zones, dungeons, items) always come from the game, in your client's language.
