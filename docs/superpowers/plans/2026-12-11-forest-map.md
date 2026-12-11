# Forest Map Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A closed forest arena (300 x 210 studs) for runs: green floor, dense tree band at the edge, scattered trees inside; players and enemies stay inside it.

**Architecture:** One pure Shared module (`Arena`) holds the rules (fold a spawn point back inside, tree positions from a seed) and has a Lune spec. `Config.Maps.Forest` is the data row. A Run-only `MapService` builds the scene from it at server start. Players are limited to the arena by the server (`PartyService`) and by a small client `ArenaController`; enemies by one new pure pass, `EnemySim.clamp`. The old party camera is deleted (owner, 2026-12-11): no camera lock, no shared frame, players move freely inside the arena. The new camera system is a later project, not part of this plan.

**Tech Stack:** Luau, OwlKnit 1.1.2, Rojo, Lune specs (`lune run tests/<Name>.spec`), selene, StyLua, Roblox Studio MCP for the playtest.

**Spec:** [docs/superpowers/specs/2026-12-11-forest-map-design.md](../specs/2026-12-11-forest-map-design.md)

## Global Constraints

- Server authoritative: the server builds the map and limits enemies; the player limit runs on the server (`PartyService`) and on the local client (`ArenaController`, so the server never has to pull back someone who is only lagging).
- Owner decision, 2026-12-11: delete `CameraController`; no camera lock and no shared frame any more ("free"). The camera is Roblox's default until the new camera system exists. `DebugCameraController` (key T) stays.
- Arena 300 x 210 studs: `HalfX = 150`, `HalfZ = 105`, centred on the origin. `Margin = 4`: the limit is `Half - Margin`. Tree band `BandDepth = 40`. All proposals, kept in `Config.Maps.Forest` only.
- Trees never block anything: every tree part has `CanCollide = false`. Only the arena limit stops movement.
- `Config.Run.Map = "Forest"` stands in for map choice. No lobby change, no teleport change, no per-map enemies.
- `Config.Camera` and the `CameraLock` property are left in place for the new camera system; nothing reads them after Task 6.
- Pure Shared modules take plain numbers and tables, never `Color3` or `Vector3` (Lune has neither, and `Config` cannot be required from a spec). Specs use `assert(cond, "message")` (memory: assert-needs-message-in-tests).
- Do not use `--!strict` in files that require OwlKnit.
- Edit source with the Edit tool, not a scripted replace (MISTAKE 23).
- `rojo serve` is the owner's; never start it. Studio changes and Play need the owner's OK first. `StudioMode` stays `Run`.
- Test with 200 enemies at most (`Config.Timeline.PeakCount`).
- Before any commit run `selene src` and `stylua src`. Commit only when the owner asks.

## Review Focus

- A player at the wall, and a revived player at a corpse near the wall: stay inside the limit. Pinned in Task 6 (server clamp and client clamp use the same numbers plus the server tolerance).
- A wave spawned while the player stands at the wall: positions past the limit are folded back inside, not clamped onto the wall line, so the wave does not pile on one line. Pinned in Task 1 (`Arena.fold`) and Task 5.
- A player in a corner: both axes limit independently. Checked in Task 7.
- Knockback, carry or separation pushing an enemy out of the arena in the same tick: the clamp runs after `SpatialGrid.separate`. Pinned in Task 2 and checked in Task 7.
- A bad map row (non-positive limit, spacing 0, unknown `Config.Run.Map`) must stop the server at start, not break a run. Pinned in Task 3.

## File Structure

