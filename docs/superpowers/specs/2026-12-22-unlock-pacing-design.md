# Unlock pacing design

Every weapon and item but Whip and Pistol is unlocked by playing, about one unlock a run, over 3 to 4 days.

## Intent

The owner wants the Vampire Survivors feeling: nearly every run unlocks something new, so the next run is different and there is a reason to come back tomorrow. The game is young and has fewer things than Vampire Survivors, so the whole set is unlocked in 3 to 4 days of play, not weeks (owner, 2026-12-22). Two weapons stay as long goals past that, for strong players (owner, 2026-12-22).

## Goals

- A new player starts with 2 weapons (Whip, Pistol) and 5 items (Might, Haste, Magnet, Swift, Guard).
- The other 15 weapons and 14 items each have one unlock goal, shown in the lobby's Unlocks window.
- About 27 of them are unlocked in 3 to 4 days. With the pacing table of GAME_DESIGN.md (about 5 to 8 runs a day) that is about 20 to 30 runs, so about 1 unlock a run, faster on day 1.
- Meteor Staff and Prism Beam are the long goals: they need the Mage map, which the pacing table puts at week 1 or later.

## Non-goals

- No change to how maps unlock, to crest box luck, or to crests.
- No unlock for the evolved weapons (Purple, Cannon, Dragon Slash): they still come only from chests.
- No new screen. The Unlocks window keeps its checklist.

## Anti-goals

- A player loses something already unlocked because an id was renamed (saved ids are permanent, DEVELOPMENT.md).
- A goal that a new player cannot reach before about 10:00, the target death time on Forest, sits in day 1.
- The first runs are dull because the level-up offers have nothing to choose from.

## Constraints

- Saved mission ids in `Config/Missions.luau` are never renamed: UnlockBlue, UnlockRed, UnlockSeal, UnlockGaleRing and UnlockFireSteps keep their ids, only their values change.
- Item unlocks by a lifetime goal (`Config/ItemUnlocks.luau`) are computed from `profile.Stats` and save no id.
- A mission is finished in one run and saved for every player in the run, alive or dead (weapon unlock design). That stays, except `weaponMax` below, which is the player's own.

## Approaches

1. **Extend the two systems that exist (chosen by the owner, 2026-12-22).** Keep missions (one run) and item unlocks (lifetime), and add as few new goal kinds as possible: `weaponMax`, a `Map` field on a survive mission, a lifetime `deaths` stat, and items as a mission reward. Small diff, no saved id changes, the Unlocks window works as it does.
2. **One table for every unlock.** Cleaner config, but rewrites Missions, ItemUnlocks, PlayerDataService and the saved mission ids, with a risk to what players have, for the same result in game.
3. **Only the goal kinds that exist (config only).** Cheapest, but a goal cannot name a map, which the owner wants for Meteor Staff and Prism Beam. Dropped.

## What changes in code

