# Item unlock design (2026-12-15)

## Intent

A new player starts small and earns the rest by playing. Weapons: Katana, Lance, Lightning at the start, Pistol by mission
(survive 5:00); Blue, Red, Seal, Gale Ring and Ember Steps are locked for everyone (shown as `????`, code kept for
tests). Items: Guard, Haste, Might, Magnet and Swift at the start; Clover, Insight and Fortune unlock by doing what
the item is about; Reach unlocks by defeating 3000 enemies (owner's decisions, 2026-12-15). The Starter Kit is the only kit for now: the
four bought kits are commented out in `Config/Kits.luau`.

## Rules

| Item | Unlocks when | Stat |
|---|---|---|
| Clover (luck) | the player has opened 10 chests | `chests` |
| Insight (XP) | the player has collected 2000 XP gems | `gems` |
| Fortune (Gold) | the player has spent 500 Gold | `goldSpent` |
| Reach (attack size) | the player's parties have defeated 3000 enemies | `kills` |

The numbers are proposals. The goals count across all of a player's runs (lifetime), unlike missions, which count in one run.

## Approaches

1. **A separate rule (chosen by the owner):** lifetime counters in the profile (`Stats`), `Shared/ItemUnlocks` (pure,
   spec `tests/ItemUnlocks.spec`) and `Config/ItemUnlocks.luau`.
2. Extend missions with accumulating goals: rejected, missions are measured in one run and saved when it pays out.

## Design

- Counted on the server only: `ChestService` (a chest opened), `GemService` (gems collected, added every 10 s and at the
  payout, like Gold), `RewardService` (the party's kills of the run, added to every player at each save and at the payout, like Gold), `PlayerDataService` (Gold spent on upgrades and kits). `PlayerDataService:AddStat` adds, replicates
  `Stats` and fires `ItemUnlocked` when a goal is reached.
- `PlayerDataService:UnlockedItems(plr)` is the pool of a level-up, per player (it was one pool for the server).
- An unlock counts mid-run; a toast says which item (`ItemUnlockController`, both modes).
- The Backpack shows the unlocked items (`n / 9`); the Unlocks window shows the goals with progress, and any item nothing unlocks as `????` (none now).
- Locked weapons: `Dev.Locked` applies to every player.

## Not done

unlocks for the five locked weapons, a gem counted for its XP (a consolidated gem counts once), unlock by
clearing a map, kits and the kit box.
