# Weapon Unlock Missions Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Pistol, Blue and Red start locked and are unlocked by single-run missions; a locked weapon is never offered on a level-up.

**Architecture:** A missions table (`Config/Missions.luau`) and pure rules (`Shared/Missions.luau`). A run Service checks the party's stats twice a second and saves each finished mission in the player's profile; unlocked weapons are worked out from the finished missions.

**Tech Stack:** Luau, OwlKnit 1.1.2, OwlData (ProfileStore), stud-ui kit (`Shared/KitUI`), Lune specs.

**Spec:** `docs/superpowers/specs/2026-12-14-weapon-unlock-design.md`

## Global Constraints

- Starting weapons: `Katana`, `Lance`, `Lightning`.
- Missions: `UnlockPistol` survive 300, `UnlockBlue` level 10, `UnlockRed` kills 1000. A mission id is saved in player data and is never renamed.
- The server decides everything; the client only shows state.
- Every player in the run gets a finished mission, alive or dead.
- `survive` counts `RunDirectorService:PlayedSeconds()`, so a `StudioStartAt` jump unlocks nothing.
- Before any commit: `selene src` (0 errors) and `stylua src`.
- Commit only when the owner has asked for commits; otherwise skip the commit steps and say so.
- Ask the owner before any Studio change through MCP and before pressing Play.
- Work on `feature/weapon-unlock` cut from `develop`. Ask the owner to stop `rojo serve` before the `git checkout`, and to start it again after.

## Review Focus

1. A save made before this feature (no `Missions` key): the first unlock is written and still there on the next join. (Task 4)
2. A saved mission id that is no longer in the table: ignored, no error. (Task 1)
3. Several goals reached in the same check: all are completed. (Task 1)
4. A held weapon that is locked (Pistol Kit): it is still upgraded on level-up. (Task 1)
5. A goal reached before the player's data has loaded: not lost, completed on a later check. (Task 2: `CompleteMission` returns false and the next check tries again)

---

### Task 1: Mission rules and data

**Files:**
- Create: `src/ReplicatedStorage/Shared/Missions.luau`
- Create: `src/ReplicatedStorage/Shared/Config/Missions.luau`
- Modify: `src/ReplicatedStorage/Shared/Config/init.luau` (`Config.Unlocked`, a `Config.Missions` line, `Config.validate`)
- Test: `tests/Missions.spec.luau`

**Interfaces:**
- Produces, in `Shared/Missions` (`--!strict`, no Roblox APIs):
  - `export type Mission = { Goal: string, Value: number, Reward: { Weapon: string } }`
  - `Missions.met(missions: { [string]: Mission }, stats: { [string]: number }): { string }` (sorted ids whose `stats[Goal] >= Value`)
  - `Missions.weapons(start: { string }, done: { [string]: boolean }, missions): { string }` (`start` in order, then the rewards of done missions in order of mission id, no duplicates, unknown ids ignored)
  - `Missions.describe(mission: Mission): string`
  - `Missions.validate(missions, rules: { weapons: { [string]: any }, start: { string }, kits: { [string]: { Free: boolean?, Weapon: string } } })` (errors on a bad table)
- Produces: `Config.Missions` (the table), `Config.Unlocked.Weapons` = the starting three.

- [ ] **Step 1: Write the failing spec**

