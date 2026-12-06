# M3 Auto-combat and XP Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** One weapon fires by itself, enemies take damage and die, dead enemies drop XP gems, gems fill one shared XP bar, and enemies spread out instead of piling. The M1 gate table is re-measured with all of it running.

**Architecture:** `EnemySim` gains HP, swap-remove and a wrapping id allocator. A pure `SpatialGrid` separates overlapping enemies each tick. A server `WeaponService` runs a hitscan weapon through `EnemyService:HitNearest`; kills go to clients as a reliable `Killed` signal. Gems are static, so they use reliable `Added` and `Collected` signals (no snapshot stream). XP is one shared value in `XpService`.

**Tech Stack:** Luau, Rojo 7.7.1, OwlKnit 1.1.2, Lune 0.11.1, selene, StyLua.

**Spec:** [GAME_DESIGN.md](../../../GAME_DESIGN.md) (Run loop, Weapons, Co-op shared XP, Architecture), [DEVELOPMENT.md](../../../DEVELOPMENT.md), and the parent plan [2026-12-06-run-loop.md](2026-12-06-run-loop.md) (M3 row and outline). Numbers marked (proposal) are builder choices; the design doc leaves weapon stats, XP curve and drop rates to the builder.

## Global Constraints

- Everything in the parent plan's Global Constraints still holds: enemies are data, never Models; the server computes damage, XP and drops; pure Shared modules `require` nothing and take config as arguments; per-frame work goes through `Owl.Util.Scheduler` (`OnRender` needs `{ Interval = 0 }`); `--!strict` only in pure files; tabs; `selene src` and `stylua src` before every commit.
- Work in the worktree `D:\Github\Roblox\anime-survivals-roblox-m3` on `feature/m3-auto-combat`. The main folder stays on `develop`. Claude never starts `rojo serve` and never merges or pushes without being asked.
- M3 adds no Client-callable method, so no validation or rate limit is needed yet. The weapon fires from the server's own tick, never on client request.
- Solo is a party of 1: loops run over `Players:GetPlayers()` and per-player state is keyed by Player.
- Hooks (`OwlOnCharacterAdded`, `OwlOnLocalPlayerReady`) run before `OwlInit`: build UI and connect events in `OwlStart` (MISTAKE.md 3).
- Per-run state never goes in a per-character hook (MISTAKE.md 4).
- A Lune spec passing proves nothing about Studio (MISTAKE.md 6): the milestone is done only after the Task 9 gate measured in Studio.
- Level-up is cosmetic in M3: the level number goes up and the bar resets. The pause and the 3 offers are M4.

## Review Focus

Failure modes the design implies and a happy-path test would miss, most likely first. Each has its test in the owning task.

1. **A kill message and a snapshot arrive out of order** (unreliable and reliable remotes are not ordered against each other): a dead enemy must not come back on the client for longer than `StaleSeconds`. Task 4.
2. **Id reuse after kills**: a new enemy must never share an id with a live one, and ids stay within u16 after more than 65535 spawns. Task 1.
3. **A pile of enemies on one point** (all spawned at one spot, or stacked on the player): separation must never produce NaN and must spread them. Task 2.
4. **The gem field is full**: XP must not be lost. Task 3 (`GemField.add` returns nil) and Task 6 (fallback to `XpService:Add`).
5. **Several kills from one shot**: swap-remove in descending index order must leave every survivor intact. Task 1.

## File Structure

```
src/ReplicatedStorage/Shared/
  Config.luau                 + Enemy.Hp, separation and top-up numbers, Weapon, Gem, Xp
  EnemySim.luau               + hps, id ring, damage, remove, nearest
  SpatialGrid.luau            new, pure: uniform grid, rebuild, separate
  XpCurve.luau                new, pure: XP needed per level, add with carry
  GemField.luau               new, pure: gem arrays, add, collect in radius
  SnapshotInterpolator.luau   + remove with tombstone
src/Server/ServerScriptService/Services/
  EnemyService.luau           HP, top-up, separation, HitNearest, Killed signal
  XpService.luau              new: shared level and progress Properties
  GemService.luau             new: Drop, pickup tick, Added and Collected signals
  WeaponService.luau          new: per-player cooldown, fires Bolt
  PartyService.luau           + IsAlive
src/Client/StarterPlayerScripts/Controllers/
  EnemyRenderController.luau  + Killed handling
  GemController.luau          new: gem parts
  WeaponFxController.luau     new: bolt lines
  HudController.luau          + XP bar, weapon label
tests/ SpatialGrid, XpCurve, GemField specs; EnemySim and SnapshotInterpolator specs extended
docs/run-loop-gate.md         + M3 section
```

