# Farm map and map unlock Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A second map (Farm) built from `Farm.luau`, and a map unlock saved per player: a solo run that reaches 20:00 alive unlocks Farm.

**Architecture:** Each map's data names a builder module in `Shared`; `MapService` calls `build(map, parent)`. Pure rules in `Shared/MapUnlock` (Lune spec). The profile holds `Maps` (set of unlocked ids), written by the run server through `PlayerDataService`, read by `LobbyService` (check) and `MapController` (display).

**Tech Stack:** Luau, Rojo, OwlKnit/OwlData (ProfileStore), Lune specs, Roblox Studio MCP.

**Spec:** `docs/superpowers/specs/2026-12-11-farm-map-unlock-design.md`

## Global Constraints

- Arena floor top at y = 0; band -0.25; ground past it -0.5 (spec, Anti-goals).
- `Random.new(seed)`, never `math.randomseed` (spec, Constraints).
- Unlock rule `Unlock = { After = "Forest", Seconds = 1200 }` on Farm; Forest has no `Unlock`.
- Server checks every map id from a client; the client only shows state.
- Before every commit: `selene src` and `stylua src tests`. Edit files with the Edit tool or assert the old text exists (MISTAKE.md 23). No test value is committed. Commit only when asked (the owner asked for commits per task earlier: ask at the end).
- `StudioMode` stays `Run` (DEVELOPMENT.md).

## Review Focus

- A player saved before this change has no `Maps` in the profile: it reads as nothing unlocked, Forest still open (Task 1 spec, Task 4).
- A client sends a map id that does not exist, is not a string, or is locked: the run gets the default map (Task 1 spec, Task 5).
- A party run (more than one player at the start) reaching 20:00 unlocks nothing; a solo player who is down (coffin) at 20:00 unlocks nothing (Task 5).
- The unlock fires once, not on every tick after 20:00 (Task 5).
- A map whose `Unlock.After` is missing or loops: `Config.validate` stops the server at start (Task 2).

---

### Task 1: MapUnlock rules

**Files:** Create `src/ReplicatedStorage/Shared/MapUnlock.luau`, `tests/MapUnlock.spec.luau`.

**Interfaces:**
- Produces: `MapUnlock.isUnlocked(saved: { [string]: boolean }, id: string, maps: { [string]: Map }): boolean`; `MapUnlock.resolve(saved, picked: any, maps, default: string): string`; `MapUnlock.unlocksAt(mapId: string, maps): { { Id: string, Seconds: number } }` (maps whose `Unlock.After == mapId`); `MapUnlock.reason(id, maps): string?` ("Survive 20:00 on Forest", nil when the map has no `Unlock`); `MapUnlock.validate(maps)` (asserts `Unlock.After` is a map and the chain has no loop). `Map = { Unlock: { After: string, Seconds: number }? }`.

- [ ] **Step 1: Write the spec** `tests/MapUnlock.spec.luau` with `maps = { Forest = {}, Farm = { Unlock = { After = "Forest", Seconds = 1200 } } }`. Assertions: `isUnlocked({}, "Forest", maps)` true; `isUnlocked({}, "Farm", maps)` false; `isUnlocked({ Farm = true }, "Farm", maps)` true; `isUnlocked({}, "Nope", maps)` false. `resolve({}, "Farm", maps, "Forest") == "Forest"`; `resolve({ Farm = true }, "Farm", maps, "Forest") == "Farm"`; `resolve({}, 5, maps, "Forest") == "Forest"`; `resolve({}, nil, ...) == "Forest"`; `resolve({ Gone = true }, "Gone", maps, "Forest") == "Forest"`. `unlocksAt("Forest", maps)` is `{ { Id = "Farm", Seconds = 1200 } }`; `unlocksAt("Farm", maps)` is empty. `reason("Farm", maps) == "Survive 20:00 on Forest"`, `reason("Forest", maps) == nil`. `validate` passes on `maps` and errors (use `pcall`) on `After` naming a missing map and on a two-map loop.
- [ ] **Step 2: Run it** `lune run tests/MapUnlock.spec` → fails (module missing).
- [ ] **Step 3: Implement** `MapUnlock.luau` (`--!strict`, pure) with the signatures above. `reason` formats `Seconds` as `M:SS` of minutes (1200 → "20:00").
- [ ] **Step 4: Run it** → passes. Run every spec (`for f in tests/*.spec.luau`) → none fail.