- Create `src/ReplicatedStorage/Shared/Arena.luau`: `fold`, `treePositions` (pure).
- Create `tests/Arena.spec.luau`.
- Modify `src/ReplicatedStorage/Shared/EnemySim.luau` and `tests/EnemySim.spec.luau`: add `EnemySim.clamp`.
- Create `src/ReplicatedStorage/Shared/Config/Maps/Forest.luau`; modify `src/ReplicatedStorage/Shared/Config/init.luau`: `Config.Maps`, `Config.Run.Map`, validation.
- Create `src/Server/ServerScriptService/Services/Run/MapService.luau`.
- Modify `src/Server/ServerScriptService/Services/Run/EnemyService.luau`: spawn fold and the clamp pass.
- Delete `src/Client/StarterPlayerScripts/Controllers/Run/CameraController.luau`. Create `src/Client/StarterPlayerScripts/Controllers/Run/ArenaController.luau`.
- Modify `src/Server/ServerScriptService/Services/Run/PartyService.luau`: `_keepInFrame` becomes `_keepInArena`, arena only.
- Modify `src/ReplicatedStorage/Shared/PartyCamera.luau` and `tests/PartyCamera.spec.luau`: remove `range` and `stop` (only the frame used them); `Config/init.luau`: `FrameHalfX/Z` and `FrameMargin` go, `EdgeMargin` comes.
- Modify `GAME_DESIGN.md`, `DEVELOPMENT.md` (and `MISTAKE.md` if the playtest finds one).

### Task 0: Branch

- [ ] **Step 1:** Ask the owner to stop `rojo serve`. Wait for the answer.
- [ ] **Step 2:** `git checkout -b feature/forest-map develop`. The untracked spec and plan files come along.
- [ ] **Step 3:** Ask the owner to start `rojo serve` again and reconnect Studio.

### Task 1: `Shared/Arena.luau`

**Files:**
- Create: `src/ReplicatedStorage/Shared/Arena.luau` (`--!strict`, pure)
- Test: `tests/Arena.spec.luau`

**Interfaces:**
- Produces:
  - `Arena.fold(v: number, limit: number): number`: `v` if `|v| <= limit`, else mirrored back inside around the limit (`sign * math.clamp(2 * limit - |v|, -limit, limit)`).
  - `type Tree = { x: number, z: number, scale: number, band: boolean }`
  - `type ArenaMap = { HalfX: number, HalfZ: number, Margin: number, Trees: { BandDepth: number, Spacing: number, Scatter: number, ClearRadius: number, Seed: number } }`
  - `Arena.treePositions(map: ArenaMap): { Tree }`

- [ ] **Step 1: Write the failing spec** `tests/Arena.spec.luau`, requiring `../src/ReplicatedStorage/Shared/Arena`. Assertions, each with a message:
  - `Arena.fold`: `fold(10, 146) == 10`, `fold(160, 146) == 132`, `fold(-160, 146) == -132`, `fold(146, 146) == 146`, and `fold(500, 146)` is within `[-146, 146]`.
  - `treePositions` with `map = { HalfX = 150, HalfZ = 105, Margin = 4, Trees = { BandDepth = 40, Spacing = 7, Scatter = 60, ClearRadius = 15, Seed = 11 } }`:
    - same map twice gives the same count and the same first and last `x, z`; `Seed = 12` gives a different first `x, z`;
    - every `band` tree has `not (|x| <= 150 and |z| <= 105)` and `|x| <= 150 + 40 + 7` and `|z| <= 105 + 40 + 7`;
    - exactly 60 trees have `band == false`, each with `|x| <= 146`, `|z| <= 101` and `x*x + z*z >= 15*15`;
    - at least 150 band trees;
    - no gap in the first layer: for `z = -105 .. 105` step 1, some band tree lies within `2 * 7` studs of `(153.5, z)`; likewise for `x = -150 .. 150` step 1 against `(x, 108.5)`.
