# Unlock Pacing Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Every weapon and item but Whip and Pistol is unlocked by a goal, about one unlock a run over 3 to 4 days, with Meteor Staff and Prism Beam as long goals on the Mage map.

**Architecture:** Extend the two unlock systems that exist. Missions (`Shared/Missions.luau`, one run) gain a `weaponLevel` goal, a `Map` field on survive goals and item rewards. Item unlocks (`Shared/ItemUnlocks.luau`, lifetime) gain a `deaths` stat. Config rows carry the list; the Unlocks window, toasts, run summary and Index read item rewards too.

**Tech Stack:** Luau, OwlKnit 1.1.2, Rojo, Lune specs (`lune run tests/<Name>.spec`), selene, StyLua, Roblox Studio MCP.

**Spec:** [docs/superpowers/specs/2026-12-22-unlock-pacing-design.md](../specs/2026-12-22-unlock-pacing-design.md)

## Global Constraints

- Saved mission ids are permanent: `UnlockBlue`, `UnlockRed`, `UnlockSeal`, `UnlockGaleRing`, `UnlockFireSteps` keep their ids; only values change. New ids are `Unlock<CodeId>`.
- Starting weapons: `{ "Whip", "Pistol" }`. Starting items: `{ "Guard", "Haste", "Might", "Magnet", "Swift" }`.
- The crest system is out of scope (owner, 2026-12-22: it will be redone). Do not change `Config/Crests.luau`, `Shared/Crest.luau`, `Config/CrestLuck.luau` or the crest controllers; keep the existing crest check in `Missions.validate` as it is.
- `--!strict` only in pure modules (`Shared/Missions.luau`, `Shared/ItemUnlocks.luau` already are).
- New asserts in specs carry a message: `assert(cond, "message")`.
- Before every commit: `selene src` and `stylua src`. Commit only when the owner has asked for commits in this plan; otherwise skip the commit steps and say so.
- Work on `feature/unlock-pacing` cut from `develop`. Before `git checkout`, ask the owner to stop `rojo serve`; after, ask them to start it and reconnect. Never start it.
- Ask the owner before any Studio Play or any change in Studio through MCP. Reading the console is allowed.

## Review Focus

- A mission with an item reward reaching code that reads `mission.Reward.Weapon` only (toast, run summary, `Missions.weapons`, crest controllers): expect no error and no nil inserted. Pinned in Task 1 (`Missions.weapons` skips item rows) and Task 4 (each reader).
- A weapon used up by an evolution in the same check as it reached its top level: `weaponLevel` must count the level the loadout holds at the check. Pinned in Task 1 (`met` reads `run.levels`) and Task 3 (levels read from the live loadout every 0.5 s).
- A `Map` survive mission in a run on another map, even past the time: expect not met. Pinned in Task 1.
- An item given by a mission also listed as ???? in the Unlocks window (counted twice): expect one row and the right total. Pinned in Task 4.
- A Reset or a fall before the run starts counted as a death: expect no `deaths` added (the existing `HasStarted` guard in `PartyService:_kill`). Pinned in Task 2.

---

### Task 0: Branch

- [ ] **Step 1:** Ask the owner to stop `rojo serve`.
- [ ] **Step 2:** `git checkout -b feature/unlock-pacing develop`. Expected: `Switched to a new branch 'feature/unlock-pacing'`.
- [ ] **Step 3:** Ask the owner to start `rojo serve` and reconnect Studio.

### Task 1: Mission rules (`weaponLevel`, `Map`, item rewards)

**Files:**
- Modify: `src/ReplicatedStorage/Shared/Missions.luau`
- Test: `tests/Missions.spec.luau`