---

### Task 1: Config and EnemySim (HP, ids, remove, nearest)

**Files:**
- Modify: `src/ReplicatedStorage/Shared/Config.luau`, `src/ReplicatedStorage/Shared/EnemySim.luau`
- Test: `tests/EnemySim.spec.luau`

**Interfaces:**
- Produces in `Config.Enemy`: `Hp = { 20 }` (by kind), `GridCell = 4`, `SeparationRadius = 2` (the body width, `Size.X`), `SeparationMaxNeighbors = 6`, `TopUpPerTick = 30`; `ContactDps` becomes `1` (proposal; with separation only about 7 enemies touch the player).
- Produces `Config.Weapon.Bolt = { Name = "Bolt", Damage = 15, Cooldown = 0.5, Range = 30, Targets = 3, FxSeconds = 0.1 }` (proposal).
- Produces `Config.Gem = { Capacity = 512, PickupRadius = 4, Xp = 1, Y = 0.5, Size = Vector3.new(1, 1, 1), Color = Color3.fromRGB(80, 200, 255) }` and `Config.Xp = { Base = 5, Step = 10 }` (proposal).
- `Sim` gains `hps: { number }` and `used: { [number]: boolean }`.
- `EnemySim.spawn(sim: Sim, kind: number, x: number, z: number, hp: number): number?`. Ids come from a ring `1..65535` that skips ids in `used`, so a recycled id comes back only after about 65000 other spawns.
- `EnemySim.remove(sim: Sim, i: number)`: swap-remove of index `i` over every array, frees the id.
- `EnemySim.damage(sim: Sim, i: number, amount: number): boolean`: lowers `hps[i]`, returns true when it is at or below 0. Does not remove.
- `EnemySim.nearest(sim: Sim, x: number, z: number, range: number, k: number, out: { number }): number`: writes up to `k` indices of enemies within `range` (inclusive), nearest first, into `out[1..n]` and returns `n`. Linear scan, no grid (a query is rare next to the tick).

- [ ] **Step 1: Write the failing spec.** In `tests/EnemySim.spec.luau`, give every existing `EnemySim.spawn` call a fifth argument `10`, then add before the final print:

```luau
local r = EnemySim.new(4)
for k = 1, 4 do
	EnemySim.spawn(r, 1, k, 0, 10) -- ids 1..4
end
EnemySim.remove(r, 1)
assert(r.count == 3 and r.ids[1] == 4 and r.xs[1] == 4 and r.hps[1] == 10 and r.ids[4] == nil)

-- several kills from one shot: removing in descending index order keeps every survivor
r = EnemySim.new(6)
for k = 1, 6 do
	EnemySim.spawn(r, 1, k, 0, 10)
end
for _, i in { 5, 3, 1 } do
	EnemySim.remove(r, i)
end
local left = {}
for i = 1, r.count do
	left[r.ids[i]] = r.xs[i]
end
assert(r.count == 3 and left[2] == 2 and left[4] == 4 and left[6] == 6)

-- ids stay in u16, never collide with a live id, even past 65535 spawns
local w = EnemySim.new(3)
local live = {}
for n = 1, 70000 do
	if w.count == 3 then
		live[w.ids[1]] = nil
		EnemySim.remove(w, 1)
	end
	local id = assert(EnemySim.spawn(w, 1, 0, 0, 1))
	assert(id >= 1 and id <= 65535 and not live[id])
	live[id] = true
end

local d = EnemySim.new(2)
EnemySim.spawn(d, 1, 0, 0, 10)
assert(EnemySim.damage(d, 1, 4) == false and d.hps[1] == 6)
assert(EnemySim.damage(d, 1, 6) == true)

local q = EnemySim.new(8)
for _, x in { 3, 1, 50, 2 } do
	EnemySim.spawn(q, 1, x, 0, 10)
end
local out = {}
assert(EnemySim.nearest(q, 0, 0, 10, 2, out) == 2 and out[1] == 2 and out[2] == 4) -- x=1 then x=2
assert(EnemySim.nearest(q, 0, 0, 10, 9, out) == 3) -- k larger than what is in range
assert(EnemySim.nearest(q, 0, 0, 3, 1, out) == 1 and out[1] == 2 and EnemySim.nearest(q, 999, 0, 10, 3, out) == 0)
assert(EnemySim.nearest(EnemySim.new(1), 0, 0, 10, 3, out) == 0) -- empty sim
```