- [ ] **Step 2:** `lune run tests/Arena.spec`. Expected: fails, module not found.
- [ ] **Step 3:** Implement `Arena.fold`.
- [ ] **Step 4:** Implement `Arena.treePositions`. Own small seeded generator (a linear congruential step on `Trees.Seed`); Lune has no `Random`, and `math.randomseed` is global state. Band: concentric rectangles at offsets `d = Spacing / 2 + k * Spacing` for `k = 0, 1, ...` while `d < BandDepth`, each of half sizes `(HalfX + d, HalfZ + d)`; walk the perimeter placing `ceil(perimeter / Spacing)` trees evenly, each jittered by up to `0.3 * Spacing` along and across, `scale` in `0.8 .. 1.3`, `band = true`. Scatter: `Trees.Scatter` points drawn uniformly inside `|x| <= HalfX - Margin`, `|z| <= HalfZ - Margin`, redrawn while within `ClearRadius` of the origin, `band = false`.
- [ ] **Step 5:** `lune run tests/Arena.spec`. Expected: passes with no output.
- [ ] **Step 6:** `selene src`, `stylua src`.

### Task 2: `EnemySim.clamp`

**Files:**
- Modify: `src/ReplicatedStorage/Shared/EnemySim.luau` (next to `step`)
- Test: `tests/EnemySim.spec.luau`

**Interfaces:**
- Produces: `EnemySim.clamp(sim: Sim, limitX: number, limitZ: number)`: every live enemy's `xs[i]`, `zs[i]` clamped to `[-limitX, limitX]`, `[-limitZ, limitZ]`. Touches nothing else (a knock in progress keeps its velocity).

- [ ] **Step 1:** Add to `tests/EnemySim.spec.luau`: a sim with enemies at (200, 0), (-300, 50), (10, -400), (5, 5); after `EnemySim.clamp(s, 146, 101)` they are at (146, 0), (-146, 50), (10, -101), (5, 5); an enemy given `EnemySim.knock(s, i, 1, 0, 10, 1)` keeps `kvx[i]` and `kbs[i]` unchanged after clamp.
- [ ] **Step 2:** `lune run tests/EnemySim.spec`. Expected: fails, `clamp` is nil.
- [ ] **Step 3:** Implement `EnemySim.clamp` with `math.clamp` over `1 .. sim.count`.
- [ ] **Step 4:** `lune run tests/EnemySim.spec`, `lune run tests/CrowdSim.spec`, `lune run tests/Knockback.spec`. Expected: all pass.

### Task 3: Map data and validation

**Files:**
- Create: `src/ReplicatedStorage/Shared/Config/Maps/Forest.luau`
- Modify: `src/ReplicatedStorage/Shared/Config/init.luau`

**Interfaces:**
- Produces: `Config.Maps.Forest` with fields `Name = "Forest"`, `HalfX = 150`, `HalfZ = 105`, `Margin = 4`, `Floor = { Color: Color3, Material: Enum.Material }`, `Outside: Color3`, `Trees = { BandDepth = 40, Spacing = 7, Scatter = 60, ClearRadius = 15, Seed = 11, Trunk: Color3, Leaves: Color3 }`; and `Config.Run.Map = "Forest"`. The numeric fields match `Arena.ArenaMap`.

- [ ] **Step 1:** Create `Forest.luau` (forest green floor, a darker green `Outside`, brown trunk, two greens for leaves; the exact colours are judged in Task 7). Add `Config.Maps = { Forest = require(script.Maps.Forest) }` after `Config.Weapons`, with a comment line like the weapons one, and `Map = "Forest"` in `Config.Run`.
- [ ] **Step 2:** In `Config.validate()` assert, per map: `def.Name == id`; `HalfX - Margin > 0` and `HalfZ - Margin > 0`; `Trees.Spacing > 0` and `Trees.BandDepth >= Trees.Spacing`; and `Config.Maps[Config.Run.Map]` exists. Messages name the map, like the existing asserts.
- [ ] **Step 3:** In Studio's server console (Task 7) a bad row shows the assert; before that, check the file reads: `selene src`, `stylua src`.

### Task 4: `MapService`

**Files:**
- Create: `src/Server/ServerScriptService/Services/Run/MapService.luau` (loaded by the Run folder, no registration)

