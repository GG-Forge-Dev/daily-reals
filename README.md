# DailyReals

[Español](README.es.md)

Addon for WoW Forever (client 1.60, Interface 16001). Tracks which dungeon bosses already gave you **Tarnished Undermine Reals** today and which are still left. In English, Spanish and Portuguese.

## Usage
- `/reals` (also `/reales`, `/reais` or `/dailyreals`): open or close the window.
- `/reals reset`: clear today's list.
- Click a boss in the window to mark or unmark it by hand.

## How it knows
1. When you loot, it checks which corpse each stack of reals comes from, so it is right even when several bosses die at once.
2. If your reals go up some other way and only one boss just died, they go to that boss.
3. If a boss dies and gives you no reals within 2 minutes, it is marked "no reals" (you most likely got them earlier today).

The list clears itself at the daily quest reset. The combat log and loot are only watched inside dungeons.
