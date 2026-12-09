# Pulse Weapon and Knockback Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A weapon, Pulse, that every few seconds sends a ring out from the player, damages everything inside once and pushes it away in a short slide.

**Architecture:** `EnemySim` gets a fading push (three arrays and two pure functions). `Loadout.weaponStats` returns the weapon's `Radius` and `Knockback`. `EnemyService:HitCircle` pushes then strikes, `WeaponService` calls it for a weapon with a `Radius`, and `WeaponFxController` draws the ring from the `Fired` packet.

**Tech Stack:** Luau, OwlKnit 1.1.2, Rojo, Lune specs.

**Spec:** [2026-12-09-pulse-weapon-design.md](../specs/2026-12-09-pulse-weapon-design.md)

## Global Constraints

- The server decides who is hit, the damage and the push; the client only draws the ring (spec Goals).
- Pulse numbers (proposals, all in `Config`): `Damage = 10`, `Cooldown = 3`, `Radius = 8`, `Knockback = 6` studs, `PerLevel = { Damage = 5, Cooldown = -0.25, Radius = 1 }`; the slide takes `Config.Knockback.Seconds = 0.25`. Level 5: a pulse every 2 s, radius 12.
- Bosses (`kind == 2`) take damage but are never pushed. Reach grows the radius (`ReachScale`, default 1) and leaves the knockback distance alone.
- Like the other weapons the pulse fires, and starts its cooldown, only when it hit something.
- Branch `feature/pulse-weapon` from `develop`. Ask the user to stop `rojo serve` before the checkout and to start it and reconnect Studio after. Claude never starts it.
- Run `selene src` and `stylua src tests` before every commit. Do not push unless asked.
- Ask the user before changing anything in Studio and before pressing Play. Test with 200 enemies at most (`Config.Timeline.PeakCount`).
- New Lune specs use `assert(cond, "message")`. A test value in `Config` is never committed (MISTAKE.md 5): restore it with `git checkout -- <file>` or by hand.

## Review Focus

- An enemy at exactly the player's position is pushed in some direction, never NaN (`knockAway`, Task 1).
- An enemy killed by the pulse that also pushed it is removed with no stale index: the push happens before `_strike` (Task 3, checked in the Studio gate).
- `dt` longer than the time left of a slide ends it exactly at the full distance, not past it (Task 1).
- `remove` moves the last enemy's push into the freed slot, and `spawn` starts with none (Task 1).
- A boss inside the radius is damaged and stays where it is (Task 3 gate).
- A paused run (level-up, chest) freezes a slide in place and nothing jumps when it ends (Task 5 gate, MISTAKE.md 8).
- A shooter in the middle of its attack is pushed and still releases its arrow (Task 5 gate).

---

### Task 1: The push in `EnemySim`

**Files:**
- Modify: `src/ReplicatedStorage/Shared/EnemySim.luau`
- Create: `tests/Knockback.spec.luau`

**Interfaces:**
- Produces, in `EnemySim`:
  - `Sim` gains `kvx: { number }`, `kvz: { number }` (the push velocity now, studs/s) and `kbs: { number }` (seconds left; 0 or nil is none), all set to 0 in `spawn` and carried by `remove`.
  - `EnemySim.knock(sim: Sim, i: number, ux: number, uz: number, distance: number, seconds: number)`: `(ux, uz)` is a unit vector. The enemy slides `distance` studs along it in `seconds`, the speed falling evenly to 0.
  - `EnemySim.knockAway(sim: Sim, idx: { number }, n: number, x: number, z: number, distance: number, seconds: number, immuneKind: number)`: for each of the first `n` indices in `idx` whose kind is not `immuneKind`, calls `knock` along the line from `(x, z)` to the enemy; an enemy at exactly `(x, z)` goes along +x.
  - `EnemySim.step` moves a pushed enemy and skips its walking until the push is over.

- [ ] **Step 1: Create the branch.** Ask the user to stop `rojo serve`, run `git checkout -b feature/pulse-weapon develop`, ask them to start it and reconnect Studio.

- [ ] **Step 2: Write `tests/Knockback.spec.luau`** (it fails: the functions do not exist). Tests, using `EnemySim.new/spawn/step` and a `speeds = { 4 }` table:
  - `knock` then `step` in uneven `dt` chunks (`0.07` each, until 1 s has passed) leaves an enemy that started at `(10, 0)` pushed from `(0, 0)` by `distance = 6` at `x = 16` (within `1e-9`), `z = 0`: "the slide covers exactly the distance whatever the step size".
  - While `kbs > 0` the enemy does not walk toward a target at `(0, 0)`; after the slide it walks again: x decreases on the next `step`.
  - One `step` with `dt = 5` after `knock(..., seconds = 0.25)` ends at the full distance, not beyond: "a long dt ends the slide at the distance".
  - `knockAway` with `idx = { 1, 2 }` and `immuneKind = 2`: the kind 1 enemy moves away along the line from `(0, 0)`, the kind 2 one has `kbs == 0`: "bosses are not pushed".
  - `knockAway` for an enemy at exactly `(x, z)`: after a `step` its x has grown and neither coordinate is NaN.
  - `remove` of index 1 of two, the second pushed: the enemy now at index 1 still slides by the same distance after `step`; a `spawn` into the freed slot starts with `kbs == 0`.