### Task 2: Map data, Forest builder name, Config.validate

**Files:** Modify `src/ReplicatedStorage/Shared/Config/Maps/Forest.luau`, `src/ReplicatedStorage/Shared/Config/init.luau` (Maps table, `validate`); Create `src/ReplicatedStorage/Shared/Config/Maps/Farm.luau`.

**Interfaces:** Consumes `MapUnlock.validate`. Produces `Config.Maps.Farm`; every map has `Builder: string` (a module name in `Shared`).

- [ ] **Step 1:** `Forest.luau` gets `Builder = "ForestArena"`. Create `Farm.luau`: `Name = "Farm"`, `Builder = "FarmArena"`, `HalfX = 150`, `HalfZ = 105`, `Margin = 4`, `BandDepth = 40`, `Seed = 7`, `Unlock = { After = "Forest", Seconds = 1200 }`, `Lighting` (Properties and Effects as in `Forest.luau`, a warmer afternoon: `ClockTime = 15.5`, warm `ColorShift_Top`, same effects), no `Trees`.
- [ ] **Step 2:** `Config.Maps.Farm = require(script.Maps.Farm)`. In `Config.validate` (map loop): assert `type(map.Builder) == "string"` and the module exists (`script.Parent` is `Shared`; `Config` is a folder: check `script.Parent:FindFirstChild(map.Builder)`), check `Trees.Spacing`/`BandDepth` only `if map.Trees`, then after the loop call `MapUnlock.validate(Config.Maps)`. `Forest.luau` keeps `Trees.BandDepth`; `Farm` reads `map.BandDepth`.
- [ ] **Step 3:** run every spec; `selene src`.

### Task 3: Builders and MapService

**Files:** Modify `src/ReplicatedStorage/Shared/ForestArena.luau`, `src/Server/ServerScriptService/Services/Run/MapService.luau`, `tests/ForestArena.spec.luau` (unchanged layout calls); Create `src/ReplicatedStorage/Shared/FarmArena.luau`, `tests/FarmArena.spec.luau`.

**Interfaces:** Both modules: `build(map, parent: Instance): (Folder, number)` (folder named "Map", number = props/trees). `FarmArena.layout(cfg: Cfg, random: () -> number): { Item }` pure, `Cfg = { HalfX, HalfZ, Margin, BandDepth, Seed }`; `Item` as in `Farm.luau` (`n, s, x, y, z, sx, sy, sz, yaw, rx, c, m, cc`).

- [ ] **Step 1: FarmArena spec** `tests/FarmArena.spec.luau` (seeded Park-Miller like `ForestArena.spec`): item count > 500; no item other than names containing "Fence" inside the keep-out rectangle (same test as `Farm.check`); every item inside `outX + 2`, `outZ + 2`; same seed gives the same first and last item; every `y - sy / 2 >= -0.25 - 0.01` for blocks (nothing below the band floor). Run → fails.
- [ ] **Step 2: Implement `FarmArena.luau`** from `Farm.luau`: `--!strict`; `layout(cfg, random)` replaces `math.random` with `random()`; floor constants: arena top 0, `BASE = -0.25`, fence posts and rails stand on 0 (`1 +` becomes `0 +`); drop `Farm.Config`, `Farm.check` (the spec replaces it), the `SpawnLocation`; `build(map, parent)` builds the three slabs (tops -0.5, -0.25, 0), the invisible walls, the props folder, names the folder "Map", parents it, returns it and `#items`. Run spec → passes.
- [ ] **Step 3: ForestArena** `build(map, parent)` reads `HalfX, HalfZ, Margin, Trees.BandDepth, Trees.Seed` from the map and builds its `Cfg`; `layout` unchanged. `MapService`: `local builder = require(ReplicatedStorage.Shared[map.Builder])`, `local folder, count = builder.build(map, workspace)`; print as now.
- [ ] **Step 4:** all specs, `selene src`, `stylua src tests`.

### Task 4: Saved data

**Files:** Modify `src/Server/ServerScriptService/Services/Common/PlayerDataService.luau`.

**Interfaces:** Produces Client property `Unlocked` (sorted list of unlocked map ids, Forest included); server methods `PlayerDataService:UnlockedSet(plr): { [string]: boolean }` and `PlayerDataService:Unlock(plr, id: string): boolean`; the profile schema gets `Maps = {}`; Studio attribute `StudioUnlock` (a map id) unlocks it at load.