- **`weaponMax` goal** (mission, one run, the player's own): `{ Goal = "weaponMax", Weapon = "Whip", Reward = ... }`, no Value. Met when that player's loadout holds the weapon at `Config.maxLevel(weapon)`, or an evolution used it up. Text: `Get Whip to max level in one run`. Owner, 2026-12-22: it says "max level" and has no number, so a change of a weapon's MaxLevel needs no change to the mission (it was first `weaponLevel` with `Value = 5`). Validate: the weapon exists.
- **`Map` on a survive goal** (mission): `{ Goal = "survive", Value = 1200, Map = "Farm", Reward = ... }`. Met only in a run on that map (`Config.Run.Map`). Text: `Survive 20:00 on Farm` (the map's shown name). Validate: the map exists. Like other missions it is saved for the whole party (the map unlock itself stays solo only).
- **Item reward on a mission:** `Reward = { Item = "FrostAmulet" }` next to `Reward = { Weapon = ... }`. `PlayerDataService:UnlockedItems` adds the items of finished missions. Validate: the item exists, is not a starting item and has no `ItemUnlocks` row.
- **`deaths` lifetime stat:** `PlayerDataService:AddStat(plr, "deaths", 1)` each time a player's character dies in a run. Text: `Fall 5 times`.
- **Starting lists:** `Config.Unlocked.Weapons = { "Whip", "Pistol" }`, `Config.Unlocked.Items = { "Guard", "Haste", "Might", "Magnet", "Swift" }`.
- **`DevConfig.Locked` emptied**, so Blue, Red, Seal, Wind Ring and Fire Steps can be unlocked (its comment says to empty it to lift the lock).
- An unlock finished during a run reaches that run's next level-up offers, since `UnlockedWeapons` and `UnlockedItems` read the profile live (check it in Studio).

## The unlock list

The run column is the target: by about which run a player who plays normally has it. The values in the Goal column are proposals; lifetime values (kills, gems, chests, Gold) are set from measured rates, see "Setting the numbers".

### Day 1 (runs 1 to 8)

| Unlock | Kind | Goal | Run |
|---|---|---|---|
| Lightning | weapon, mission | party level 8 | 1 |
| Vitality | item, lifetime | defeat N enemies | 1 to 2 |
| Noodle Bowl | item, mission | survive 5:00 | 2 |
| Katana | weapon, mission | Whip to its top level in one run | 2 |
| Kunai Fan | weapon, mission | Pistol to its top level in one run | 2 to 3 |
| Blast Tag | weapon, mission | defeat 500 enemies in one run | 3 |
| Clone Scroll | item, lifetime | defeat N enemies | 3 |
| Clover | item, lifetime | open N chests | 4 to 5 |
| Ward Charm | item, lifetime | fall 5 times | 5 |
| Seal | weapon, mission | survive 10:00 | 6 to 8 |

### Day 2 (runs 9 to 15)

| Unlock | Kind | Goal | Run |
|---|---|---|---|
| Blue | weapon, mission | party level 15 | 9 |
| Insight | item, lifetime | collect N XP gems | 10 |
| Fortune | item, lifetime | spend N Gold | 11 |
| Red | weapon, mission | defeat 1500 enemies in one run | 12 |
| Spirit Mask | item, lifetime | open N chests (more than Clover) | 13 |
| Arcane Missiles | weapon, mission | survive 20:00 on Forest | 14 |
| Reach | item, lifetime | defeat N enemies | 15 |

### Day 3 (runs 16 to 22)

| Unlock | Kind | Goal | Run |
|---|---|---|---|
| Wind Ring | weapon, mission | party level 20 | 16 |
| Blink Cloak | item, mission | survive 15:00 | 17 |
| Phoenix Feather | item, lifetime | fall 15 times | 18 |
| Fire Steps | weapon, mission | defeat 3000 enemies in one run | 19 |
| Frost Nova | weapon, mission | survive 20:00 on Farm | 21 |
| Frost Amulet | item, mission | Frost Nova to its top level in one run | 22 |

### Day 4 (runs 23 to 30)

| Unlock | Kind | Goal | Run |
|---|---|---|---|
| Spirit Owl | weapon, mission | party level 25 | 24 |
| Void Orb | weapon, mission | survive 20:00 on Ninja | 27 |
| Arcane Focus | item, mission | Void Orb to its top level in one run | 28 |
| Soul Vial | item, lifetime | defeat N enemies (the largest) | 30 |

### Long goals (week 1 or later)

| Unlock | Kind | Goal |
|---|---|---|
| Meteor Staff | weapon, mission | survive 10:00 on Mage |
| Prism Beam | weapon, mission | survive 20:00 on Mage |

The Mage weapons are tied to the maps because they are the Mage map's theme. Frost Amulet and Arcane Focus follow the weapon they work with. Vitality and Clone Scroll come early because Dragon Slash and Cannon need them.

## Setting the numbers

- Measure in a Studio run on Forest with a starting build: kills, gems collected, chests opened and Gold earned at 5:00 and 10:00 (the console already logs kills and Gold). Ask the owner before the playtest (DEVELOPMENT.md).
- Set each lifetime value so the unlock lands near its target run, taking a day 1 run as about 8 minutes and later runs as longer.
- The level and one-run kill goals in the tables are first guesses; adjust them with the same numbers so the order of the tables holds.

## Left to the builder

- Mission ids for the new rows: `Unlock<Thing>`, the code id (Wind Ring is `GaleRing`).
- How `weaponMax` is measured: the check runs every 0.5 s; a weapon an evolution used up counts as at its top level, so a chest that evolves it away first cannot make the mission be missed.
- Unlocks window text and icons for the new goal kinds and for item rewards; the window already scrolls.
- Lune specs: extend `tests/Missions.spec` (weaponMax, Map, item reward, validate) and the ItemUnlocks spec (deaths).
- Update `docs/WEAPON_DESIGN.md`, `docs/ITEM_DESIGN.md` and `docs/WEAPON_CODE.md` once built.

## Known risks

- Run 1 has only Whip and Pistol in weapon rounds: a weapon round may show fewer than 3 offers until Lightning unlocks. Check how the level-up screen handles fewer than 3 offers.
- `DevConfig.UnlockAllMaps = true` lets testers play Mage at once, so they can unlock the long goals early. It is a playtest setting and stays as it is.
- The crest system (crests, crest boxes, crest luck) is left as it is: the owner will redo it (owner, 2026-12-22).
- Saved data on the dev store: players who had the old 12 starting weapons lose the ones not unlocked again by the new goals.