- [ ] **Step 2: Run to see it fail**

Run: `lune run tests/EnemySim.spec`
Expected: FAIL (`EnemySim.remove` is nil).

- [ ] **Step 3: Implement** the `Config` additions and the `EnemySim` changes listed in Interfaces. `nearest` keeps a small sorted insertion of at most `k` candidates by squared distance.
- [ ] **Step 4: Run to see it pass**

Run: `lune run tests/EnemySim.spec`
Expected: `EnemySim ok`, and the 300-enemy step still under 2 ms.

- [ ] **Step 5: Lint, format, commit**

```bash
selene src && stylua src
git add src/ReplicatedStorage/Shared tests
git commit -m "feat: add enemy HP, swap-remove, id ring and nearest query"
```

### Task 2: SpatialGrid and separation

**Files:**
- Create: `src/ReplicatedStorage/Shared/SpatialGrid.luau`
- Test: `tests/SpatialGrid.spec.luau`

**Interfaces:**
- Produces `SpatialGrid.new(cellSize: number): Grid`, `SpatialGrid.rebuild(g: Grid, count: number, xs: { number }, zs: { number })` (cell key `cx * 65536 + cz`, valid for `|cz| < 32768`), and `SpatialGrid.separate(g: Grid, count: number, xs: { number }, zs: { number }, radius: number, maxNeighbors: number)`.
- `separate` asserts `radius <= cellSize` so the 3x3 cells around an enemy hold every neighbour. For each enemy `i`, for up to `maxNeighbors` others `j` with distance `d < radius`: add `(radius - d) / 2` directly away from `j` to a per-enemy displacement. Displacements are summed from the positions at the start of the pass (scratch arrays held on the grid) and applied after the loop, so the result does not depend on enemy order. Each pair is visited from both sides, so a pair ends one pass `radius - d` apart. When `d == 0` the direction is `angle = i * 2.399963` (golden angle), so a stack spreads without NaN or randomness.
- Pure, `--!strict`, no requires.

- [ ] **Step 1: Write the failing spec** `tests/SpatialGrid.spec.luau`:

```luau
local SpatialGrid = require("../src/ReplicatedStorage/Shared/SpatialGrid")

local function pass(g, n, xs, zs)
	SpatialGrid.rebuild(g, n, xs, zs)
	SpatialGrid.separate(g, n, xs, zs, 2, 6)
end

local g = SpatialGrid.new(4)
local xs, zs = { 0, 1 }, { 0, 0 }
pass(g, 2, xs, zs)
assert(math.abs((xs[2] - xs[1]) - 2) < 1e-9 and zs[1] == 0) -- overlap of 1 is fully resolved in one pass

xs, zs = { 0, 5 }, { 0, 0 }
pass(g, 2, xs, zs)
assert(xs[1] == 0 and xs[2] == 5) -- far apart: untouched

xs, zs = { -1, 1 }, { -3, -3 }
pass(g, 2, xs, zs)
assert(xs[1] == -1 and xs[2] == 1) -- exactly radius apart (d == radius) does not move, across negative cells

-- 20 enemies stacked on one point (Review Focus 3): no NaN, and they spread
xs, zs = {}, {}
for i = 1, 20 do
	xs[i], zs[i] = 7, 7
end
for _ = 1, 40 do
	pass(g, 20, xs, zs)
end
local minD = math.huge
for i = 1, 20 do
	assert(xs[i] == xs[i] and zs[i] == zs[i])
	for j = i + 1, 20 do
		minD = math.min(minD, math.sqrt((xs[i] - xs[j]) ^ 2 + (zs[i] - zs[j]) ^ 2))
	end
end
assert(minD > 1, `stack did not spread: min distance {minD}`)

assert(not pcall(SpatialGrid.separate, g, 0, {}, {}, 5, 6)) -- radius larger than the cell

local big, bx, bz = SpatialGrid.new(4), {}, {}
for i = 1, 1000 do
	bx[i], bz[i] = (i % 40) * 1.2, (i // 40) * 1.2
end
local t0 = os.clock()
for _ = 1, 100 do
	SpatialGrid.rebuild(big, 1000, bx, bz)
	SpatialGrid.separate(big, 1000, bx, bz, 2, 6)
end
local ms = (os.clock() - t0) * 10 -- 100 passes: seconds * 1000 / 100
print(`SpatialGrid 1000 enemies: {ms} ms/pass`)
assert(ms < 4)
print("SpatialGrid ok")
```

