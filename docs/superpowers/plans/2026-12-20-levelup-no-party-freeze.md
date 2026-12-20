# Level-up without freezing the party: Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** In a run with 2 or more living players, a level-up stops only the chooser; everyone else keeps playing.

**Architecture:** `LevelUpService` stops using the global `RunDirector:Pause()` when more than one player lives. It anchors the chooser and asks `PartyService` to shield them (no contact or arrow damage). When the choice ends it pushes the horde off them (a new push-only `EnemyService` method) and keeps the shield for a short grace. With one living player the existing global pause is unchanged. `ChestService` does not open a chest while a choice is open.

**Tech Stack:** Luau, Rojo, OwlKnit 1.1.2 (Services), Lune (specs), selene, StyLua.

**Spec:** [docs/superpowers/specs/2026-12-20-levelup-no-party-freeze-design.md](../specs/2026-12-20-levelup-no-party-freeze-design.md)

## Global Constraints

- Server-authoritative: the shield, anchor and push are server-side only. No new Client method or Signal, so no new TypeChecker or RateLimiter entry.
- `ChooseSeconds` stays 10. New numbers (proposals): `Config.LevelUp.PushRadius = 18` studs, `Config.LevelUp.GraceSeconds = 2`.
- A boss, a miniboss and Death are never pushed: use `Config.Enemy.Heavy`, as `HitCircle` does.
- With exactly one living player (solo, or the rest are graves) the existing global `Pause()` path stays as it is.
- A chest (boss drop) still pauses the whole party; chests are out of scope (owner, 2026-12-20: "look at it later").
- State read by a character or player hook is made at module level, not in `OwlInit` (MISTAKE 3). Reset Character is tested (MISTAKE 4). Party rules are tested with 3 players (MISTAKE 10).
- Use `Edit` on source; Lune cannot load `Config/init.luau` (it uses `script`), so no Lune spec covers this change. Verification is `selene src`, `stylua src` and the Studio checks in Task 5, which need the owner's OK before any Play.
- Work on `develop` (small task, owner rule 2026-12-08). Commit and push only when the owner asks; before a commit run `selene src` and `stylua src`. Never start `rojo serve`.

## Review Focus

Failure modes the spec implies that a first look would miss, most likely first. Each has its check in the task named.

1. The chooser is left anchored or shielded for good (disconnect, run ends, Reset Character, chained level-ups). Task 4 releases on every path; Task 5 check 4 and 3.
2. The chooser dies in the pile the moment they are released, at 100 enemies. Task 5 check 2.
3. A boss stands next to the chooser: it must not be pushed and must not hurt the chooser. Task 5 check 2.
4. A chest is touched while a choice is open: it opens afterwards, never during. Task 5 check 5.
5. XP fills during a choice, so several level-ups queue: each living player gets their turn and the shield never has a gap between two choosers. Task 5 check 3.

---

### Task 1: Config numbers

**Files:**
- Modify: `src/ReplicatedStorage/Shared/Config/init.luau:216-219` (`Config.LevelUp`)

**Interfaces:**
- Produces: `Config.LevelUp.PushRadius: number` (18), `Config.LevelUp.GraceSeconds: number` (2). Later tasks read them.

- [ ] **Step 1: Add the two fields to `Config.LevelUp`**, each with a one-line comment: `PushRadius` = studs; non-boss enemies inside it are pushed out by that many studs when a party choice ends; `GraceSeconds` = seconds the chooser stays unhurtable after choosing. Mark both "proposal, owner 2026-12-20".
- [ ] **Step 2: Verify the file still parses.** Run: `stylua --check src/ReplicatedStorage/Shared/Config/init.luau` and `selene src`. Expected: no output / no new warnings.

### Task 2: Per-player shield in PartyService

**Files:**
- Modify: `src/Server/ServerScriptService/Services/Run/PartyService.luau` (fields near line 29-37, `OwlOnPlayerRemoving` near line 241, `_tick` lines 283-343)

**Interfaces:**
- Produces: `PartyService:Shield(plr: Player, untilClock: number?)`. While `os.clock() < untilClock` the player takes no contact damage and no arrow damage and gets no Hurt effect. `nil` clears it. `math.huge` means until cleared.

