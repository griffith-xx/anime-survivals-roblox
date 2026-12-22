# Prism Beam rework Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The Prism Beam points the way the player faces, turns toward a new facing at a limited speed, and Clone Scroll adds beams.

**Architecture:** A pure module `Shared/Beam` holds the turn rule and the fan angles (Lune spec). `WeaponService._stepBeams` keeps the beam angle on the server and hits one lane per beam; the client draws the same beams and follows the same rule from the replicated character's facing.

**Tech Stack:** Luau, Lune specs, OwlKnit, Roblox `Beam` instances (already drawn).

**Spec:** `docs/superpowers/specs/2026-12-20-prism-beam-rework-design.md`

## Global Constraints

- The server is authoritative: the beam angle and every hit are the server's; the client only draws.
- Config numbers (proposals): `Range` 35, `Width` 2.5, `Damage` 8, `Tick` 0.1, `Duration` 4, `Cooldown` 8, `Turn` 1.5 rad/s, `Count` 1, `Spread` 25 degrees. `Spin` is removed.
- A beam starts only with an enemy within `Range` (no beam and no cooldown otherwise), as now.
- New tests use `assert(cond, "message")`. Run `stylua src` and `selene src` before any commit. Never start `rojo serve`; ask before any Studio change or Play.

## Review Focus

- The facing wraps at pi (a beam at 170 degrees and a facing at -170 degrees turns the short way, 20 degrees, not 340). Test in Task 1.
- A player standing still: the beam keeps its angle (no jitter). Test in Task 1 (zero remaining angle) and the server ignores a near-zero look vector (Task 3).
- Four beams at once (Clone Scroll 3): the fan stays centred and each lane is hit. Test in Task 1 (`angles`) and Task 2.
- A player who dies or is down loses the beam (existing `_rootOf` check, kept).
- A paused run: `_stepBeams(dt)` gets `dt` 0, so the angle does not move.

---

### Task 1: The turn and fan rules

**Files:**
- Create: `src/ReplicatedStorage/Shared/Beam.luau`
- Test: `tests/Beam.spec.luau`

**Interfaces:**
- Produces: `Beam.turn(angle: number, facing: number, max: number): number` and `Beam.angles(center: number, count: number, fan: number): { number }`. Angles are radians; `fan` is the gap between two beams in radians.

- [ ] **Step 1: Write the failing spec** `tests/Beam.spec.luau` (`--!strict` module, spec uses `lune run tests/Beam.spec`):
  - `turn(0, 1, 5) == 1` (the target is reached, never passed); `turn(0, 1, 0.25) == 0.25`; `turn(0, -1, 0.25) == -0.25`.
  - wrap: `turn(math.rad(170), math.rad(-170), math.rad(5))` is `math.rad(175)`; and `turn(math.rad(170), math.rad(-170), math.rad(50))` equals `math.rad(190)` (it ends on the target, the angle may leave -pi..pi).
  - `turn(0.7, 0.7, 1) == 0.7` and `turn(0.7, 0.7 + 2 * math.pi, 1) == 0.7 + 0` within 1e-9 (a full turn away is no turn).
  - `angles(0, 1, 0.5)` is `{ 0 }`; `angles(0, 3, 0.5)` is `{ -0.5, 0, 0.5 }`; `angles(1, 2, 0.4)` is `{ 0.8, 1.2 }`.
- [ ] **Step 2: Run it and see it fail.** Run: `lune run tests/Beam.spec`. Expected: error, the module does not exist.
- [ ] **Step 3: Implement `Beam.turn` and `Beam.angles` in `Shared/Beam.luau`.** `turn`: `diff = (facing - angle + pi) % (2 pi) - pi`, then `angle + clamp(diff, -max, max)`. `angles`: `center + (i - (count + 1) / 2) * fan`.
- [ ] **Step 4: Run the spec.** Run: `lune run tests/Beam.spec`. Expected: `Beam ok` printed, exit 0.

### Task 2: Config and Clone Scroll

**Files:**
- Modify: `src/ReplicatedStorage/Shared/Config/Weapons/PrismBeam.luau`, `src/ReplicatedStorage/Shared/Loadout.luau` (only if `Count` is not returned for it), `tests/Loadout.spec.luau`

**Interfaces:**
- Consumes: `Loadout.weaponStats(def, level, mods).Count` (already adds `mods.projectiles` to a weapon with `Count`).
- Produces: `Config.Weapons.PrismBeam` fields `Count`, `Turn`, `Spread` (degrees); no `Spin`.