If the stacked-spread bound `minD > 1` fails with the specified push rule, report the measured value in the ledger and pick the bound from it; do not delete the assertion.

- [ ] **Step 2: Run to see it fail**

Run: `lune run tests/SpatialGrid.spec`
Expected: FAIL (module not found).

- [ ] **Step 3: Implement** `SpatialGrid.luau` as described. Rebuilding creates fresh cell tables (shortcut: allocation per tick, reuse cell tables if the Task 9 tick time asks for it).
- [ ] **Step 4: Run to see it pass**

Run: `lune run tests/SpatialGrid.spec`
Expected: `SpatialGrid ok`.

- [ ] **Step 5: Lint, format, commit**

```bash
selene src && stylua src
git add src/ReplicatedStorage/Shared tests
git commit -m "feat: add SpatialGrid with enemy separation"
```

### Task 3: XpCurve and GemField

**Files:**
- Create: `src/ReplicatedStorage/Shared/XpCurve.luau`, `src/ReplicatedStorage/Shared/GemField.luau`
- Test: `tests/XpCurve.spec.luau`, `tests/GemField.spec.luau`

**Interfaces:**
- Produces `XpCurve.needed(cfg: { Base: number, Step: number }, level: number): number` = `Base + Step * (level - 1)`.
- Produces `XpCurve.add(cfg, level: number, xp: number, gain: number): (number, number, number)`: returns `(level, xp, levelsGained)` after adding `gain`, carrying any remainder over, looping when one gain spans several levels.
- Produces `GemField.new(capacity: number): Field` with `count`, `ids`, `xs`, `zs`, `xp` (dense `1..count`) and an id ring like `EnemySim` (own copy: pure modules cannot require siblings in both Lune and Roblox).
- Produces `GemField.add(f: Field, x: number, z: number, xp: number): number?` (id, or nil when full) and `GemField.collect(f: Field, x: number, z: number, radius: number, onCollect: (id: number, xp: number) -> ()): number` (swap-removes every gem within `radius`, inclusive, calls `onCollect` for each, returns the XP total).

- [ ] **Step 1: Write the failing specs.**

```luau
-- tests/XpCurve.spec.luau
local XpCurve = require("../src/ReplicatedStorage/Shared/XpCurve")
local cfg = { Base = 5, Step = 10 }
assert(XpCurve.needed(cfg, 1) == 5 and XpCurve.needed(cfg, 3) == 25)
local l, x, n = XpCurve.add(cfg, 1, 0, 3)
assert(l == 1 and x == 3 and n == 0)
l, x, n = XpCurve.add(cfg, 1, 3, 2)
assert(l == 2 and x == 0 and n == 1) -- exact fill levels up with no carry
l, x, n = XpCurve.add(cfg, 1, 4, 100) -- 104 total: needs 5, 15, 25, 35 = 80, then 24 left of 45
assert(l == 5 and x == 24 and n == 4)
l, x, n = XpCurve.add(cfg, 2, 7, 0)
assert(l == 2 and x == 7 and n == 0)
print("XpCurve ok")
```

