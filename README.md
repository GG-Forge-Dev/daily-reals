# DailyReals

[Español](README.es.md)

![Checklist by dungeon](docs/screenshot-dungeons.png) ![Bosses of a dungeon](docs/screenshot-bosses.png)

Addon for WoW Forever (client 1.60, Interface 16001). Tracks which dungeon bosses already gave you **Tarnished Undermine Reals** today and which are still left. In English, Spanish and Portuguese.

## Usage
- Minimap icon (also collected by minimap button bags) or `/reals`: open or close the window. `/dailyreals` always works too; Spanish clients also get `/reales` and Portuguese clients `/reais`.
- `/reals reset`: clear today's list. `/reals minimap`: show or hide the minimap icon.
- Loot reminder: when a listed boss is dead and you have not taken its reals, a small coin at the top of the screen reminds you (and its tooltip says how many). It sees the death when the boss is your target or under your mouse. `/reals reminder` turns it off.
- In the window: click a boss to mark or unmark it by hand, click a dungeon to fold it, drag the corner to resize.

## How it knows
When you loot, it checks which corpse each stack comes from. Taking reals from a listed boss marks it as collected; if that boss's loot has no reals, it is marked "no reals" (you already got them today). It is right even when several bosses die at once. It does not read the combat log.

The list clears itself at the daily quest reset.
