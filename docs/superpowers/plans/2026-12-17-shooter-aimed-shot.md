# Shooter Aimed Shot Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

> **Status: done (2026-12-17).** Built and played by the owner. The behaviour changed during their playtests, so the text below is the first plan, not the final design: the final one is in the design doc (the shooter keeps walking and stands only while it attacks, the telegraph is a "!" over its head, `Config.Shooter.Range` replaced `StopRadius`, and an attack starts only within `Range`).

**Goal:** A shooter walks to 22 studs from the nearest player, stands, locks the direction to that player, shows a red lane on the ground, and shoots its arrow along the lane.

**Architecture:** `EnemySim` (pure, Lune-tested) gets a per-kind stop radius in `step` and an aim at the nearest target in `attack`. `EnemyService` passes them in. The client draws the lane in `EnemyRenderController` from the angle the `Shooting` signal already carries. The arrow, `Projectiles` and `BulletController` do not change.

**Tech Stack:** Luau, Rojo, OwlKnit, Lune specs (`lune run tests/EnemySim.spec`), selene, StyLua.

**Spec:** [docs/superpowers/specs/2026-12-17-shooter-aimed-shot-design.md](../specs/2026-12-17-shooter-aimed-shot-design.md)

## Global Constraints

- Edit with the Edit tool, never a scripted replace (MISTAKE.md 23). New asserts in tests carry a message (`assert(cond, "message")`); leave old asserts alone.
- Before any commit run `selene src` and `stylua src`. Do not commit: the owner asks for commits. Never run `rojo serve`.
- Ask the owner before any change in Studio through MCP and before Play. Reading the console is allowed. `StudioMode` stays `Run`. Test with 100 enemies at most.
- The server decides every hit. The lane is a look only; no client number is trusted.
- Shooter is enemy kind `3`. Bullets: `Config.Shooter.Speed` 20, `Life` 4, `HitRadius` 1.5 stay as they are.
- New numbers are proposals in `Config.Shooter`: `StopRadius = 22`.
- Docs are written in English.

## Review Focus

- No living player when an attack would start (all dead, or none yet): no attack starts and no NaN angle is made. Test in Task 1.
- Two or more players: the shooter aims at the one nearest to it, not the first in the list. Test in Task 1.
- A shooter already closer than its stop radius (the player walked up): it does not move and does not back off. Test in Task 1.
- A shooter that dies, or is released, mid wind-up: its lane disappears and the pooled lane does not come back visible. Checked in Task 3.
- A pause during the wind-up: the lane freezes with the attack and does not run out early. Checked in Task 3.

---

### Task 1: EnemySim: a stop radius per kind and an aim at the nearest target

**Files:**
- Modify: `src/ReplicatedStorage/Shared/EnemySim.luau` (`step` at line 286, `attack` at line 339)
- Test: `tests/EnemySim.spec.luau` (shooter block at lines 118 to 146, new asserts after it)

**Interfaces:**
- Produces: `EnemySim.step(sim, dt, tx, tz, targetCount, speeds, stopRadius, crowd?, crowdLimit?, stopRadii: { [number]: number }?)`: an enemy of kind `k` uses `stopRadii[k]` when present, else `stopRadius`.
- Produces: `EnemySim.attack(sim, kind, dt, chance, seconds, release, random, tx: { number }, tz: { number }, targetCount: number)`: `random` is used only for the start chance. A starting attack stores `aims[i] = math.atan2(tz - z, tx - x)` toward the target nearest to that enemy and puts it in `started` as before. With `targetCount == 0` no attack starts (a running one still counts down and shoots).

- [ ] **Step 1: Update the existing shooter test and add the new asserts (they fail first)**

In the shooter block, change `rolls` to `{ 0 }` (one roll: the start) and append `{ 0 }, { 0 }, 1` to every `EnemySim.attack(sh, ...)` call. The shooter stands at (10, 0) and the target at (0, 0), so the aim is pi: replace `math.abs(started[2] - math.pi / 2) < 1e-9` with `math.abs(started[2] - math.pi) < 1e-9`. Then add after the block, each with a message:
  - a stop radius per kind: kind 3 at x=100 and kind 1 at (100, 5), target (0, 0), `step(sim, 1, {0}, {0}, 1, {100, 100, 100}, 0.5, nil, nil, { [3] = 20 })` leaves the shooter at x = 20 and the chaser 0.5 from the target.
  - no retreat: a kind 3 at x=10 with the same call stays at x = 10.
  - nearest target: shooter at (10, 0), targets `{30, 12}`, `{0, 10}`, roll 0: `started[2]` is `math.atan2(10, 2)` within 1e-9 (the second target is nearer).
  - no targets: same shooter, `{}`, `{}`, 0: `#started == 0`.
  - target on the shooter: shooter at (5, 5), target (5, 5): `started[2]` is a finite number (`started[2] == started[2]`).