```lua
local Missions = require("../src/ReplicatedStorage/Shared/Missions")
local OfferRoll = require("../src/ReplicatedStorage/Shared/OfferRoll")
local real = require("../src/ReplicatedStorage/Shared/Config/Missions")

local missions = {
	A = { Goal = "survive", Value = 300, Reward = { Weapon = "Pistol" } },
	B = { Goal = "level", Value = 10, Reward = { Weapon = "Blue" } },
	C = { Goal = "kills", Value = 1000, Reward = { Weapon = "Red" } },
}

assert(#Missions.met(missions, { survive = 299, level = 9, kills = 999 }) == 0, "one short meets nothing")
local met = Missions.met(missions, { survive = 300, level = 10, kills = 1000 })
assert(table.concat(met, ",") == "A,B,C", "every goal reached in one check, sorted")

local start = { "Katana", "Lance", "Lightning" }
assert(table.concat(Missions.weapons(start, {}, missions), ",") == "Katana,Lance,Lightning", "new data")
local got = Missions.weapons(start, { C = true, A = true, Gone = true }, missions)
assert(table.concat(got, ",") == "Katana,Lance,Lightning,Pistol,Red", "rewards by mission id, unknown id ignored")
assert(#start == 3, "the starting list is not changed")

assert(Missions.describe(missions.A) == "Survive 5:00", "survive text")
assert(Missions.describe(missions.B) == "Reach party level 10", "level text")
assert(Missions.describe(missions.C) == "Defeat 1000 enemies in one run", "kills text")

local rules = {
	weapons = { Katana = {}, Lance = {}, Lightning = {}, Pistol = {}, Blue = {}, Red = {} },
	start = start,
	kits = { Broken = { Free = true, Weapon = "Katana" }, Pistol = { Weapon = "Pistol" } },
}
Missions.validate(missions, rules)
Missions.validate(real, rules)
local function refused(row: any, kits: any?): boolean
	return not pcall(Missions.validate, { X = row }, { weapons = rules.weapons, start = start, kits = kits or rules.kits })
end
assert(refused({ Goal = "nope", Value = 1, Reward = { Weapon = "Blue" } }), "unknown goal")
assert(refused({ Goal = "kills", Value = 0, Reward = { Weapon = "Blue" } }), "value 0")
assert(refused({ Goal = "kills", Value = 1, Reward = { Weapon = "Nope" } }), "unknown weapon")
assert(refused({ Goal = "kills", Value = 1, Reward = { Weapon = "Katana" } }), "a starting weapon as a reward")
assert(refused(missions.A, { K = { Free = true, Weapon = "Blue" } }), "a free kit with a locked weapon")

-- a held weapon that is locked (Pistol Kit) is still upgraded
local offers = OfferRoll.candidates("weapon", { { id = "Pistol", level = 1 } }, start, 6, function()
	return 5
end)
assert(offers[1].id == "Pistol" and offers[1].level == 2, "held and locked: upgraded")

print("Missions ok")
```

- [ ] **Step 2: Run** `lune run tests/Missions.spec`. Expected: FAIL, the module is not found.
- [ ] **Step 3: Implement** `Shared/Missions.luau` and `Config/Missions.luau` (the three rows of Global Constraints). `describe` formats `survive` as minutes and two-digit seconds.
- [ ] **Step 4: Wire Config.** Set `Config.Unlocked.Weapons = { "Katana", "Lance", "Lightning" }`; its comment says these are the weapons a new player starts with. Add `Config.Missions = require(script.Missions)`. In `Config.validate`, call `require(script.Parent.Missions).validate(Config.Missions, { weapons = Config.Weapons, start = Config.Unlocked.Weapons, kits = Config.Kits })`, with the require at the top beside `MapUnlock`.
- [ ] **Step 5: Run** `lune run tests/Missions.spec` and `lune run tests/OfferRoll.spec`. Expected: `Missions ok` and the OfferRoll spec passes.
- [ ] **Step 6: Commit** `feat: mission rules and the starting weapons`

---

### Task 2: Save, check and offer

**Files:**
- Modify: `src/Server/ServerScriptService/Services/Common/PlayerDataService.luau`
- Create: `src/Server/ServerScriptService/Services/Run/MissionService.luau`
- Modify: `src/Server/ServerScriptService/Services/Run/XpService.luau`
- Modify: `src/Server/ServerScriptService/Services/Run/LevelUpService.luau` (dependencies, the weapon pool in `_begin`)

**Interfaces:**
- Consumes: `Missions.met`, `Missions.weapons`, `Config.Missions`, `Config.Unlocked.Weapons`; `RunDirectorService:PlayedSeconds()`, `:OnPayout(hook)`; `EnemyService:Kills()`.
- Produces:
  - `PlayerDataService:UnlockedWeapons(plr: Player): { string }` (the starting weapons while the data is not loaded)
  - `PlayerDataService:CompleteMission(plr: Player, id: string): boolean` (true only when it was newly saved)
  - `PlayerDataService.Client.Missions`: property, sorted ids of the finished missions
  - `XpService:Level(): number`
  - `MissionService.Client.Completed`: signal `(missionId: string)`, to that player