**Interfaces:**
- Produces:
  - `export type Mission = { Goal: string, Value: number, Weapon: string?, Map: string?, Reward: { Weapon: string?, Item: string? } }`
  - `export type Run = { map: string?, levels: { [string]: number }? }` (levels: weapon id to the level this player holds)
  - `Missions.met(missions, stats: { [string]: number }, run: Run?): { string }` (unchanged rule for `survive`/`level`/`kills`; a row with `Map` is met only when `run.map == Map`; `weaponLevel` is met when `(run.levels[Weapon] or 0) >= Value`)
  - `Missions.items(done: { [string]: boolean }, missions): { string }`: item rewards of finished missions, sorted by mission id, no duplicates
  - `Missions.weapons(...)`: same signature; rows without `Reward.Weapon` are skipped
  - `Missions.describe(mission, name: ((id: string) -> string)?): string`: `name` turns a weapon or map id into its shown name, default the id
  - `Rules` gains `items: { [string]: any }`, `maps: { [string]: any }`, `startItems: { string }`, `itemUnlocks: { [string]: any }`, `maxLevel: (id: string) -> number`

- [ ] **Step 1: Write the failing tests** (add to `tests/Missions.spec.luau`, before `print`)

```lua
local more = {
	W = { Goal = "weaponLevel", Weapon = "Whip", Value = 5, Reward = { Weapon = "Katana" } },
	M = { Goal = "survive", Value = 1200, Map = "Farm", Reward = { Weapon = "FrostNova" } },
	I = { Goal = "survive", Value = 300, Reward = { Item = "NoodleBowl" } },
}
assert(#Missions.met(more, { survive = 1199 }, { map = "Farm", levels = { Whip = 4 } }) == 0, "one short meets nothing")
assert(table.concat(Missions.met(more, { survive = 1200 }, { map = "Farm", levels = { Whip = 5 } }), ",") == "I,M,W", "all met")
assert(table.concat(Missions.met(more, { survive = 9999 }, { map = "Forest", levels = {} }), ",") == "I", "a map goal needs its map")
assert(table.concat(Missions.met(more, { survive = 300 }), ",") == "I", "no run context: map and weapon goals are not met")
assert(table.concat(Missions.weapons({ "Whip" }, { W = true, I = true }, more), ",") == "Whip,Katana", "item rewards are not weapons")
assert(table.concat(Missions.items({ I = true, W = true, Gone = true }, more), ",") == "NoodleBowl", "item rewards of finished missions")
assert(#Missions.items({}, more) == 0, "nothing finished")
local names = function(id: string): string
	return ({ Whip = "Lash", Farm = "Farm" })[id] or id
end
assert(Missions.describe(more.W, names) == "Get Lash to level 5 in one run", "weaponLevel text")
assert(Missions.describe(more.M, names) == "Survive 20:00 on Farm", "map text")
assert(Missions.describe(more.W) == "Get Whip to level 5 in one run", "default name is the id")
```

Extend `rules` with `items = { NoodleBowl = {}, Guard = {}, Clover = {} }`, `maps = { Forest = {}, Farm = {}, Ninja = {}, Mage = {} }`, `startItems = { "Guard" }`, `itemUnlocks = { Clover = {} }`, `maxLevel = function() return 5 end`, and add `FrostNova = {}` to `rules.weapons`. Pass the new fields through `refused`. New refusals:

```lua
assert(refused({ Goal = "weaponLevel", Weapon = "Nope", Value = 5, Reward = { Weapon = "Blue" } }), "weaponLevel: unknown weapon")
assert(refused({ Goal = "weaponLevel", Weapon = "Whip", Value = 6, Reward = { Weapon = "Blue" } }), "weaponLevel: above the top level")
assert(refused({ Goal = "survive", Value = 60, Map = "Nope", Reward = { Weapon = "Blue" } }), "unknown map")
assert(refused({ Goal = "kills", Value = 60, Map = "Farm", Reward = { Weapon = "Blue" } }), "Map only on survive")
assert(refused({ Goal = "kills", Value = 1, Reward = { Item = "Nope" } }), "unknown item")
assert(refused({ Goal = "kills", Value = 1, Reward = { Item = "Guard" } }), "a starting item as a reward")
assert(refused({ Goal = "kills", Value = 1, Reward = { Item = "Clover" } }), "an item with a lifetime goal as a reward")
assert(refused({ Goal = "kills", Value = 1, Reward = { Weapon = "Blue", Item = "NoodleBowl" } }), "two rewards")
assert(refused({ Goal = "kills", Value = 1, Reward = {} }), "no reward")
```

