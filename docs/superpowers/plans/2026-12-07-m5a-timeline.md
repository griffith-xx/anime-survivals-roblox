# M5a Timeline Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the fixed 300-enemy refill with a run clock: waves that grow, a boss every 5:00, and a win at 30:00.

**Architecture:** A pure `Timeline` module turns elapsed run time into numbers. `RunDirectorService` owns the clock, which advances only while the run is active. A boss is enemy kind 2 in the same `EnemySim` arrays, so it replicates with no codec change.

**Tech Stack:** Luau, Rojo, OwlKnit 1.1.2, Lune, selene, StyLua.

**Spec:** [GAME_DESIGN.md](../../../GAME_DESIGN.md) (Run loop, Enemies, HUD) and M5 in [the run loop plan](2026-12-06-run-loop.md).

**Not in this plan (M5b):** shooters and projectiles, treasure chest, the `Confirm` action, `RunResult`.

## Global Constraints

- A run lasts 30 minutes; a boss spawns at 5:00, 10:00, 15:00, 20:00 and 25:00. Surviving to 30:00 is a win. For now the 30:00 boss "only ends the run", so no 30:00 enemy is spawned.
- Bosses are chasers that are big, have a lot of HP and hit hard. No special moves, projectiles or minions.
- Difficulty rises steadily through the whole run. The boss is the peak; there is no separate surge.
- The time until the next boss is not shown on the HUD.
- The server is authoritative. This milestone adds no Client method.
- Pure Shared modules are `--!strict`, require nothing, take config as arguments, and have a Lune spec.
- Every tunable lives in `Config.luau`. All numbers below are builder proposals, not owner decisions.
- At most 300 chasers alive: that is the count the gate has measured.
- Run `selene src` and `stylua src` before every commit. Claude never starts `rojo serve`.

## Review Focus

1. A boss behind a crowd must still reach the player (it must not be held by `CrowdLimit` or pushed back). Task 2.
2. A level-up pause must not advance the run clock or bring a boss closer. Task 5.
3. A wipe before 30:00 shows "Run over", never "You win", and no boss spawns afterwards. Task 5.
4. A pooled client Part reused for another kind must take that kind's size, so no chaser stays boss-sized. Task 5.
5. No living player or no loaded character: the clock does not start. Task 5.

---

### Task 1: Timeline

**Files:**
- Create: `src/ReplicatedStorage/Shared/Timeline.luau`
- Test: `tests/Timeline.spec.luau`
- Modify: `src/ReplicatedStorage/Shared/Config.luau`

**Interfaces:**
- Produces `Config.Timeline = { StartCount = 60, PeakCount = 300, PeakAt = 1200, SpawnPerTick = 30, HpPerSecond = 1 / 600, DamagePerSecond = 1 / 900, BossEvery = 300, EndAt = 1800 }`.
- Produces `Timeline.at(cfg, elapsed: number): (number, number, number)`: chaser count, HP multiplier, damage multiplier.
- Produces `Timeline.bossesDue(cfg, elapsed: number): number`: how many bosses should have spawned by now. The end mark has no boss.

- [ ] **Step 1: Write the failing spec**

```luau
local Timeline = require("../src/ReplicatedStorage/Shared/Timeline")
local cfg = {
	StartCount = 60,
	PeakCount = 300,
	PeakAt = 1200,
	HpPerSecond = 1 / 600,
	DamagePerSecond = 1 / 900,
	BossEvery = 300,
	EndAt = 1800,
}

local count, hp, damage = Timeline.at(cfg, 0)
assert(count == 60 and hp == 1 and damage == 1)
assert(Timeline.at(cfg, 600) == 180) -- halfway to the peak
assert(Timeline.at(cfg, 1200) == 300 and Timeline.at(cfg, 1800) == 300) -- capped
count, hp, damage = Timeline.at(cfg, 1800)
assert(math.abs(hp - 4) < 1e-9 and math.abs(damage - 3) < 1e-9)

assert(Timeline.bossesDue(cfg, 299.9) == 0)
assert(Timeline.bossesDue(cfg, 300) == 1)
assert(Timeline.bossesDue(cfg, 1500) == 5)
assert(Timeline.bossesDue(cfg, 1800) == 5 and Timeline.bossesDue(cfg, 9999) == 5) -- none at the end mark
print("Timeline ok")
```