- [ ] **Step 1: Add `PartyService._shield = {}` (Player -> os.clock() the shield ends)** next to the other module-level fields, with a comment; clear `self._shield[plr] = nil` in `OwlOnPlayerRemoving` beside `self._hurtAt[plr] = nil`.
- [ ] **Step 2: Add `PartyService:Shield(plr: Player, untilClock: number?)`** after `Heal`; it sets `self._shield[plr] = untilClock`.
- [ ] **Step 3: In `_tick`'s per-player loop**, keep calling `ContactDamage` and `TakeBulletHits` (an arrow that reaches a shielded player must still be taken out of the sky), then set both `dps` and `hits` to 0 when `now < (self._shield[plr] or 0)`. HP regen (NoodleBowl) and everything else stays. Because `dps` and `hits` are 0 the existing Hurt line does not fire.
- [ ] **Step 4: Replace the stale comment** at the top of `_tick`'s inactive branch ("Players other than the chooser still walk in a level-up pause: keep checking the arena edge.") with what is true now: the branch runs during a global pause (solo level-up or chest), when everyone is anchored; the edge check is still kept for a character made during it.
- [ ] **Step 5: Verify.** Run: `stylua src` then `selene src`. Expected: no new warnings. (Behaviour is checked in Task 5.)

### Task 3: A push-only method on EnemyService

**Files:**
- Modify: `src/Server/ServerScriptService/Services/Run/EnemyService.luau` (add after `HitCircle`, line ~240)

**Interfaces:**
- Produces: `EnemyService:PushAway(x: number, z: number, radius: number, distance: number)`. Every enemy within `radius` of (x, z) that is not in `Config.Enemy.Heavy` is pushed `distance` studs away from the point, over `Config.Knockback.Seconds`. No damage, no kill, no return value.

- [ ] **Step 1: Implement `EnemyService:PushAway`** the way `HitCircle` starts: clear `self._seen`, `EnemySim.addInCircle(sim, x, z, radius, idx, 0, seen)` into `self._hitIdx`, then `EnemySim.knockAway(sim, idx, n, x, z, distance, Config.Knockback.Seconds, Config.Enemy.Heavy)`. Do not call `_strike`.
- [ ] **Step 2: Verify.** Run: `stylua src` then `selene src`. Expected: no new warnings. (`EnemySim.knockAway` is already covered by `tests/Knockback.spec`; run `lune run tests/Knockback.spec` and `lune run tests/EnemySim.spec` to show they still pass; Expected: both exit 0.)

### Task 4: The party mode in LevelUpService, and the chest wait

**Files:**
- Modify: `src/Server/ServerScriptService/Services/Run/LevelUpService.luau` (header comment 16-19, `_begin` 82-143, `_resolve` 145-152, new hook and `IsChoosing`)
- Modify: `src/Server/ServerScriptService/Services/Run/ChestService.luau` (`Dependencies` line 14, `OwlInit`, `_tick` before the chest loop at line 77)

**Interfaces:**
- Consumes: `Config.LevelUp.PushRadius`, `Config.LevelUp.GraceSeconds` (Task 1); `PartyService:Shield(plr, untilClock?)` (Task 2); `EnemyService:PushAway(x, z, radius, distance)` (Task 3).
- Produces: `LevelUpService:IsChoosing(): boolean` (true while any choice is open, either mode). `self._current` gains a field `party: boolean`.