```luau
-- tests/GemField.spec.luau
local GemField = require("../src/ReplicatedStorage/Shared/GemField")
local f = GemField.new(2)
assert(GemField.add(f, 0, 0, 1) == 1 and GemField.add(f, 10, 0, 3) == 2)
assert(GemField.add(f, 5, 5, 1) == nil and f.count == 2) -- full: nothing added (Review Focus 4)
local got = {}
local total = GemField.collect(f, 0, 3, 4, function(id, xp)
	got[id] = xp
end)
assert(total == 1 and got[1] == 1 and f.count == 1 and f.ids[1] == 2 and f.xs[1] == 10)
assert(GemField.collect(f, 10, 4.01, 4, function() end) == 0) -- 4.01 away: outside
assert(GemField.collect(f, 10, 4, 4, function() end) == 3 and f.count == 0) -- exactly radius away: inclusive

-- ids stay in u16 and never equal a live id past 65535 adds (each gem at its own x)
local ring = GemField.new(3)
local live = {}
for n = 1, 70000 do
	if ring.count == 3 then
		live[ring.ids[1]] = nil
		GemField.collect(ring, ring.xs[1], 0, 0, function() end)
	end
	local id = assert(GemField.add(ring, n, 0, 1))
	assert(id >= 1 and id <= 65535 and not live[id])
	live[id] = true
end
print("GemField ok")
```

- [ ] **Step 2: Run to see both fail**

Run: `lune run tests/XpCurve.spec` and `lune run tests/GemField.spec`
Expected: FAIL (module not found).

- [ ] **Step 3: Implement** both modules (`--!strict`, no requires).
- [ ] **Step 4: Run to see both pass**

Run: `lune run tests/XpCurve.spec` and `lune run tests/GemField.spec`
Expected: `XpCurve ok` and `GemField ok`.

- [ ] **Step 5: Lint, format, commit**

```bash
selene src && stylua src
git add src/ReplicatedStorage/Shared tests
git commit -m "feat: add XpCurve and GemField"
```

### Task 4: SnapshotInterpolator.remove with tombstone

**Files:**
- Modify: `src/ReplicatedStorage/Shared/SnapshotInterpolator.luau`
- Test: `tests/SnapshotInterpolator.spec.luau`

**Interfaces:**
- `Interp` gains `removed: { [number]: number }` (id to the `now` it was removed).
- Produces `SnapshotInterpolator.remove(i: Interp, id: number, now: number): boolean`: swap-removes the id keeping `ids` dense, records a tombstone, returns whether the id was present. An unknown id still gets a tombstone (a kill can arrive before the first snapshot of that enemy) and returns false.
- `set` ignores an id whose tombstone is at most `staleSeconds` old. `sweep` deletes older tombstones. The swap-remove code in `sweep` moves into a local function both use.