- [ ] **Step 2: Run the spec and see it fail**

Run: `lune run tests/EnemySim.spec`
Expected: FAIL (an assert message from the new asserts, or the old shooter block, since `attack` still rolls a random angle).

- [ ] **Step 3: Implement both changes in `EnemySim.luau`**

`step`: add the optional last parameter `stopRadii`; inside the loop take `local radius = if stopRadii then (stopRadii[kinds[i]] or stopRadius) else stopRadius` and use it for the stop test and for `dist - radius` (keep the squared-distance test; one `radius * radius` per enemy is fine). Update the comment above `step`.
`attack`: add `tx`, `tz`, `targetCount` at the end; replace `aims[i] = random() * math.pi * 2` with the angle to the nearest target (loop over `targetCount`, squared distances). Start an attack only when `targetCount > 0`. Update the comment above `attack` (the angle is no longer random).

- [ ] **Step 4: Run every spec and see them pass**

Run: `lune run tests/EnemySim.spec` and then `lune run tests/CrowdSim.spec`, `lune run tests/Knockback.spec`, `lune run tests/Lane.spec`
Expected: all four finish with no assert failure.

---

### Task 2: Config and EnemyService: stand at 22 studs, aim at the player

**Files:**
- Modify: `src/ReplicatedStorage/Shared/Config/init.luau` (`Config.Shooter`, line 63 to 76)
- Modify: `src/Server/ServerScriptService/Services/Run/EnemyService.luau` (`EnemySim.step` call at line 506, `_stepBullets` at line 456 and its call at line 530)

**Interfaces:**
- Consumes: the Task 1 signatures of `EnemySim.step` and `EnemySim.attack`.
- Produces: `Config.Shooter.StopRadius: number` (22), `Config.Shooter.LaneColor: Color3` and `Config.Shooter.LaneTransparency: { number }` (the start and the end of the fade, for Task 3). `EnemyService:_stepBullets(dt: number, targetCount: number)`.

- [ ] **Step 1: Add the Config fields and rewrite the comment above `Config.Shooter`**

New comment: a shooter walks to `StopRadius` from the nearest player, stands, locks the direction to that player when an attack starts, shows a red lane and shoots along it (owner, 2026-12-17). Add `StopRadius = 22` (proposal), `LaneColor = Color3.fromRGB(255, 60, 60)` and `LaneTransparency = { 0.85, 0.4 }` (at the start of the attack, at the release; proposal, judged in game). Keep every existing field. Update the `FireEvery` / `AttackSeconds` comments only if they now say "random direction".

- [ ] **Step 2: Wire `EnemyService`**

At module level, next to the other constants: `local STOP_RADII = { [3] = Config.Shooter.StopRadius }`. Pass it as the last argument of the `EnemySim.step(...)` call. Change `_stepBullets(dt)` to `_stepBullets(dt, targetCount)` and pass `self._tx, self._tz, targetCount` to `EnemySim.attack`; the call site passes `n` (the count of living targets already computed in `_tick`). Update the comment above `_stepBullets` ("in a random direction" becomes "along the line to the player it aimed at").

- [ ] **Step 3: Check**

Run: `selene src` and `stylua src` (the second only formats: run `git diff --stat` after and confirm only the files above changed), then `lune run tests/EnemySim.spec`.
Expected: selene reports 0 errors; the spec passes.

- [ ] **Step 4: Read the server side in Studio (ask the owner first)**

With the owner's OK, Play, wait past 60 s (the first shooter, `Config.Shooter.From`), and read the console with `get_console_output`.
Expected: no error or warning from `EnemyService`.

---

### Task 3: Client: the lane on the ground

**Files:**
- Modify: `src/Client/StarterPlayerScripts/Controllers/Run/EnemyRenderController.luau` (`OwlInit` line 81, `_attack` line 217, `_walk` line 226, `_animate` line 231, `_render` line 395)

