# Early-game Balance Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A new player (Starter crest, no upgrades) dies at about 10:00 on Forest, and standing still after about level 5 is no longer safe.

**Architecture:** Enemy numbers in `Config` and a steeper Hp curve in the pure module `Shared/Timeline` carry most of the change. A new `Balance` sheet in `GameData.xlsx`, written by `scripts/make_game_sheets.py`, shows which weapons stand out, and only those are cut after the owner agrees. A dev chat command `/resetupgrades` lets the owner test a run with no upgrades.

**Tech Stack:** Luau (OwlKnit 1.1.2, Rojo), Lune specs, Python 3 + openpyxl.

**Spec:** `docs/superpowers/specs/2026-12-22-early-game-balance-design.md`

## Global Constraints

- Reply to the owner in Thai. Code, comments, commits and docs stay in English, in the repo's plain style.
- Commit and push only when the owner asks. Work on `develop` (no branch, so `rojo serve` keeps running). Before every commit run `selene src` and `stylua src`.
- No Studio change and no Play without asking the owner first. Reading the console through MCP is allowed.
- `--!strict` only in pure Luau files that do not require OwlKnit.
- Server is authoritative: a client-callable method checks the gate on the server, and is rate-limited.
- Every new number is a proposal: say so in its comment.
- Test with at most 100 enemies (`Config.Timeline.PeakCount`).

## Review Focus

- `/resetupgrades` typed by a stranger in a live game: nothing changes and no reply (Task 1 step: stranger gets `""`).
- `/resetupgrades` typed during a run: the saved levels reset, but this run's stats were read at load and stay. The reply says it applies from the next run (Task 1 reply text).
- `/resetupgrades` before the profile has loaded: reply `Data not loaded`, no error (Task 1).
- Grave Hp (`PartyService`, `Timeline.at`) grows with the new curve too: at 20:00 a grave needs 7x `GraveHp`. Check the number in the Balance sheet's enemy table and flag it to the owner if it looks too high (Task 3).
- Map Power on top of the steeper curve: Mage (Power 1.7) at 20:00 is 7 x 1.35 = 9.45x Hp. Show the Mage rows in the sheet (Task 3).

---

### Task 1: Dev command `/resetupgrades`

**Files:**
- Modify: `src/Server/ServerScriptService/Services/Common/PlayerDataService.luau` (next to `AddGold`, about line 305)
- Create: `src/Server/ServerScriptService/Services/Common/DevUpgradeService.luau`
- Create: `src/Client/StarterPlayerScripts/Controllers/Common/DevUpgradeController.luau`
- Modify: `docs/DEV_TOOLS.md` (a line after `/gold`)

**Interfaces:**
- Produces: `PlayerDataService:ResetUpgrades(plr: Player): boolean`: false when the profile is not loaded. Otherwise it sets the saved `Upgrades` to `{}`, pushes `self.Client.Upgrades:SetFor(plr, {})` and returns true. No Gold is given back.
- Produces: `DevUpgradeService.Client:ResetUpgrades(plr: Player): string`: `""` for anyone `Dev.allowed(plr.UserId, DevConfig.Owner, DevConfig.Testers)` refuses; `"Upgrades reset to level 0 (a run in progress keeps its stats until the next run)"` on success; `"Data not loaded"` when `ResetUpgrades` returns false.

- [ ] **Step 1:** Add `PlayerDataService:ResetUpgrades` as above. Read the profile the way `AddGold` does.
- [ ] **Step 2:** Create `DevUpgradeService` by copying the shape of `DevGoldService`: `Dependencies = { "PlayerDataService" }`, `Inbound = { RateLimiter.perPlayer(4, 1, "DevUpgradeService") }`. Leave out `TypeChecker.args`: the method takes no arguments, and a `"number"` check would refuse every call.
- [ ] **Step 3:** Create `DevUpgradeController` by copying the shape of `DevGoldController`: `TextChatCommand` named `DevResetUpgrades`, `PrimaryAlias = "/resetupgrades"`. It calls `self.DevUpgradeService:ResetUpgrades()` and shows a non-empty reply as `[dev] <reply>` in `RBXGeneral`.
- [ ] **Step 4:** Add the `/resetupgrades` line to `docs/DEV_TOOLS.md` in the style of the `/gold` line: owner 2026-12-22, lobby and run, same gate as `/give`, writes the saved data, no Gold back, a run keeps its stats until the next one.
- [ ] **Step 5:** Run `selene src` and `stylua src`. Expected: 0 errors.
- [ ] **Step 6:** Ask the owner before Play. In the lobby (Studio, `StudioMode` = `Run` is the default, so a run is fine too), type `/resetupgrades`. Expected: the `[dev]` reply, and the Upgrades window shows every card at level 0. Read the console with `get_console_output`: no error from either new script.
- [ ] **Step 7:** Commit when the owner asks: `feat: dev command /resetupgrades sets every upgrade back to 0`.