Replace `Missions.validate(real, rules)` with a validation against a `realRules` table that lists every real weapon id (`ArcaneMissiles, BlastTag, Blue, Cannon, DragonSlash, FireSteps, FrostNova, GaleRing, Katana, KunaiFan, Lightning, MeteorStaff, Pistol, PrismBeam, Purple, Red, Seal, SpiritOwl, VoidOrb, Whip`), every real item id (the 19 of `docs/ITEM_DESIGN.md`), the four maps, `start = { "Whip", "Pistol" }`, `startItems` as in Global Constraints, `itemUnlocks = require("../src/ReplicatedStorage/Shared/Config/ItemUnlocks")`, and `crests = { Broken = { Free = true, Weapon = "Whip" } }`. It passes on the current rows too, and checks the new rows once Task 4 adds them.

- [ ] **Step 2:** `lune run tests/Missions.spec`. Expected: FAIL on the first new assert.
- [ ] **Step 3:** Implement the interfaces above in `src/ReplicatedStorage/Shared/Missions.luau`. Add `weaponLevel` to `TEXT`; `describe` appends ` on {name(Map)}` for a row with `Map`. `validate` asserts exactly one of `Reward.Weapon` / `Reward.Item`, and the rules in the tests.
- [ ] **Step 4:** `lune run tests/Missions.spec`. Expected: `Missions ok`.
- [ ] **Step 5:** `selene src`, `stylua src`, commit `feat: weapon level, map and item reward missions`.

### Task 2: `deaths` lifetime stat

**Files:**
- Modify: `src/ReplicatedStorage/Shared/ItemUnlocks.luau`
- Modify: `src/Server/ServerScriptService/Services/Run/PartyService.luau` (`Dependencies`, `OwlInit`, `_kill` at line 224)
- Test: `tests/ItemUnlocks.spec.luau`

**Interfaces:**
- Produces: `ItemUnlocks.isStat("deaths") == true`; text `Fall {value} times`.
- Consumes: `PlayerDataService:AddStat(plr, stat, amount): boolean` (exists).

- [ ] **Step 1: Write the failing tests**

```lua
assert(ItemUnlocks.isStat("deaths"), "deaths is a stat")
assert(ItemUnlocks.describe({ Stat = "deaths", Value = 5 }) == "Fall 5 times", "deaths text")
```