- [ ] **Step 1: Add to the `Loadout.spec` mage block** (before `print("Loadout mage stats ok")`): with the real `Config.Weapons.PrismBeam` and a mods table whose `projectiles = 2`, `Loadout.weaponStats(def, 1, mods).Count == 3`; with neutral mods it is 1. Expected after Step 2 only: FAIL first (`Count` is nil).
- [ ] **Step 2: Edit `PrismBeam.luau`** to the Global Constraints numbers: replace `Spin` by `Turn = 1.5`, add `Count = 1` and `Spread = 25`, comments say what each is. Update `Description` to "A beam of light follows the way you walk for a few seconds and cuts everything in its line."
- [ ] **Step 3: Run** `lune run tests/Loadout.spec` and `lune run tests/RealConfig.spec`. Expected: both pass.

### Task 3: Server beams

**Files:**
- Modify: `src/Server/ServerScriptService/Services/Run/WeaponService.luau` (`_stepBeams`, the `def.Beam` branch of `_fire`)

**Interfaces:**
- Consumes: `Beam.turn`, `Beam.angles` (Task 1), `stats.Count` (Task 2), `self:_rootOf(userId)`, `EnemyService:HitLane`.
- Produces: the `Fired` that starts a beam has the swing slot `{ Duration, Turn, angle, Count, fan }` (`fan` in radians); a hit tick is unchanged (`Fired(flat, nil, id, Range)`).

- [ ] **Step 1: The start branch** stores `turn = def.Turn`, `count = stats.Count`, `fan = math.rad(def.Spread)` in the beam entry (drop `spin`) and sends the swing above.
- [ ] **Step 2: `_stepBeams`**: each step read `root.CFrame.LookVector`; if `lx * lx + lz * lz > 1e-6`, set `beam.angle = Beam.turn(beam.angle, math.atan2(lz, lx), beam.turn * dt)`. On a tick, for each angle in `Beam.angles(beam.angle, beam.count, beam.fan)` call `HitLane` with `cos`/`sin` of it and send its own `Fired` when it hit something (the hit buffer `self._struck` is overwritten by the next call, so send before it).
- [ ] **Step 3: Run** `selene src`, `stylua --check src`, and all specs (`for t in tests/*.spec.luau`). Expected: no new warning, every spec passes.

### Task 4: Client beams

**Files:**
- Modify: `src/Client/StarterPlayerScripts/Controllers/Run/WeaponFxController.luau` (`_prism`, `_flyPrisms`, the `PrismBeam` DRAW entry)

**Interfaces:**
- Consumes: the swing `{ seconds, turn, angle, count, fan }` of Task 3, `Beam.turn`, `Beam.angles`.

- [ ] **Step 1: `_prism`** makes `count` holder parts, each with its two attachments and two `beamLine`s as now, in `entry.parts`; the entry keeps `turn`, `angle`, `count`, `fan`, `last = self._time`.
- [ ] **Step 2: `_flyPrisms`**: `dt = now - beam.last`; turn `beam.angle` toward the replicated root's flat look vector by `beam.turn * dt` (skip a near-zero vector); pose each holder with `CFrame.lookAlong` along its angle from `Beam.angles`. Destroy every part and the prism model when the beam ends.
- [ ] **Step 3: Run** `selene src` and `stylua --check src`. Expected: clean. (The look is checked in Studio, Task 5.)

### Task 5: Docs, sheet, Studio check

**Files:**
- Modify: `GAME_DESIGN.md` (Prism Beam line), `docs/WEAPON_CODE.md` (PrismBeam line and the look line), `scripts/make_game_sheets.py` (`PrismBeam` HOW line), `spreadsheets/GameData.xlsx` (run the script)

- [ ] **Step 1: Edit the three texts** to say: the beam points the way the player faces, turns at `Turn`, Clone Scroll adds beams fanned `Spread` degrees apart.
- [ ] **Step 2: Run** `python scripts/make_game_sheets.py`, then `stylua src`, `selene src`, every spec. Expected: all pass.
- [ ] **Step 3: Studio (owner's OK needed to Play; rojo restarted):** walk and the beam follows; stand still and it holds; `/give PrismBeam` and 3 Clone Scrolls show 4 beams; death removes it. Record the result.