- [ ] **Step 1: Write the failing spec.** Append before the final print (check the file's existing helper names and reuse them):

```luau
-- remove, with a late snapshot of the dead enemy (Review Focus 1)
local m = SnapshotInterpolator.new(1)
for id = 1, 3 do
	SnapshotInterpolator.set(m, id, 1, id, 0, 10, 0)
end
assert(SnapshotInterpolator.remove(m, 2, 0.5) == true)
assert(m.count == 2 and m.ids[1] == 1 and m.ids[2] == 3 and m.byId[3].slot == 2 and m.byId[2] == nil)
SnapshotInterpolator.set(m, 2, 1, 2, 0, 11, 1.0) -- late packet 0.5 s after the kill
assert(m.count == 2 and m.byId[2] == nil)
SnapshotInterpolator.sweep(m, 2.0, function() end) -- tombstone (0.5) is older than 1 s now
SnapshotInterpolator.set(m, 2, 1, 2, 0, 12, 2.0)
assert(m.count == 3 and m.byId[2] ~= nil) -- the id may be reused later
assert(SnapshotInterpolator.remove(m, 99, 2.0) == false)
SnapshotInterpolator.set(m, 99, 1, 0, 0, 13, 2.1)
assert(m.byId[99] == nil) -- kill that arrived before the first snapshot
```

- [ ] **Step 2: Run to see it fail**

Run: `lune run tests/SnapshotInterpolator.spec`
Expected: FAIL (`remove` is nil).

- [ ] **Step 3: Implement** as described. `new` creates `removed = {}`.
- [ ] **Step 4: Run to see it pass**

Run: `lune run tests/SnapshotInterpolator.spec`
Expected: the existing OK line, with every older assertion still passing.

- [ ] **Step 5: Lint, format, commit**

```bash
selene src && stylua src
git add src/ReplicatedStorage/Shared tests
git commit -m "feat: add SnapshotInterpolator.remove with tombstone"
```

### Task 5: EnemyService (HP, top-up, separation, HitNearest) and kill handling on the client

**Files:**
- Modify: `src/Server/ServerScriptService/Services/EnemyService.luau`, `src/Client/StarterPlayerScripts/Controllers/EnemyRenderController.luau`

**Interfaces:**
- Consumes `EnemySim`, `SpatialGrid`, `Config.Enemy`, `SnapshotInterpolator.remove` from Tasks 1, 2, 4.
- `EnemyService.Client.Killed = Owl.CreateSignal()` (reliable). Payload: a flat array of enemy ids.
- Produces `EnemyService:HitNearest(x: number, z: number, range: number, count: number, damage: number, hitXZ: { number }, deadXZ: { number }): (number, number)`. Damages the `count` nearest enemies within `range`. Writes the position of each enemy hit as `hitXZ[2k-1], hitXZ[2k]` and each kill's position into `deadXZ` the same way, returns `(hits, kills)`. Killed enemies are removed (descending index order), their ids sent once through `Killed:FireAll(ids)`, and a kill count is added to the stats line. Callers own and reuse `hitXZ` and `deadXZ`.
- The one-time spawn in `OwlOnCharacterAdded` is deleted. Each tick, after reading targets, `_topUp` spawns up to `Config.Enemy.TopUpPerTick` enemies (kind 1, HP `Config.Enemy.Hp[1]`) on the ring `SpawnRingMin..SpawnRingMax` around the first living target, until `sim.count == Config.Enemy.PrototypeCount`. It uses one `Random.new(1)` held on the service. No living target: no spawn. The wave director replaces this in M5.
- Tick order: top-up, `EnemySim.step`, `SpatialGrid.rebuild` then `separate` (`SeparationRadius`, `SeparationMaxNeighbors`), encode and fire. The `[EnemyService]` line gains `kills=` (total) and `near=` (enemies within `Config.Player.ContactRadius` of the first target).
- Client: `EnemyRenderController` connects `EnemyService.Killed` in `OwlStart`: for each id, `SnapshotInterpolator.remove(interp, id, os.clock())` and `_release(id)`. `_release` must do nothing when the id has no part (a kill can arrive for an enemy never drawn).

- [ ] **Step 1: Implement the server side** (`EnemyService`).
- [ ] **Step 2: Implement the client side** (`EnemyRenderController`).
- [ ] **Step 3: Check statically**

Run: `selene src && stylua src` then `rojo build default.project.json -o "$(mktemp -d)/check.rbxlx"`
Expected: no errors.

- [ ] **Step 4: Commit**

```bash
git add src
git commit -m "feat: add enemy HP, top-up, separation and kill replication"
```

### Task 6: XpService, GemService and GemController

**Files:**
- Create: `src/Server/ServerScriptService/Services/XpService.luau`, `src/Server/ServerScriptService/Services/GemService.luau`, `src/Client/StarterPlayerScripts/Controllers/GemController.luau`
- Modify: `src/Server/ServerScriptService/Services/PartyService.luau`

**Interfaces:**
- `PartyService:IsAlive(plr: Player): boolean` (reads `_alive`).
- `XpService.Client.Level = Owl.CreateProperty(1)` and `XpService.Client.Progress = Owl.CreateProperty(0)` (0 to 1, `xp / needed`). `XpService:Add(amount: number)` runs `XpCurve.add` on the party's single shared level and xp, sets both Properties only when the value changed, and prints `[XpService] level N` on a level-up. No dependencies.
- `GemService`, `Dependencies = { "RunDirectorService", "PartyService", "XpService" }`. `Client.Added = Owl.CreateSignal()` carries a flat array `{ id, x, z, id, x, z, ... }`; `Client.Collected = Owl.CreateSignal()` carries a flat array of ids. Both reliable.
- `GemService:Drop(x: number, z: number)`: `GemField.add` with `Config.Gem.Xp`; when it returns nil (field full) call `XpService:Add(Config.Gem.Xp)` at once so no XP is lost. Added gems queue for the next flush.
- GemService tick (`Scheduler:Every(1 / Config.Net.TickRate, ...)`, only while running): for each player that `PartyService:IsAlive` and has a root part, `GemField.collect` with `Config.Gem.PickupRadius`, queue collected ids, `XpService:Add(total)`. Then flush the two queues, firing only non-empty ones. Prints `[GemService] gems=N collected=M` every 5 s.
- `GemController`: in `OwlStart`, folder `Gems` in `workspace`. On `Added`, one anchored non-collidable Part per triple (`Config.Gem.Size`, `Color`, `Y`) kept in `id -> Part`. On `Collected`, destroy it. Gems that are already collected when the client joins are not replayed (shortcut: party joins before the run in M4; a late joiner sees only new gems).

- [ ] **Step 1: Implement** the four files and the `IsAlive` addition.
- [ ] **Step 2: Check statically**

Run: `selene src && stylua src` then `rojo build default.project.json -o "$(mktemp -d)/check.rbxlx"`
Expected: no errors.

- [ ] **Step 3: Commit**

```bash
git add src
git commit -m "feat: add shared XP, XP gems and gem rendering"
```

### Task 7: WeaponService and WeaponFxController

**Files:**
- Create: `src/Server/ServerScriptService/Services/WeaponService.luau`, `src/Client/StarterPlayerScripts/Controllers/WeaponFxController.luau`

**Interfaces:**
- Consumes `EnemyService:HitNearest`, `GemService:Drop`, `PartyService:IsAlive`, `RunDirectorService:IsRunning`, `Config.Weapon.Bolt`. `Dependencies = { "RunDirectorService", "EnemyService", "PartyService", "GemService" }`; the chain stays acyclic (RunDirector, Enemy, Party, Xp, Gem, Weapon).
- `WeaponService.Client.Fired = Owl.CreateSignal()` (reliable). Payload: `{ px, pz, t1x, t1z, t2x, t2z, ... }`: the player's position then each target hit.
- Tick `Scheduler:Every(1 / Config.Net.TickRate, ...)`, only while running. Per living player with a root part and `os.clock() >= next[plr]`: call `HitNearest(x, z, Range, Targets, Damage, hitXZ, deadXZ)`; call `GemService:Drop` at each kill position; if `hits > 0`, fire `Fired`. Then `next[plr] = math.max(next[plr] + Cooldown, now)` so a stalled tick does not fire a burst. No enemy in range: nothing fires, nothing is sent. `hitXZ` and `deadXZ` are reused tables. `OwlOnPlayerRemoving` clears the player's entry.
- `WeaponFxController`: in `OwlStart`, on `Fired`, for each target draw one thin anchored Neon Part from the player point to the target (`CFrame.lookAt` at the midpoint, `Size.Z` equal to the length, `Y = Config.Enemy.Y`), removed after `Config.Weapon.Bolt.FxSeconds` with `Debris:AddItem`. Placeholder look.

- [ ] **Step 1: Implement** both files.
- [ ] **Step 2: Check statically**

Run: `selene src && stylua src` then `rojo build default.project.json -o "$(mktemp -d)/check.rbxlx"`
Expected: no errors.

- [ ] **Step 3: Commit**

```bash
git add src
git commit -m "feat: add auto-firing Bolt weapon and bolt effect"
```

### Task 8: HUD XP bar and weapon slot

**Files:**
- Modify: `src/Client/StarterPlayerScripts/Controllers/HudController.luau`

**Interfaces:**
- Consumes `XpService.Level`, `XpService.Progress`, `Config.Weapon.Bolt.Name`.
- `OwlInit` adds `self.XpService = Owl.GetService("XpService")`. Everything else is built in `OwlStart` (MISTAKE.md 3).
- XP bar at the top centre: a fill Frame scaled by `Progress`, and a TextLabel `Lv N` driven by `Level:Observe`. One shared bar for the whole party (GAME_DESIGN.md HUD).
- Weapon slot at the bottom left: a TextLabel showing `Config.Weapon.Bolt.Name`. It is static for now (shortcut: one weapon, no loadout data on the server yet; M4 replaces it with the held weapons). Look is a placeholder.

- [ ] **Step 1: Implement** the two HUD elements.
- [ ] **Step 2: Check statically**

Run: `selene src && stylua src` then `rojo build default.project.json -o "$(mktemp -d)/check.rbxlx"`
Expected: no errors.

- [ ] **Step 3: Commit**

```bash
git add src
git commit -m "feat: add XP bar and weapon slot to the HUD"
```

### Task 9: Gate run and M3 check

**Files:**
- Modify: `docs/run-loop-gate.md`, `MISTAKE.md` (only if a mistake is found and fixed)

**Interfaces:**
- Consumes everything above. Produces the written record that M4 depends on.

Thresholds are the M1 ones plus the M3 behaviour rows (proposal):

| Metric | Pass |
|---|---|
| Server tick (top-up, step, separation, weapon, gems, encode, fire), 300 enemies | average at most 2 ms, max at most 8 ms |
| Client FPS, average over 60 s of walking | at least 55 |
| Payload received per client | at most 40 KB/s |
| Enemies | server count stays 300 (top-up works); client enemy parts within 5 of the server count |
| Spread | standing still for 20 s, `near=` (enemies within 3 studs) at most 12 |
| Combat | `kills=` grows; a bolt line is visible in a screen capture; a killed enemy part disappears on the client |
| XP | gems appear where enemies die and vanish when walked over; `Level` rises above 1; the bar fills and resets |
| Leaks | client gem parts within 3 of the `[GemService]` `gems=` value after 60 s |
| Motion | per-frame on-screen speed of a sampled enemy still p50 near the sim speed (MISTAKE.md 1) |

- [ ] **Step 1:** Ask the user, in a full sentence, to stop `rojo serve` in the main folder, run `rojo serve` from `D:\Github\Roblox\anime-survivals-roblox-m3`, reconnect Studio, and approve a Play started through MCP. Do not start either. After the check, the user switches back to the main folder.
- [ ] **Step 2:** Lower `Config.Enemy.ContactDps` temporarily (for example 0.2) so the player survives 60 s. Restore the file with `git checkout -- <file>` afterwards and never commit the test value (MISTAKE.md 5). Start the recorders from a Client `execute_luau` script with `task.spawn` and drive input inside it with `Humanoid:Move`. Collect the `[EnemyService]` and `[GemService]` lines with `get_console_output`, count `workspace.Enemies` and `workspace.Gems` children on the client, and take a `screen_capture` during fire.
- [ ] **Step 3:** Check the HP, respawn and death paths still hold with the weapon on: after death the weapon stops, the run overlay shows, no more `[EnemyService]` lines (MISTAKE.md 4: also test Reset Character).
- [ ] **Step 4:** Add a dated "M3 check" section to `docs/run-loop-gate.md` with the measured values and pass or fail per row, plus the limits (one player, Studio 60 FPS cap, no mobile, smoothness by statistics, a late joiner sees no earlier gems). If a row fails, change one lever at a time: `Enemy.GridCell` or `SeparationMaxNeighbors` first, cell-table reuse in `SpatialGrid` second, then ask the owner. Record each attempt.
- [ ] **Step 5:** Add a `MISTAKE.md` entry for every mistake found and fixed in M3, in the existing format.
- [ ] **Step 6: Commit**

```bash
git add docs MISTAKE.md
git commit -m "docs: record M3 gate results"
```

---

## Self-Review notes

- **Spec coverage:** Weapons fire automatically (Tasks 5, 7); defeated enemies drop XP gems and collecting fills the shared bar (Tasks 6, 8); one shared XP bar for the party and a party-shaped loop (Tasks 6, 8); the HUD shows XP bar and weapon slot (Task 8); server-authoritative damage, XP and drops, 300+ enemies without lag (Tasks 5, 9); spatial grid for hit tests and separation (Task 2, used for separation; weapon hits use a linear scan of at most 1024 enemies). Level-up choice, pause, weapon list and unlocks are M4 and later and not built here.
- **Deliberate shortcuts:** a single hard-coded weapon read from `Config` (no loadout); gems are not replayed to late joiners; `SpatialGrid.rebuild` allocates per tick; the HUD weapon label is static; level-up only increments the level.
- **Not checked:** whether `Owl.CreateSignal()` with a flat Lua array payload behaves as expected in 1.1.2 (verify in Task 5/6 by reading the Studio console); whether separation holds the 300-enemy ring at 12 touching or fewer is measured only in Task 9.
