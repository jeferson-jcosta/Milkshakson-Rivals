# Changelog - Milkshakson - Rivals

## Unreleased

- **No more "blocked action" risk (shared MilkshaksonUI v16):** the addons' dialogs (copy link, confirmations) are their own windows; the game's popup system is never used (using it could make the game block one of its own actions, blame the addon and offer to disable it). If the game ever blocks something from a Milkshakson addon, the chat says which function, so it gets fixed.
- The "PvP flag ON" warning in the middle of the screen is the addon's own text (the game's raid warning code is not used).
- **Translation packs:** a separate addon (for example "Milkshakson-Translations") can add a new language without changing this one; the language picker in the options lists it (shared MilkshaksonUI v15, see README).
- **Goblin towns in any client language:** the quiet towns are also taken from the game by area ID, so they work in every client language (the list had only English and Portuguese names).
- Less work in busy PvP areas: the enemy list is trimmed once per 25 new enemies instead of on each.

- **Windows fit your monitor:** on a smaller screen (or a bigger UI scale) a window bigger than the screen gets smaller / scaled down to fit and stays inside the screen; again when the resolution or UI scale changes (shared MilkshaksonUI v14).

- **What's new window redesigned:** header in the addon's theme color with its icon, a card per version, headings, quotes and bullets (shared MilkshaksonUI v13). README with emoji headings.
- **Areas without PvP ignored**: enemies in sanctuaries and in goblin towns (Booty Bay, Gadgetzan, Ratchet, Everlook, Steamwheedle Port) give no alert and are not recorded. `/riv quiet` (or the button in the options) adds / removes the area you are in.
- **Kills counted when you see them**: the enemy you were fighting (your target in combat, or on you) dead = your kill, also when the game sends no honor message (grey level, diminishing returns...). Counted once with the honor message. The last honor messages are kept (`honorLog`) to check this client's format.
- **PvP flag warning** (PvE servers): when your own PvP flag turns on (you hit an enemy guard or player) a warning in the middle of the screen with sound, and a **sword on screen** while you are flagged, with the time left. Both are options (on).
- **Theme switch in the window header** (faction crest) and the text "Options" button became the gear: [title] ... [theme] [gear] [x]. Shared Theme.lua updated.
- **Fair play notice** at the top of the options page (and in About): the addon follows the game's rules, only shows what the game already tells you, every action needs your own click. MilkshaksonUI v12.

## 1.0.0
- **About** button in Options: what the addon does and its commands, in your language (same text as the GitHub and CurseForge pages). MilkshaksonUI v11.
- First public release (GitHub + CurseForge). **What's new** popup after updates (Options > "What's new").
- **Alliance / Horde theme** for the windows (Options > Appearance: my faction / Alliance blue / Horde red), like Trader and Phone.
- Options: changing the language changes the options page right away (it used to need /reload) — MilkshaksonUI v9.

## 0.1.0
- First version: alert for enemy-faction players (click it to target him, out of combat) while flagged for PvP (nameplates, target, mouseover, focus), account-wide list of everyone you met, who killed you (enemy targeting you before death), ganks (level difference), your honorable kills, rivals (manual or automatic after N deaths), notes, history with both levels. enUS + ptBR.