- [ ] **Step 1: Add `"EnemyService"` to `LevelUpService` `Dependencies`** and `self.EnemyService = Owl.GetService("EnemyService")` in `OwlInit`. (It does not create a cycle: `EnemyService` does not depend on `LevelUpService`.)
- [ ] **Step 2: In `_begin`, decide the mode** from the `alive` table already built in the loop: `party = (number of true entries) > 1`. In the branch that opens a choice, store `party` in `self._current`; when `party` call `self:_hold(plr)`, otherwise call `self.RunDirector:Pause()` as now. Everything else in that branch (Choosing, Offered, `return`) is unchanged.
- [ ] **Step 3: Add `LevelUpService:_hold(plr: Player)`**: anchor their `HumanoidRootPart` (if any) and `self.PartyService:Shield(plr, math.huge)`.
- [ ] **Step 4: Add `LevelUpService:_release(plr: Player)`**: unanchor their root if any; if the root exists, `self.EnemyService:PushAway(pos.X, pos.Z, Config.LevelUp.PushRadius, Config.LevelUp.PushRadius)` (each enemy moves `PushRadius` studs, so none stays inside the radius); then `self.PartyService:Shield(plr, os.clock() + Config.LevelUp.GraceSeconds)`. Print one `[LevelUpService]` line in `_hold` and `_release` (player name, party mode) so Task 5 can read the console.
- [ ] **Step 5: In `_resolve`**, call `self:_release(c.plr)` when `c.party`, before `self:_begin(nil)`. Do not change the order of the rest. In `OwlOnPlayerRemoving`, the chooser has left: nothing to release (their character is gone and `PartyService` clears the shield).
- [ ] **Step 6: Add `LevelUpService:OwlOnCharacterAdded(plr: Player, char: Model)`** (runs before `OwlInit`, so read `self._current` only, which is nil-safe): if `self._current` is open for `plr` with `party` true, wait for `HumanoidRootPart` (5 s, as `RunDirectorService:OwlOnCharacterAdded` does) and anchor it again. A Reset Character during a choice must not free the chooser.
- [ ] **Step 7: Add `LevelUpService:IsChoosing(): boolean`** returning `self._current ~= nil`.
- [ ] **Step 8: Update the file's header comment** (lines 16-19: it says the whole game pauses): party of 2+ stops only the chooser; one living player keeps the global pause; Auto level-up sentence stays.
- [ ] **Step 9: In `ChestService`**, add `"LevelUpService"` to `Dependencies`, `self.LevelUpService = Owl.GetService("LevelUpService")` in `OwlInit`, and in `_tick` right before the `for _, chest in self._chests do` loop: `if self.LevelUpService:IsChoosing() then return end` with a comment (the chest stays on the ground and opens after the choice).
- [ ] **Step 10: Verify.** Run: `stylua src` then `selene src`. Expected: no new warnings. Read the Output of the first Play in Task 5 for `attempt to index nil` (MISTAKE 3 and 33).

### Task 5: Studio checks, docs, commit

**Files:**
- Modify: `GAME_DESIGN.md` (the paragraph "The game pauses for everyone while that player chooses ..." under "Co-op: shared XP and level-ups"; the Run clock HUD line "It stands still while a level-up or chest pauses the run"; the Pickups line "A level-up or chest pause holds the timers" if it still reads as always true)
- Modify: `docs/superpowers/specs/2026-12-20-levelup-no-party-freeze-design.md` (first line status: "Built" with the date; add the one decision this plan made: the push distance equals `PushRadius`)

**Interfaces:** none.

- [ ] **Step 1: Ask the owner for OK to Play in Studio** (say: Play in Studio, 2 test players; `StudioMode` stays `Run`; `StudioStartAt` and `rojo serve` are the owner's). Do not Play before the answer.
- [ ] **Step 2: Two players, about 100 enemies** (let the run reach the peak, or set `StudioStartAt`). While A chooses: B walks, enemies move, the run clock counts up, B's weapons fire; A's character does not move and A's HP does not fall; the console shows the `[LevelUpService]` hold line. After A chooses: enemies near A have been pushed out, A walks free and A's HP after 5 seconds is within a few points of before; a boss next to A at that moment was not pushed and did not hurt A. Expected: all true.
- [ ] **Step 3: Three players, chained level-ups** (let XP fill during a choice, or use a lot of gems): the rotation gives each living player one turn at a time; after the last choice `Anchored` of every `HumanoidRootPart` is false and the shields are gone (no player is unhurtable after 2 seconds). Expected: true.
- [ ] **Step 4: Edge paths:** the chooser presses Reset Character during their choice (they stay still; after the choice they are free or a grave as a death today); the chooser disconnects (the next living player is offered the choice, nobody else is anchored); the run ends during a choice (no error in the Output); Auto level-up switched on during a choice (it resolves at once and releases). Expected: no player left anchored, no error.
- [ ] **Step 5: A chest** touched during a choice opens only after the choice ends. Expected: true.
- [ ] **Step 6: One player** (a solo Play): a level-up freezes everything as before (the `Paused` property is true, the clock stops). Expected: unchanged.
- [ ] **Step 7: Update the docs** listed in Files to say what is built, with "(owner, 2026-12-20)" and "chests still pause the whole party".
- [ ] **Step 8: Report the results to the owner**, including anything not checked (frame rate with a big pile; "Known side effect" in the spec: enemies drawn to the standing chooser). When the owner asks for a commit: run `selene src` and `stylua src`, `git add` the files this plan changed, and commit on `develop` with a message ending in the attribution line the session gives.