- [ ] **Step 2:** Run `lune run tests/Timeline.spec`. Expected: FAIL, module not found.
- [ ] **Step 3:** Implement `Timeline.luau` and add `Config.Timeline`. Count is floored and linear from `StartCount` to `PeakCount`. Each multiplier is `1 + elapsed * rate`. For `bossesDue`, count the multiples of `BossEvery` that are `<= elapsed` and `< EndAt`.
- [ ] **Step 4:** Run `lune run tests/Timeline.spec`. Expected: `Timeline ok`.
- [ ] **Step 5:** `selene src && stylua src`, then commit this plan, the module, the spec and `Config.luau`: `feat: add Timeline for waves and boss marks`.

### Task 2: Heavy enemies and weighted contact damage

**Files:**
- Modify: `src/ReplicatedStorage/Shared/SpatialGrid.luau`, `src/ReplicatedStorage/Shared/EnemySim.luau`
- Test: `tests/CrowdSim.spec.luau`, `tests/EnemySim.spec.luau`

**Interfaces:**
- Produces `SpatialGrid.separate(g, count, xs, zs, radius, maxNeighbors, kinds: { number }?, heavy: { [number]: boolean }?)`. An enemy whose kind is heavy is not pushed and gets `crowd = 0`. Others are still pushed away from it. Because `step` reads `crowd`, no change to `step` is needed.
- Produces `EnemySim.sumWithin(sim, x, z, radius, weights: { number }): number`: the sum of `weights[kind]` over enemies within `radius` (inclusive).

- [ ] **Step 1: Write the failing specs.** In `tests/CrowdSim.spec.luau`, give `run` a `boss: boolean` parameter. When true, spawn one kind-2 enemy at `(70, 0)` after the 300, use speeds `{ SPEED, 8 }`, and pass `sim.kinds, { [2] = true }` to `separate`. Return the boss's distance to the origin as a fourth value (0 without a boss). Keep the existing assertions on `run(10, false)` and add:

```luau
local _, _, _, bossDist = run(15, true)
assert(bossDist <= 3, `boss stopped {bossDist} studs from the target`)
```

In `tests/EnemySim.spec.luau`, before the final print:

```luau
local w2 = EnemySim.new(4)
EnemySim.spawn(w2, 1, 1, 0, 10)
EnemySim.spawn(w2, 2, 3, 0, 10)
EnemySim.spawn(w2, 2, 3.01, 0, 10)
assert(EnemySim.sumWithin(w2, 0, 0, 3, { 1, 10 }) == 11)
assert(EnemySim.sumWithin(w2, 100, 100, 3, { 1, 10 }) == 0)
```

- [ ] **Step 2:** Run `lune run tests/CrowdSim.spec` and `lune run tests/EnemySim.spec`. Expected: both FAIL.
- [ ] **Step 3:** Implement both.
- [ ] **Step 4:** Run both, plus `lune run tests/SpatialGrid.spec`. Expected: all `ok`.
- [ ] **Step 5:** `selene src && stylua src`, commit: `feat: add heavy enemies and weighted contact damage`.

### Task 3: Server run clock, waves and bosses

**Files:**
- Modify: `Config.luau`, `RunDirectorService.luau`, `EnemyService.luau`, `PartyService.luau`

**Interfaces:**
- Consumes `Timeline.at`, `Timeline.bossesDue`, `EnemySim.sumWithin`, the new `separate` arguments.
- Produces in `Config.Enemy`, all indexed by kind (1 chaser, 2 boss): `Speeds = { 10, 8 }`, `Hp = { 20, 1500 }`, `ContactDps = { 1, 10 }`, `Heavy = { [2] = true }`, `Colors = { Color3.fromRGB(200, 70, 70), Color3.fromRGB(120, 40, 160) }`, `Sizes = { Vector3.new(2, 3, 2), Vector3.new(6, 9, 6) }`. `Y` stays the chaser height used by weapon effects. `PrototypeCount`, `TopUpPerTick` and `Size` are removed.
- Produces `RunDirectorService:Elapsed(): number`, in seconds of active run time.
- Produces `RunDirectorService.Client.State` values `"Running"`, `"Ended"`, `"Won"`.
- Produces `EnemyService:ContactDamage(x, z, radius): number`, damage per second, time multiplier included. It replaces `CountNear`.