### Task 2: Hp curve that grows faster later in the run

**Files:**
- Modify: `src/ReplicatedStorage/Shared/Timeline.luau:5-23`
- Modify: `src/ReplicatedStorage/Shared/Config/init.luau:53-63` (`Config.Timeline`)
- Test: `tests/Timeline.spec.luau`

**Interfaces:**
- Produces: `Timeline.Config` gains `HpSquare: number`. `Timeline.at(cfg, elapsed)` returns as its Hp multiplier `1 + elapsed * cfg.HpPerSecond + (elapsed * cfg.HpSquare)^2`. Count and damage are unchanged.

- [ ] **Step 1: Update the spec first.** In `tests/Timeline.spec.luau` add `HpSquare = 1 / 600` to `cfg`. Replace the 1800 Hp assertion, and add new assertions with messages (memory rule: a new assert gets a message):

```lua
count, hp, damage = Timeline.at(cfg, 1800)
assert(math.abs(hp - 13) < 1e-9, "hp at 1800 s is 1 + 3 + 3^2") -- was 4 with the straight line
assert(math.abs(damage - 3) < 1e-9, "damage curve unchanged")
local _, hp600 = Timeline.at(cfg, 600)
assert(math.abs(hp600 - 3) < 1e-9, "hp at 600 s is 1 + 1 + 1")
local flat = table.clone(cfg)
flat.HpSquare = 0
local _, hpStraight = Timeline.at(flat, 600)
assert(math.abs(hpStraight - 2) < 1e-9, "HpSquare 0 keeps the old straight line")
```
- [ ] **Step 2:** Run `lune run tests/Timeline.spec`. Expected: FAIL on the 1800 s Hp assertion.
- [ ] **Step 3:** Add `HpSquare: number` to the `Config` type and the square term to `Timeline.at`. In `Config.Timeline` add `HpSquare = 1 / 600, -- Hp also grows by (seconds * HpSquare)^2: x3 at 10:00, x7 at 20:00 (owner's 10:00 target, 2026-12-22; proposal)`.
- [ ] **Step 4:** Run `lune run tests/Timeline.spec` and `lune run tests/RealConfig.spec`. Expected: `Timeline ok`, and RealConfig passes.
- [ ] **Step 5:** Commit when the owner asks: `feat: enemy Hp grows faster later in the run`.

### Task 3: Enemy numbers and the Balance sheet

**Files:**
- Modify: `src/ReplicatedStorage/Shared/Config/init.luau` (`Config.Enemy.Hp`, `Config.Enemy.ContactDps`, `Config.Timeline.StartCount`)
- Modify: `scripts/make_game_sheets.py`
- Modify: `DEVELOPMENT.md` (Layout line for `spreadsheets/`), `GAME_DESIGN.md` (Run loop, Timeline)

**Interfaces:**
- Consumes: `Config.Timeline.HpSquare` from Task 2.
- Produces: sheet `Balance` in `spreadsheets/GameData.xlsx`, and the function `hp_mult(t: float) -> float` in the script: the Python twin of `Timeline.at`'s Hp multiplier, read from `Config.Timeline`.

- [ ] **Step 1: Enemy numbers** (all proposals, comment each with "owner's 10:00 target, 2026-12-22"):
  - `StartCount` 60 to 25
  - `Hp` `{ 20, 1500, 20, 500000, 0, 300, 300 }` to `{ 25, 1500, 25, 500000, 0, 300, 300 }`
  - `ContactDps` `{ 1, 10, 1, 200, 0, 4, 4 }` to `{ 4, 10, 4, 200, 0, 8, 8 }`
  
  Run `lune run tests/RealConfig.spec` and `lune run tests/Timeline.spec`. Expected: both pass.
- [ ] **Step 2: Read Config in the script.** Add helpers that read `Config.Timeline` (`HpPerSecond`, `HpSquare`, `DamagePerSecond`), `Config.Enemy` (`Hp`, `ContactDps`, `HpShare`) and each `Config/Maps/*.luau` `Power`. Evaluate `1 / 600` style values. Reuse `fields`, `num` and the regex style already in the file. Add `hp_mult(t)` and `damage_mult(t)` with the same formulas as `Timeline.at`. Multiply by the map's Hp bonus `1 + (Power - 1) * HpShare` (Shared/Difficulty) and its damage bonus `Power`.
- [ ] **Step 3: `HITS` table.** Hits one enemy standing in the area takes from one use, at level L. Each entry gets a one-line reason in a comment:
  - default 1
  - Blue: `Rounds`
  - Seal: `Duration / Tick`
  - PrismBeam: `(Duration + PerLevel.Duration * (L - 1)) / Tick`
  - VoidOrb: `Duration / Tick` ticks of `Damage`, plus the burst of `BlastMult` times `Damage`. Count the burst as `BlastMult` hits.
  - GaleRing: 2 (out and back)
  - EmberSteps: 1 per `Cooldown`, standing in a patch
  
  Lightning, Kunai Fan, Cannon and Pistol are 1: one enemy is hit by one strike, lane or bullet. Kunai lanes that overlap near the player are ignored, and the sheet's note says so.