- [ ] **Step 3: Run `lune run tests/Knockback.spec`.** Expected: FAIL (`knock` is not a function).

- [ ] **Step 4: Implement** in `EnemySim.luau`: the three arrays in the `Sim` type, `new`, `spawn` (zero) and `remove` (copy from `last`, clear `last`). `knock` sets `kvx/kvz = distance * 2 / seconds * u` and `kbs = seconds`. In `step`, before the `holds` check: when `kbs[i] > 0`, take `d = min(dt, kbs[i])`, move by the average of the current and the end velocity times `d` (the speed falls linearly to 0 at the end of `kbs`, so the end velocity is `v * (kbs - d) / kbs`), set the velocity to the end value, subtract `d` from `kbs`, and `continue`. Leave the rest of `step` as it is.

- [ ] **Step 5: Run `lune run tests/Knockback.spec` and `lune run tests/EnemySim.spec` and `lune run tests/CrowdSim.spec`.** Expected: all print their `ok` line.

- [ ] **Step 6: Commit** `feat: add a fading push to EnemySim` (`git add src/ReplicatedStorage/Shared/EnemySim.luau tests/Knockback.spec.luau`, after `selene src` and `stylua src tests`).

### Task 2: `weaponStats` returns Radius and Knockback

**Files:**
- Modify: `src/ReplicatedStorage/Shared/Loadout.luau`
- Modify: `tests/Loadout.spec.luau`

**Interfaces:**
- Consumes: nothing from Task 1.
- Produces: `Loadout.weaponStats(def, level, mods)` also returns `Radius: number?` and `Knockback: number?`. The def type gains `Radius: number?`, `Knockback: number?` and `PerLevel.Radius: number?`. `Radius = (def.Radius + (def.PerLevel.Radius or 0) * (level - 1)) * grow` where `grow` is the existing Reach factor; `Knockback = def.Knockback` unchanged. Both are `nil` when the def has none.

- [ ] **Step 1: Add to `tests/Loadout.spec.luau`** (fails first): a def `{ Damage = 10, Cooldown = 3, Range = 0, Radius = 8, Knockback = 6, PerLevel = { Damage = 5, Cooldown = -0.25, Radius = 1 } }`: at level 1 with neutral mods `Radius == 8` and `Knockback == 6`; at level 5 `Radius == 12` and `Cooldown == 2`; with `size = 1.4` at level 1 `Radius` is `11.2` (within `1e-9`) and `Knockback` is still `6`: "Reach grows the radius and leaves the knockback alone"; with `ReachScale = 2` and `size = 1.4` the radius is `14.4`; a def without `Radius` returns `Radius == nil and Knockback == nil`.

- [ ] **Step 2: Run `lune run tests/Loadout.spec`.** Expected: FAIL.

- [ ] **Step 3: Implement** the types and the two fields in `weaponStats`.

- [ ] **Step 4: Run `lune run tests/Loadout.spec`.** Expected: `Loadout ok`.

- [ ] **Step 5: Commit** `feat: weaponStats returns a weapon's radius and knockback`.

### Task 3: The pulse on the server

**Files:**
- Modify: `src/ReplicatedStorage/Shared/Config.luau`
- Modify: `src/Server/ServerScriptService/Services/Run/EnemyService.luau`
- Modify: `src/Server/ServerScriptService/Services/Run/WeaponService.luau`

**Interfaces:**
- Consumes: `EnemySim.knockAway` and `EnemySim.addInCircle` (Task 1 and the existing one), `weaponStats(...).Radius/.Knockback` (Task 2).
- Produces: `EnemyService:HitCircle(x: number, z: number, radius: number, damage: number, knockback: number, struck: { number }, deadXZ: { number }): (number, number)`, returning `(hits, kills)` like `HitNearest`. `WeaponService.Fired` sends `stats.Splash or stats.Radius` as its last argument.

- [ ] **Step 1: Config.** `Config.Weapons.Pulse = { Name = "Pulse", Damage = 10, Cooldown = 3, Range = 0, Radius = 8, Knockback = 6, PerLevel = { Damage = 5, Cooldown = -0.25, Radius = 1 } }` (a comment: `Range` is not used, the pulse is about `Radius`; no `Icon` yet, the HUD shows the name). `Config.Knockback = { Seconds = 0.25 }` (comment: how long a push takes). Add `"Pulse"` to `Config.Unlocked.Weapons`.