- [ ] **Step 1:** `RunDirectorService`: a scheduler tick at `1 / Config.Net.TickRate` adds `dt` (from `os.clock()`, capped at 0.25, last-tick time updated even while paused) only while `IsActive()` and at least one player has a `Character`. At `Config.Timeline.EndAt` call `EndRun("won")`. `EndRun` sets State to `"Won"` for that reason and `"Ended"` otherwise.
- [ ] **Step 2:** `EnemyService`: replace `_topUp` with a spawner that fills toward the `Timeline.at` count (at most `SpawnPerTick` per tick), HP `Config.Enemy.Hp[1] * hpMul`. While `_bosses < Timeline.bossesDue(...)`, spawn kind 2 at `SpawnRingMax` from the first target with HP `Hp[2] * hpMul` and print `[EnemyService] boss N`. Both run only inside the existing "not paused and `n > 0`" block. Pass `sim.kinds, Config.Enemy.Heavy` to `separate`. Add `elapsed=` to the 5 s stats line.
- [ ] **Step 3:** `PartyService`: `hp -= EnemyService:ContactDamage(...) * dt`.
- [ ] **Step 4:** Run `selene src && stylua src` and every spec in `tests/`. Expected: no errors, all `ok`.
- [ ] **Step 5:** Commit: `feat: add run clock, waves, bosses and the 30:00 win`.

### Task 4: Client boss size and win overlay

**Files:**
- Modify: `EnemyRenderController.luau`, `HudController.luau`

- [ ] **Step 1:** `EnemyRenderController`: set `part.Size = Config.Enemy.Sizes[kind]` on every acquire (not only on create). Draw each Part at `y = part.Size.Y / 2`.
- [ ] **Step 2:** `HudController`: the overlay is visible for `"Ended"` or `"Won"`; its text is `"You win"` for `"Won"`, else `"Run over"`.
- [ ] **Step 3:** `selene src && stylua src`, then `rojo build default.project.json -o "$(mktemp -d)/check.rbxlx"`. Expected: no errors.
- [ ] **Step 4:** Commit: `feat: draw bosses and show the win overlay`.

### Task 5: Studio check

**Files:**
- Modify: `docs/superpowers/checks/run-loop-gate.md`

- [ ] **Step 1:** Ask the user to run `rojo serve`, reconnect Studio and approve a Play through MCP.
- [ ] **Step 2:** Edit `Config.luau` temporarily: `BossEvery = 20`, `EndAt = 90`, `PeakAt = 40`, `ContactDps = { 0.1, 1 }`. Never commit these.
- [ ] **Step 3:** Check and record:

| Check | Pass |
|---|---|
| Waves | `enemies=` starts near 60 and reaches 300 by `elapsed=40` |
| Boss | one at 20, 40, 60, 80 s; drawn 6 x 9 x 6; reaches a standing player |
| Pool | after a boss dies, no chaser Part has the boss size |
| Pause | `elapsed=` does not move while a level-up panel is open |
| Win | at 90 s: State `"Won"`, overlay "You win", enemies freeze and vanish about 1 s later (snapshots stop) |
| Wipe (second Play) | `Humanoid.Health = 0`: overlay "Run over", no boss line afterwards |
| Gate at 300 | server tick avg at most 2 ms; payload at most 40 KB/s |

- [ ] **Step 4:** Restore `Config.luau` with `git checkout -- src/ReplicatedStorage/Shared/Config.luau`. Add a dated "M5a check" section to `docs/superpowers/checks/run-loop-gate.md`, and a `MISTAKE.md` entry for any mistake found.
- [ ] **Step 5:** Commit: `docs: record M5a check`.