- [ ] **Step 1: PlayerDataService.** Add `schema.Missions = {}`, the property (published in `_publish` and on completion), and the two methods, following `Unlock` and `Maps`. Update the rate limit comment from 5 to 6 Properties and the header comment on what the profile holds.
- [ ] **Step 2: XpService** `Level()` returns `self._level`.
- [ ] **Step 3: MissionService.** `Dependencies = { "RunDirectorService", "XpService", "EnemyService", "PlayerDataService" }`. One local function checks one player: `Missions.met` with `{ survive = PlayedSeconds(), level = Level(), kills = Kills() }`, and for each id `if CompleteMission(plr, id)` then print `[MissionService] completed user=<id> mission=<id>` and `self.Client.Completed:Fire(plr, id)`. Run it for every player with `Owl.Util.Scheduler:Every(0.5, ..., { BudgetCost = 0.1 })`, and for one player from `RunDirector:OnPayout`.
- [ ] **Step 4: LevelUpService.** Add `PlayerDataService` to `Dependencies` and `OwlInit`; loop over `self.PlayerDataService:UnlockedWeapons(plr)` in place of `Config.Unlocked.Weapons`.
- [ ] **Step 5: Run** `stylua src`, `selene src`. Expected: 0 errors, no new warnings (5 are already in `KitUI.luau`).
- [ ] **Step 6: Commit** `feat: missions unlock weapons`

---

### Task 3: Toast and the Weapons window

**Files:**
- Create: `src/Client/StarterPlayerScripts/Controllers/Run/MissionController.luau`
- Create: `src/Client/StarterPlayerScripts/Controllers/Lobby/WeaponController.luau`

**Interfaces:**
- Consumes: `MissionService.Completed`, `PlayerDataService.Missions`, `Config.Missions`, `Config.Unlocked.Weapons`, `Missions.weapons`, `Missions.describe`.

- [ ] **Step 1: Load the `stud-ui` skill** (DEVELOPMENT.md "UI").
- [ ] **Step 2: MissionController.** In `OwlStart`: `GameStyle.use()`, then on `Completed` call `K.toast("Unlocked <weapon>!", "good")`.
- [ ] **Step 3: WeaponController**, built like `MapController`: screens `WeaponHud` (5) and `WeaponWindows` (20), `K.window(wins, "Weapons", "Weapons", 0.6, 1.2, { color = palette.red })`, a `K.list`, rebuilt when `Missions` changes. One `K.row` per weapon of `Missions.weapons(start, <every mission done>, Config.Missions)`, in that order: the weapon's `Icon` and name, `detail = "Unlocked"` or `"Locked: <describe>"` with `detailKind = "bad"`, no action. Tile: `K.tile(hud, "Weapons", { slot = 2, caption = "Weapons", icon = Config.Weapons.Katana.Icon, ... })`, then move it to the right edge keeping the Y that slot 2 gave it: `AnchorPoint (1, 0.5)`, `Position = UDim2.new(1, -14, tile.Position.Y.Scale, 0)` (it then sits under Upgrades).
- [ ] **Step 4: Run** `stylua src`, `selene src`. Expected: 0 errors.
- [ ] **Step 5: Commit** `feat: weapons window and unlock toast`

---

### Task 4: Studio check and docs

**Files:**
- Modify: `GAME_DESIGN.md` (the status line; the unlock bullet under Weapons)
- Modify: `DEVELOPMENT.md` (a "Missions" line under Adding code: the table, the rules module, the spec, how to test)

- [ ] **Step 1: Ask the owner** to allow Play, two temporary file edits, and `StudioMode = "Lobby"` for one check.
- [ ] **Step 2: Temporary test values** (never committed): in `Config/Missions.luau` rename `UnlockBlue` to `TestBlue` with `Value = 2`; in `LevelUpService._begin` print the chooser's weapon pool. A `Test` id keeps the owner's real missions unfinished: once the row is renamed back the saved id is ignored.
- [ ] **Step 3: Play a run.** Expected: the first weapon pool printed is `Katana, Lance, Lightning`; at party level 2 the console logs `completed ... mission=TestBlue`, the toast "Unlocked Blue!" shows (screen capture), and the next pool printed has `Blue`. No new warning in the console.
- [ ] **Step 4: Lobby check** with `StudioMode = "Lobby"`: keep the `TestBlue` row for this check, open the Weapons window. Expected: Blue reads "Unlocked" (the save from Step 3 was read back), Pistol "Locked: Survive 5:00", Red "Locked: Defeat 1000 enemies in one run"; the tile does not overlap another button. Then set `StudioMode` back to `Run`.
- [ ] **Step 5: Restore** both temporary edits and run `git diff` to confirm neither is left. Run `lune run tests/Missions.spec`.
- [ ] **Step 6: Update the docs** and, if a mistake was fixed on the way, add it to `MISTAKE.md`.
- [ ] **Step 7: Commit** `docs: weapon unlock missions`