- [ ] **Step 2: `EnemyService:HitCircle`** next to `HitNearest`. It fills `_hitIdx` with `EnemySim.addInCircle` around `(x, z)` (clear `_seen` first, start from `n = 0`), calls `EnemySim.knockAway(sim, idx, n, x, z, knockback, Config.Knockback.Seconds, BOSS_KIND)` and only then `self:_strike(n, damage, struck, deadXZ)`, because `_strike` removes the dead by swap and would leave the indices stale. Add a file-level `local BOSS_KIND = 2` (the code uses the literal `2` for a boss in `_strike`; use the constant in new code only).

- [ ] **Step 3: `WeaponService._fire`.** Between the `Arc` branch and the nearest branch add `elseif stats.Radius then hits, kills = self.EnemyService:HitCircle(px, pz, stats.Radius, stats.Damage, stats.Knockback or 0, struck, deadXZ)`. The `Fired` call sends `stats.Splash or stats.Radius`; update the comment above `Fired`.

- [ ] **Step 4: Verify.** `selene src`, `stylua src tests`, and the three specs from Task 1 and `lune run tests/Loadout.spec` still print `ok`. The behaviour is checked in Task 5.

- [ ] **Step 5: Commit** `feat: add the pulse weapon and its server hit`.

### Task 4: The ring on the client

**Files:**
- Modify: `src/ReplicatedStorage/Shared/Config.luau`
- Modify: `src/Client/StarterPlayerScripts/Controllers/Run/WeaponFxController.luau`

**Interfaces:**
- Consumes: `Fired(flat, swing, weaponId, radius)`; for `weaponId == "Pulse"` the last argument is the radius and `flat[2], flat[3]` are the player's x, z.
- Produces: `Config.Pulse = { Seconds = 0.35, Thickness = 0.3, Color = Color3.fromRGB(120, 220, 255), Transparency = 0.3 }` (proposals) and `WeaponFxController:_pulse(folder: Folder, x: number, z: number, radius: number)`.

- [ ] **Step 1: Implement `_pulse`.** One anchored, non-colliding neon cylinder part lying flat (height `Thickness`) at the ground height the enemies use (`Config.Enemy.Y`), centred on `(x, z)`. It grows from a small disc to a diameter of `2 * radius` and fades to fully transparent over `Config.Pulse.Seconds` with `TweenService`, then is removed with `Debris`. The `Fired` handler calls it for `weaponId == "Pulse"` and returns before the neon-line fallback.

- [ ] **Step 2: Verify.** `selene src`, `stylua src tests`. The look is checked in Task 5.

- [ ] **Step 3: Commit** `feat: draw the pulse ring`.

### Task 5: Playtest gate, docs and merge-ready

**Files:**
- Modify: `DEVELOPMENT.md`, `GAME_DESIGN.md`
- Modify (test only, restored after): `src/ReplicatedStorage/Shared/Config.luau`

- [ ] **Step 1: Ask the user** for permission to change Studio and press Play. Set `Config.Loadout.Start = { "Pulse" }`, wait about 2 s for Rojo, press Play.
- [ ] **Step 2: Measure, with numbers:**
  - The ring appears with the pulse, grows to the radius, and the console of a clean Play shows no new error (the `ContentId 203785492` line is from the owner's plugin and is ignored).
  - From a Client `execute_luau` script that samples `Heartbeat`, take the distance an enemy that was inside the radius moves in the 0.5 s after a pulse: about `Knockback` (6) studs away from the player.
  - The first boss (set `Config.Timeline` so it spawns early, then restore) inside the radius loses HP and does not move.
  - A level-up pause during a slide: positions are the same before and after the pause and nothing jumps when it ends.
  - A shooter pushed mid-attack still releases its arrow (console `bullets=` or a counted `Bullets` event).
  - Frame rate and the `[EnemyService] ... tickMs` line at 200 enemies are no worse than with the katana held (compare in the same Play, MISTAKE.md 5).
- [ ] **Step 3: Restore** `Config.Loadout.Start` to `{ "Katana" }` and every other test value; confirm with `git diff`.
- [ ] **Step 4: Docs.** In `DEVELOPMENT.md` Weapons: a line for `Radius` and `Knockback` (a weapon with a `Radius` hits everything around the player and pushes it; the ring is drawn by `WeaponFxController`; bosses are not pushed). In `GAME_DESIGN.md` Weapons: a Pulse bullet marked as the owner's decision of 2026-12-09, with the numbers called proposals.
- [ ] **Step 5: Commit** `docs: describe the pulse weapon`, then report to the user and ask whether to merge `feature/pulse-weapon` into `develop` (with `rojo serve` stopped, per DEVELOPMENT.md).