- [ ] **Step 2:** `lune run tests/ItemUnlocks.spec`. Expected: FAIL `deaths is a stat`.
- [ ] **Step 3:** Add `deaths` to `TEXT` in `ItemUnlocks.luau`. In `PartyService`, add `"PlayerDataService"` to `Dependencies`, get it in `OwlInit`, and call `self.PlayerDataService:AddStat(plr, "deaths", 1)` in `_kill` after the `HasStarted` guard (so a Reset before the run does not count). Update the comment of `Config/ItemUnlocks.luau` that lists the stats.
- [ ] **Step 4:** `lune run tests/ItemUnlocks.spec`. Expected: `ItemUnlocks ok` (or the spec's existing final line).
- [ ] **Step 5:** `selene src`, `stylua src`, commit `feat: count deaths for item unlocks`.

### Task 3: Server wiring

**Files:**
- Modify: `src/Server/ServerScriptService/Services/Run/MissionService.luau` (`_check`, `Dependencies`)
- Modify: `src/Server/ServerScriptService/Services/Common/PlayerDataService.luau` (`UnlockedItems` at line 252, `CompleteMission` at line 285)
- Modify: `src/ReplicatedStorage/Shared/Config/init.luau` (the `Missions.validate` call near line 607)
- Modify: `src/Server/ServerStorage/Config/Dev.luau` (`Locked`)

**Interfaces:**
- Consumes: Task 1 `Missions.met(missions, stats, run)`, `Missions.items(done, missions)`, `Rules`; `LoadoutService:Get(plr)` returns `{ weapons: { { id: string, level: number } }, ... }` or nil; `Config.Run.Map`.

- [ ] **Step 1:** In `MissionService:_check`, add `LoadoutService` to `Dependencies` and pass `run = { map = Config.Run.Map, levels = <id to level from LoadoutService:Get(plr).weapons, empty when nil> }`.
- [ ] **Step 2:** `PlayerDataService:UnlockedItems` returns the `ItemUnlocks.items(...)` list plus `Missions.items(done, Config.Missions)` not already in it. No `ItemUnlocked` signal for a mission item: `MissionService` already fires `Completed`, and the toast reads it (Task 4).
- [ ] **Step 3:** In `Config/init.luau`, pass the new rule fields: `items = Config.Items`, `maps = Config.Maps`, `startItems = Config.Unlocked.Items`, `itemUnlocks = Config.ItemUnlocks`, `maxLevel = Config.maxLevel`.
- [ ] **Step 4:** Set `Locked = {}` in `Dev.luau` and change its comment to say the lock is lifted (owner, 2026-12-22, unlock pacing).
- [ ] **Step 5:** `lune run tests/Missions.spec` and `lune run tests/ItemUnlocks.spec`: both pass. `selene src`: no errors.
- [ ] **Step 6:** Commit `feat: missions see the map and the player's weapon levels`.

### Task 4: The unlock list in Config, and the readers of item rewards

**Files:**
- Modify: `src/ReplicatedStorage/Shared/Config/init.luau` (`Config.Unlocked`, line 212)
- Modify: `src/ReplicatedStorage/Shared/Config/Missions.luau`
- Modify: `src/ReplicatedStorage/Shared/Config/ItemUnlocks.luau`
- Modify: `src/Client/StarterPlayerScripts/Controllers/Run/MissionController.luau` (toast, line 17)
- Modify: `src/Client/StarterPlayerScripts/Controllers/Run/RunSummaryController.luau` (line 40)
- Modify: `src/Client/StarterPlayerScripts/Controllers/Lobby/UnlockController.luau` (mission rows, `itemShut`, `describe` call)
- Modify: `src/Client/StarterPlayerScripts/Controllers/Lobby/IndexController.luau` (items list, line 251)

**Interfaces:**
- Consumes: Task 1 `Missions.items`, `Missions.describe(mission, name)`.

- [ ] **Step 1: Config rows.** `Config.Unlocked` as in Global Constraints (drop the comments that say the lists are temporary). `Config/Missions.luau` (Value is the goal; "top" = 5, the default `Config.Loadout.MaxLevel`):

| Id | Goal | Reward |
|---|---|---|
| UnlockLightning | level 8 | Weapon Lightning |
| UnlockNoodleBowl | survive 300 | Item NoodleBowl |
| UnlockKatana | weaponLevel Whip 5 | Weapon Katana |
| UnlockKunaiFan | weaponLevel Pistol 5 | Weapon KunaiFan |
| UnlockBlastTag | kills 500 | Weapon BlastTag |
| UnlockSeal | survive 600 | Weapon Seal |
| UnlockBlue | level 15 | Weapon Blue |
| UnlockRed | kills 1500 | Weapon Red |
| UnlockArcaneMissiles | survive 1200, Map Forest | Weapon ArcaneMissiles |
| UnlockGaleRing | level 20 | Weapon GaleRing |
| UnlockBlinkCloak | survive 900 | Item BlinkCloak |
| UnlockFireSteps | kills 3000 | Weapon FireSteps |
| UnlockFrostNova | survive 1200, Map Farm | Weapon FrostNova |
| UnlockFrostAmulet | weaponLevel FrostNova 5 | Item FrostAmulet |
| UnlockSpiritOwl | level 25 | Weapon SpiritOwl |
| UnlockVoidOrb | survive 1200, Map Ninja | Weapon VoidOrb |
| UnlockArcaneFocus | weaponLevel VoidOrb 5 | Item ArcaneFocus |
| UnlockMeteorStaff | survive 600, Map Mage | Weapon MeteorStaff |
| UnlockPrismBeam | survive 1200, Map Mage | Weapon PrismBeam |

`Config/ItemUnlocks.luau` (first guesses, set again in Task 5): Vitality kills 500, CloneScroll kills 2000, Clover chests 15, WardCharm deaths 5, Insight gems 8000, Fortune goldSpent 1500, SpiritMask chests 50, Reach kills 15000, PhoenixFeather deaths 15, SoulVial kills 40000.

- [ ] **Step 2:** `lune run tests/Missions.spec` (now validates the real rows against `realRules`): `Missions ok`. `lune run tests/RealConfig.spec`: passes.
- [ ] **Step 3: Readers.** Each reader uses `mission.Reward.Weapon or mission.Reward.Item` and looks the def up in `Config.Weapons[id] or Config.Items[id]`: the toast in `MissionController`, `run.unlocked` in `RunSummaryController`, the prize (`SlotFrame` and `attach`) in `UnlockController`. `UnlockController` calls `Missions.describe(mission, name)` with `name` giving `def.Title or def.Name` for a weapon and `Config.Maps[id].Name` for a map, and leaves out of `itemShut` every item a mission rewards. `IndexController` builds its item list from `ItemUnlocks.items(...)` plus `Missions.items(done, Config.Missions)`, refreshed on both `Stats` and `Missions`.
- [ ] **Step 4: Studio check (ask the owner first).** Play to the lobby, open Unlocks: `Unlocked: 0 of 29` for a fresh profile (or the right count for the owner's data), 19 mission rows and 10 item rows, no `????`, item prizes show their icon, map rows read `Survive 20:00 on Farm.`. Read the Output: no errors from the controllers (MISTAKE 33). Then start a solo Forest run, reach party level 8: the toast `Unlocked Lightning!` and Lightning offered at the next weapon level-up. Note how many offers a weapon round shows before level 8 (spec risk: fewer than 3).
- [ ] **Step 5:** `selene src`, `stylua src`, commit `feat: unlock list for every weapon and item but Whip and Pistol`.

### Task 5: Set the lifetime numbers from a measured run

**Files:**
- Modify: `src/ReplicatedStorage/Shared/Config/ItemUnlocks.luau`
- Modify: `src/ReplicatedStorage/Shared/Config/Missions.luau` (only if a one-run goal is out of order)

- [ ] **Step 1 (ask the owner first):** A solo Forest run with the Starter crest and no upgrades, played (by the owner, or driven per DEVELOPMENT.md) to death. Record from the console at 5:00, 10:00 and at death: kills, gems collected, chests opened, Gold. Use `/give` only if the owner agrees, since it changes the numbers.
- [ ] **Step 2:** Set each lifetime value so it lands near its target run in the spec's tables, taking a day 1 run as about 8 minutes and a later run as the measured 10-minute numbers times 1.5. Write the measured numbers and the target runs in a comment at the top of `Config/ItemUnlocks.luau`.
- [ ] **Step 3:** If a one-run goal (level 8, kills 500) is not reached in the measured run 1, lower it so the day 1 order of the spec holds.
- [ ] **Step 4:** `lune run tests/ItemUnlocks.spec`, `lune run tests/Missions.spec`: pass. Commit `balance: unlock goals from a measured run`.

### Task 6: Docs

**Files:**
- Modify: `docs/WEAPON_DESIGN.md` ("Unlocking weapons": starting weapons, the goal kinds, the long goals; remove the lines that say Blue, Red, Seal, Wind Ring and Fire Steps are locked for everyone)
- Modify: `docs/ITEM_DESIGN.md` ("Unlocked from the start" and the unlock lines)
- Modify: `docs/WEAPON_CODE.md` (the mission row fields `Weapon`, `Map`, `Reward.Item`, the `deaths` stat, where `weaponLevel` is measured)
- Modify: `DEVELOPMENT.md` (Missions bullet: one line on the new goal kinds, link to WEAPON_CODE.md; no history)

- [ ] **Step 1:** Write the changes; link the spec from WEAPON_DESIGN.md and ITEM_DESIGN.md.
- [ ] **Step 2:** Commit `docs: unlock pacing`.
