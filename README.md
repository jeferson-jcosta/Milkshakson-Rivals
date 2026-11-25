# Milkshakson - Rivals

Like a rare-mob scanner, but for **PvP**: while you are flagged for PvP, an alert pops up (with sound) when an **enemy-faction player** shows up — class, level against yours, guild and your **record** against him. Every enemy you meet is remembered.

## What it does

- **Alert** (click it to target the player, out of combat) when an enemy player appears on a nameplate, as your target, mouseover or focus. The same player alerts again only after a few minutes. Off inside battlegrounds/arenas unless you want it.
- **Who killed you**: the enemy player who was targeting you in the last seconds before you died (the game gives addons no combat log on Forever). A death counts as a **gank** when he was 5+ levels above you (option).
- **Who you killed**: from the game's honorable-kill message.
- **Rivals**: mark anyone as rival (from the alert or the list); a player who killed you 3 times becomes your rival automatically (option). Rivals get a louder alert and a RIVAL badge.
- **List** (`/riv`): Rivals / Last 24 h / Everyone, search by name, guild, zone or note; hover a row for the history (levels — his and yours —, zone, when); note and delete buttons.
- Messages also go to the **Milkshakson-Addons** conversation of Milkshakson-Phone when it is installed.

Only the game's own API is used. No other addon needed.

## Commands

| Command | |
| --- | --- |
| `/riv` (also `/mriv`, `/rivals`, `/mrivals`) | Show / hide the list |
| `/riv config` | Options |
| `/riv test` | Test alert (drag it where you want it) |
| `/riv reset` | Reset the window and alert positions |
| `/riv probe` | Check which functions/events this game client has |
| `/riv lang <code\|auto>` | Language |

Everything is also in the options page and the list window.