**Interfaces:**
- Consumes: `Config.Maps[Config.Run.Map]` (Task 3), `Arena.treePositions` (Task 1).
- Produces: `Workspace.Map` folder with `Floor` (green, `2 * (HalfX + BandDepth)` by `2 * (HalfZ + BandDepth)`, top face at y = 0), `Outside` (2048 x 2048, `Outside` colour, top face at y = -0.1 so it never z-fights `Floor`) and a `Trees` folder.

- [ ] **Step 1:** Write the Service: `Owl.CreateService({ Name = "MapService" })`, building in `OwlInit` (it runs before any `OwlStart`, so the map exists before the run can start). Destroy `Workspace.Ground` and `Workspace.Baseplate` if present (`FindFirstChild`, MISTAKE 12). All parts `Anchored = true`, `CanCollide = false`, `CanQuery = false`, `CanTouch = false`. Print one line with the tree and part counts: `[MapService] map built trees=<n> parts=<n>`.
- [ ] **Step 2:** The tree is one local function `makeTree(tree, cfg)`: a trunk box plus two stacked leaf boxes, sizes scaled by `tree.scale`, studs on top faces for the voxel look. Keep it one function: the generator model replaces it later.
- [ ] **Step 3:** `selene src`, `stylua src`.

### Task 5: Enemies stay inside

**Files:**
- Modify: `src/Server/ServerScriptService/Services/Run/EnemyService.luau` (`_spawnAt` at line 244; `_tick` after `SpatialGrid.separate`)

**Interfaces:**
- Consumes: `Arena.fold` (Task 1), `EnemySim.clamp` (Task 2), `Config.Maps[Config.Run.Map]`.

- [ ] **Step 1:** In `OwlInit` set `self._limitX, self._limitZ = map.HalfX - map.Margin, map.HalfZ - map.Margin`.
- [ ] **Step 2:** In `_spawnAt` fold the spawn point: `x, z = Arena.fold(x, self._limitX), Arena.fold(z, self._limitZ)`.
- [ ] **Step 3:** In `_tick`, right after the `SpatialGrid.separate(...)` call and inside the same not-paused branch, call `EnemySim.clamp(sim, self._limitX, self._limitZ)`. Positions change only in `EnemySim.step`, `SpatialGrid.separate` and `EnemySim.spawn`: confirm with `grep -n "xs\[" src/Server src/ReplicatedStorage/Shared` that nothing else writes them.
- [ ] **Step 4:** `selene src`, `stylua src`, `lune run tests/CrowdSim.spec`.

### Task 6: Camera removed, players stay inside

**Files:**
- Delete: `src/Client/StarterPlayerScripts/Controllers/Run/CameraController.luau`
- Create: `src/Client/StarterPlayerScripts/Controllers/Run/ArenaController.luau`
- Modify: `src/Server/ServerScriptService/Services/Run/PartyService.luau` (`_keepInFrame` at line 194, called at lines 268 and 313)
- Modify: `src/ReplicatedStorage/Shared/PartyCamera.luau`, `tests/PartyCamera.spec.luau`, `src/ReplicatedStorage/Shared/Config/init.luau` (`Config.Party`)

**Interfaces:**
- Consumes: `Config.Maps[Config.Run.Map]` (Task 3).
- Produces: `Config.Party.EdgeMargin = 10` (how far past the arena limit the server tolerates before pulling a player back; replaces `FrameMargin`); `PartyService:_keepInArena()`.