- [ ] **Step 4: Sheet `Balance`**, written with the existing `sheet()` helper. Three blocks, in one sheet or three sheets named `Balance enemies`, `Balance weapons`, `Balance hits` (builder's call; keep the look of the other sheets):
  - enemies: map, kind (chaser, shooter, miniboss, boss, grave), then Hp at minutes 0, 2, 5, 10, 15, 20, 25, then contact damage per second at the same minutes
  - weapons: weapon, level 1 to 5, damage per hit, cooldown (floored at 0.05 like `weapons()`), hits per use, damage per second on one enemy (`damage * hits / cooldown`). No items, upgrades or crest.
  - hits to kill a Forest chaser: weapon and level (1 and 5), then `ceil(chaser Hp at minute m / damage per hit)` for each minute
  
  The evolved weapons (`MaxLevel = 1`) show only level 1.
- [ ] **Step 5:** Run `python scripts/make_game_sheets.py`. Check it with a short openpyxl read (a one-off script in the scratchpad, not the repo). Expected: Forest chaser Hp at minute 10 is `75` (25 x 3) and at minute 20 is `175` (25 x 7). Mage chaser at minute 20 is `236.25` (25 x 7 x 1.35). Whip level 1 damage per second is `14 / 1.1`, about `12.7`.
- [ ] **Step 6: Docs.** In `DEVELOPMENT.md` Layout, change the `spreadsheets/` line so it also names the Balance sheet. In `GAME_DESIGN.md`, Run loop, Timeline: a new player without upgrades should die at about 10:00 on Forest (owner, 2026-12-22), and enemy Hp grows faster later in the run (3x at 10:00, 7x at 20:00, proposal).
- [ ] **Step 7:** Run `selene src` and `stylua src`. Commit when the owner asks: `feat: tougher early enemies and a Balance sheet`.

### Task 4: Cut the weapons that stand out (owner decides)

**Files:**
- Modify: only the `src/ReplicatedStorage/Shared/Config/Weapons/<Id>.luau` files the owner agrees to
- Modify: `spreadsheets/GameData.xlsx` (rewritten)

**Interfaces:**
- Consumes: the `Balance` sheet from Task 3.

- [ ] **Step 1:** From the sheet, list the non-evolved weapons whose level 5 damage per second on one enemy is more than 1.5 times the group's median, or that kill a Forest chaser in 1 hit at minute 10 at level 1. Check Kunai Fan (range 90 since 2026-12-22) and Meteor Staff first.
- [ ] **Step 2:** Bring the owner, in Thai, a short table: weapon, the number that stands out, and the proposed new `Damage` or `PerLevel.Damage`. Wait for the answer. Change nothing before it.
- [ ] **Step 3:** Change only what the owner approved, with a comment `(owner, 2026-12-22: was X)`. Run `python scripts/make_game_sheets.py`, then `lune run tests/RealConfig.spec`. Expected: pass.
- [ ] **Step 4:** Commit when the owner asks: `feat: weaker <weapons> after the balance table`.

### Task 5: Playtest against the 10:00 target

**Files:** none, unless the test asks for a number change. Then go back to the Task 3 or Task 4 file and rewrite the sheet.

- [ ] **Step 1:** Ask the owner before Play. Workspace: `StudioMode` = `Run` (the default), no `StudioStartAt`, no `StudioFullLoadout`, Starter crest equipped. The owner types `/resetupgrades` first (agreed 2026-12-22).
- [ ] **Step 2:** The owner plays a normal run on Forest; read `get_console_output` for errors. Pass:
  - after about level 5, standing still for 30 seconds clearly loses Hp
  - the run ends at about 8 to 12 minutes
- [ ] **Step 3:** If it misses, propose one change at a time to the owner (`StartCount`, `ContactDps[1]`, `Hp[1]` or `HpSquare` first), apply it, rewrite the sheet, and play again.
- [ ] **Step 4:** Record the result and the final numbers in the spec's Status line. Commit when the owner asks.