- [ ] **Step 1:** schema `Kit.newProfile(Config.Kits)` plus `Maps = {}` (merge into the table passed to `Data.Load`). `_publish` also sets `Unlocked` = ids of `Config.Maps` with `MapUnlock.isUnlocked(profile:Get("Maps") or {}, id, Config.Maps)`.
- [ ] **Step 2:** `UnlockedSet` returns `profile:Get("Maps") or {}` (an empty table when the profile has not loaded). `Unlock(plr, id)` returns false when the profile is missing, the map does not exist, or `Maps.<id>` is already true; otherwise `profile:Set("Maps." .. id, true)`, republishes `Unlocked`, prints `[PlayerDataService] unlocked user=<id> map=<id>`, returns true.
- [ ] **Step 3:** `StudioUnlock` read in Studio only, next to `StudioGrant`.
- [ ] **Step 4:** `selene src`, specs. (Behaviour is checked in Task 7.)

### Task 5: Grant and check

**Files:** Modify `src/Server/ServerScriptService/Services/Run/RunDirectorService.luau`, `src/Server/ServerScriptService/Services/Lobby/LobbyService.luau`.

- [ ] **Step 1: Grant.** In `RunDirectorService` keep `self._solo` (true when exactly one player had arrived when the run started, set where `run started` is printed) and `self._granted = {}`. In the tick after `self._elapsed += dt`: if `self._solo`, for each `{ Id, Seconds }` of `MapUnlock.unlocksAt(Config.Run.Map, Config.Maps)` with `self._elapsed >= Seconds` and not `self._granted[Id]`: set `self._granted[Id] = true` (before anything else, so it fires once), find the one player, and if their character exists, `Humanoid.Health > 0` and `not plr:GetAttribute("Down")`, call `PlayerDataService:Unlock(plr, Id)`. Get the service with `Owl.GetService("PlayerDataService")` in `OwlInit`.
- [ ] **Step 2: Check.** `LobbyService.Client:Play` and `:Start` replace `Config.pickMap(mapId)` with `MapUnlock.resolve(PlayerDataService:UnlockedSet(plr), Config.pickMap(mapId), Config.Maps, Config.Run.Map)`; remove the `shortcut:` comment above `Play`.
- [ ] **Step 3:** `selene src`, specs.

### Task 6: Maps window

**Files:** Modify `src/Client/StarterPlayerScripts/Controllers/Lobby/MapController.luau`.

- [ ] **Step 1:** read `PlayerDataService.Unlocked` (the Client property; get the service as other lobby controllers do) and rebuild when it changes. Rows: every map, ordered by the chain (a map comes after the map it unlocks from; Forest first). A map not in `Unlocked` has no action and `detail = MapUnlock.reason(id, Config.Maps)`, `detailKind = "bad"`; the selection falls back to `Config.Run.Map` when the picked map is locked. Keep the "More maps soon" row last.
- [ ] **Step 2:** `selene src`, `stylua src tests`.

### Task 7: Verify in Studio, docs

- [ ] **Step 1: Docs.** DEVELOPMENT.md Maps paragraph (builders, `Builder`, `StudioUnlock`, `Maps` in the profile) and GAME_DESIGN.md (Farm, solo-only unlock). Update the forest-map design doc header with a line pointing to the new spec.
- [ ] **Step 2: Studio (ask the owner before Play).** (a) Play lobby with `StudioMode` set to `Lobby`: the Maps window shows Farm locked with "Survive 20:00 on Forest"; with `StudioUnlock = Farm` it is selectable. (b) Test value `Config.Run.Map = "Farm"` and `Timeline`/`Unlock.Seconds` lowered (e.g. 20) in a copy of the data, never committed: Farm builds (console `[MapService] map built`), character y = 3, FPS at 150 enemies, and with `Config.Run.Map = "Forest"` and the Farm `Seconds = 20` the console prints `unlocked user=... map=Farm` once; a Studio run does not save across sessions unless API access is on, so check the `Unlocked` property in the same session. Restore every test value.
- [ ] **Step 3:** run every spec, `selene src`, `stylua --check src tests`; report to the owner; commit when asked (separate commits: map builders, unlock).