- [ ] **Step 1:** Delete `CameraController.luau`. `grep -rn "CameraController" src` must then show only `DebugCameraController` and comments. In `DebugCameraController.luau` leave the code; its comment saying it runs after `CameraController` is now stale: change that one comment.
- [ ] **Step 2:** `ArenaController` (a Controller in `Controllers/Run/`): one `Owl.Util.Scheduler:OnRender(fn, { Interval = 0 })` (MISTAKE 2) that clamps the local character's `HumanoidRootPart` to `|x| <= HalfX - Margin`, `|z| <= HalfZ - Margin` and moves the character by the difference with `PivotTo` when it is outside. Nothing else: no camera.
- [ ] **Step 3:** `PartyService`: rename `_keepInFrame` to `_keepInArena` and both calls. Its body keeps the `_accepted` bookkeeping (last allowed position, `_standing`) but the limit is now only `math.clamp` of x and z to `HalfX - Margin + Config.Party.EdgeMargin` and the z equivalent. Delete the frame and lock branches inside it and the `PartyCamera` frame use. Leave `_lock`, `CameraLock` and `_center` (the revive and coffin code uses them; the new camera system decides their fate).
- [ ] **Step 4:** `PartyCamera.luau`: remove `PartyCamera.range` and `PartyCamera.stop` (the frame and the old camera were their only users); keep `center` (used by `_center`). In `tests/PartyCamera.spec.luau` keep only the `center` assertions and the final print. In `Config.Party` remove `FrameHalfX`, `FrameHalfZ`, `FrameMargin`, add `EdgeMargin = 10`; `grep -rn "FrameHalf\|FrameMargin" src tests` must find nothing.
- [ ] **Step 5:** `selene src`, `stylua src`, `lune run tests/PartyCamera.spec`, and every other spec still passes.

### Task 7: Studio check and docs

Needs the owner's OK before anything in Studio ("which one: the playtest with Play and MCP reads").

- [ ] **Step 1:** Ask the owner for OK. Then Play with `StudioMode = Run`. `get_console_output`: `[MapService] map built` appears before `[RunDirectorService] run started`, no errors, no warning at startup.
- [ ] **Step 2:** `execute_luau` (Server): `Workspace:FindFirstChild("Ground")` and `"Baseplate"` are nil; `Workspace.Map.Floor.Size` is 380 x 290; only `Floor` and `Outside` have `CanCollide`, and the character's Y a few seconds after the run starts is about 3 (not below the floor).
- [ ] **Step 3:** Walk a solo character into each edge and corner with `user_keyboard_input` (steps of at most 10 000 ms); read `HumanoidRootPart.Position` from a Client `execute_luau`: stops at |x| = 146, |z| = 101 within 1 stud, with no rubber-banding (positions over 2 s stay still, not jumping back and forth). A character that did not move is not proof (MISTAKE 5): first confirm a free character moves.
- [ ] **Step 4:** `screen_capture` at the north wall, a corner and the south wall with the debug camera (key T, a view from above): trees and dark forest floor past the arena, no grey, no void. The band depth 40 was sized for the old camera; it is judged again when the new camera exists. If the debug view shows void within 40 studs of the wall, lower `Spacing` in `Forest.luau`, wait 2 s for Rojo, capture again.
- [ ] **Step 5:** With 200 enemies (the peak; reach it by the run clock or `Config.Timeline` test values, never commit a test value), a Client script reads every enemy part's position over 60 s and reports any outside the limit: expected none. FPS in its own Play with only the frame counter, against the same count after removing the trees in Edit and restoring (MISTAKE 5). The tree part count comes from the `MapService` log line.
- [ ] **Step 6:** Judge the tree and floor colours from the game camera (MISTAKE 13, 22); adjust `Forest.luau`.
- [ ] **Step 7:** Docs. `GAME_DESIGN.md`: in Maps, the forest map is built (closed arena 300 x 210, tree band, enemies and players inside, `Config.Run.Map`); in Look and in Co-op death and revive, the fixed camera, the shared frame and the camera lock are removed (owner, 2026-12-11) and the new camera system is to be designed, with the revive rules left as they are. `DEVELOPMENT.md`: layout line for `Config/Maps/<Id>.luau`, `MapService`, and how to add a map. `MISTAKE.md`: an entry for anything the playtest found.
- [ ] **Step 8:** `selene src`, `stylua src`, all `lune run tests/<Name>.spec` pass. Then ask the owner whether to commit (message written by Claude, with the attribution line).
