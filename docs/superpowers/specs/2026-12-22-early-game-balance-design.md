# Early-game balance design

Date: 2026-12-22. Status: approved and built (2026-12-22). Owner playtests: the first (HpSquare 1/600) reached 8:00 losing 2 Hp, so HpSquare went to 1/400, bosses kept the straight Hp line, every enemy but Death walks 8 growing to 10.5 at 25:00 (`SpeedPerSecond` 1/4800), chaser and shooter Hp 30, and the Balance sheet got a crowd estimate. Weapons cut with the owner's OK: Prism Beam, Pistol, Katana, Whip. The final numbers passed the owner's test.

## Intent

The owner finds that the player gets strong too fast: after about 5 levels they can stand still and survive. Weapons feel too strong and enemies die too easily.

**Target (owner):** a new player with the Starter crest and no permanent upgrades dies at about 10:00 on Forest. Upgrades and better crests are what carry a player further (the win is 25:00).

## What causes it today (Forest, Power 1)

1. **Levels come too fast.** XP for a level is `5 + 10 * (level - 1)`: level 5 needs 80 XP, about 80 kills. The run starts with 60 enemies on screen (`Config.Timeline.StartCount`) and refills them, so that XP arrives in the first minute or two.
2. **Enemies barely hurt.** A chaser does 1 damage a second when it touches the player (`Config.Enemy.ContactDps[1]`). The player has 100 Hp.
3. **Enemies never reach the player.** A chaser has 20 Hp and walks 6 studs a second. Level 1 weapons hit for 14 to 45.
4. **Hp grows slower than weapons.** Hp grows in a straight line (`1 + t / 600`): 2x at 10:00, 3.5x at 25:00. A weapon at level 5 does about 2.5x its level 1 damage, and Might, the upgrades and the crest add up to almost 2x more.

## Goals, non-goals, anti-goals

- Goal: standing still is no longer safe after the first few levels. A new player dies at about 10:00 on Forest without upgrades.
- Goal: a table that shows, for each weapon, its damage per second and how many hits a chaser takes at each minute, so later balance work uses numbers.
- Non-goal: the late game, Death, the evolved weapons and other maps tuned on their own. Their numbers move only because the shared curve moves.
- Non-goal: new enemy types, new mechanics, or a change to the XP formula. Fewer enemies at the start already slow the early XP.
- Anti-goal: getting stronger stops being fun because every weapon was cut evenly (the reason approach B was dropped).
- Anti-goal: one weapon still kills everything while the others feel weak.

## Approaches

- **A. Enemies only** (`Config.Enemy`, `Config.Timeline`): a few numbers, and every weapon keeps its feel. But the weapons that are stronger than the rest stay that way.
- **B. Player only** (XP curve, damage per level on all 20 weapons): many files, and slower growth makes the run less fun.
- **C. Both, measured first (chosen by the owner):** a balance table first, then the enemy changes from A as the core, then cut only the weapons the table shows are too strong, then a playtest.

## Design

### 0. Dev command `/resetupgrades` (owner, 2026-12-22)

For testing a run with no upgrades. Lobby and run, with the same gate as `/gold`: owner and testers only. It sets every permanent upgrade of the caller back to level 0 in their saved data and gives no Gold back (`/gold` adds Gold). Build it like `/gold`: a client Controller in `Controllers/Common/` that reads the chat command and a Service in `Services/Common/` that checks the gate and calls `PlayerDataService`. Record it in `docs/DEV_TOOLS.md`. A reset button for players, which would refund Gold, is not part of this work.

### 1. Balance sheet

`scripts/make_game_sheets.py` writes a new sheet `Balance` into `spreadsheets/GameData.xlsx`, reading Config the way the other sheets do:

- **Enemies:** the Hp of chaser, shooter, miniboss and boss at minutes 0, 2, 5, 10, 15, 20 and 25 on each map (Hp times the map's `Power` bonus times `HpShare`, Shared/Difficulty), and the contact damage per second at the same minutes.
- **Weapons:** for each weapon at levels 1 to 5, its damage per hit, cooldown, hits on one enemy per use, and damage per second on one enemy. No item, upgrade or crest is applied.
- **Hits to kill a chaser:** each weapon at level 1 and at level 5 against a Forest chaser at each of those minutes.

Hits on one enemy per use is not in Config for every weapon (Blue's rounds, Seal's and Void Orb's ticks, Prism Beam's ticks, Lightning's strikes). Write it in a hand-made table in the script, like `HOW`.

### 2. Enemy side (starting numbers, all proposals)

| Value | Now | Proposal | Why |
|---|---|---|---|
| `Timeline.StartCount` | 60 | 25 | Less XP in the first minutes, and the screen fills up over the run |
| `Enemy.Hp[1]` and `[3]` (chaser, shooter) | 20 | 25 | The Whip at level 1 kills in 2 hits, not 1-2 |
| `Enemy.ContactDps[1]` and `[3]` | 1 | 4 | 5 chasers touching the player kill them in 5 seconds. Standing still costs Hp |
| `Enemy.ContactDps[6]` and `[7]` (miniboss) | 4 | 8 | Same pressure from the big one |
| Hp curve over time | `1 + t/600` | `1 + t/600 + (t/600)^2` | 1.75x at 5:00, 3x at 10:00, 7x at 20:00, 10.75x at 25:00. Hp keeps up with weapons that level and items |

The curve needs a new value in `Config.Timeline` (for example `HpSquare = 1 / 600`, read as `(t * HpSquare)^2`) and a change in `Shared/Timeline.at`. Update `tests/Timeline.spec` to match. Bosses, minibosses and graves already use the same multiplier, so they grow with it. Death does not.

The exact numbers come from the table and the playtest. These are where to start.

### 3. Weapon side

After the table, cut only the weapons that stand out from the group in damage per second on one enemy or in hits to kill. Do not cut all of them. Kunai Fan (range 90 since today) and Meteor Staff are the first ones to check. Bring the list and the cuts to the owner before changing them.

### 4. Check

- `lune run tests/Timeline.spec` and `lune run tests/RealConfig.spec` pass.
- Studio playtest, with the owner's OK first: a run on Forest with the Starter crest and no upgrades.
  - Standing still from about level 5 loses Hp clearly within 30 seconds.
  - Playing normally, the run ends at about 8 to 12 minutes.
- The owner agreed to reset their own upgrades for this (2026-12-22): use `/resetupgrades` before the run.

## Left to the builder

- How the Balance sheet looks (layout and colours), as long as it matches the other sheets.
- The hits-per-use numbers in the hand-made table, each with a one-line reason.
- Small changes to the starting numbers after the table, before the playtest.

## Docs to update

- GAME_DESIGN.md, Run loop and Timeline: the 10:00 target for a new player, and that Hp grows faster later in the run.
- DEVELOPMENT.md, Layout: `GameData.xlsx` also has the `Balance` sheet.