**Interfaces:**
- Consumes: `Config.Shooter.{ Speed, Life, HitRadius, ReleaseSeconds, LaneColor, LaneTransparency }` and the `Shooting` signal `(id, angle)` pairs already handled by `_attack`; `rig.aim` is already the unit direction `(cos angle, 0, sin angle)`.
- Produces: rig fields `rig.lane: Part?` and `rig.laneLeft: number`; `EnemyRenderController:_takeLane(): Part` and `EnemyRenderController:_dropLane(rig)`. Lanes are pooled in `self._lanes` and live in a workspace folder `Telegraphs`.

- [ ] **Step 1: Build the pool and the lane part**

In `OwlInit`: `self._lanes = {}` (the pool) and a folder `Telegraphs` in workspace, as `BulletController` makes `Bullets`. `_takeLane()` returns a pooled or new Part: anchored, `CanCollide`, `CanQuery`, `CanTouch` false, `CastShadow` false, `Material = Smooth plastic`, `Color = Config.Shooter.LaneColor`, size `(2 * HitRadius, 0.1, Speed * Life)`, parented to the folder.

- [ ] **Step 2: Start, fade and drop the lane**

- `_attack`: after setting `rig.aim` and `rig.attackLeft`, `rig.lane = rig.lane or self:_takeLane()` and `rig.laneLeft = Config.Shooter.ReleaseSeconds`.
- `_animate` (it already gets the paused-aware `dt`): when `rig.lane`, `rig.laneLeft -= dt`; at 0 or less `_dropLane(rig)`, else set `rig.lane.Transparency` by lerping `LaneTransparency[1]` to `[2]` over `ReleaseSeconds`.
- `_dropLane(rig)`: unparent the Part, put it back in `self._lanes`, `rig.lane = nil`. Call it from `_walk` too, so a shooter that is released (killed or stale) or ends its attack never keeps a lane.
- `_render`: for a rig with `rig.lane`, set `rig.lane.CFrame` every frame so the lane follows a pushed shooter: from `at` (with Y 0.15) along `rig.aim`, its middle half the lane length out, `CFrame.lookAt(middle, middle + rig.aim)`.

- [ ] **Step 3: Static check**

Run: `selene src` and `stylua src`.
Expected: 0 errors; `git diff --stat` lists only the files of this plan.

- [ ] **Step 4: Look at it in the game (ask the owner first)**

With the owner's OK, Play (`StudioMode` Run), play past 60 s with `StudioStartAt` unset. Read the console, then check each with a `screen_capture` and a client `execute_luau`:
  - a shooter stops about `Config.Shooter.StopRadius` (22) studs from the character and stands (print the distance of the nearest model in `workspace.Enemies` named like the map's shooter);
  - the red lane appears when the attack starts, points at where the character stood, fades in, and is gone when the arrow leaves; the arrow flies along it;
  - a character that walks off the lane is not hit; one that stands on it loses `Config.Shooter.Damage`;
  - open a level-up or chest during a wind-up: the lane stays and does not run out; kill a shooter mid-attack: its lane disappears;
  - no error in the console, and the FPS with about 100 enemies is as before.
Expected: all true. Report the lane's look (colour, width, 80 studs long) to the owner for judgement; do not tune it without them.

---

### Task 4: Docs

**Files:**
- Modify: `GAME_DESIGN.md` (Enemies section: "fire projectiles in random directions, in a bullet-hell style"; and the Shooter sentence there)
- Modify: `docs/ENEMY_CODE.md` and any other file the grep below finds

- [ ] **Step 1: Find the old rule**

Run: `grep -rniE "random direction|bullet-hell|shooter" GAME_DESIGN.md DEVELOPMENT.md docs/ENEMY_CODE.md docs/MAP_CODE.md`
Expected: a list of lines; read each one.

- [ ] **Step 2: Rewrite them**

Use the Edit tool. New rule, dated (owner, 2026-12-17): a shooter walks to 22 studs from the nearest player and stands, locks the direction to that player, shows a red lane on the ground for the wind-up, and shoots an arrow along the lane; a player who has left the lane is not hit; it does not retreat; the arrow's hit rules are unchanged. Keep "A shooter stops while it draws and shoots (owner, 2026-12-08)". Say that the random direction of 2026-12-08 is replaced.

- [ ] **Step 3: Final check**

Run: `selene src`, `stylua src`, and all four specs of Task 1.
Expected: all pass. Tell the owner the work is not committed, and say which Studio checks of Task 3 were done and which were not.
