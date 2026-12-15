# M5b Shooters and Chest Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add enemies that shoot, and a treasure chest that a killed boss drops and a player opens by walking into it.

**Architecture:** A shooter is enemy kind 3 in `EnemySim`. Bullets fly straight, so the server sends each one once when fired and again only if it hits; clients move them on their own and stop while the run is paused. A new `ChestService` owns chests and the opening pause.

**Tech Stack:** Luau, Rojo, OwlKnit 1.1.2 (OwlAction for input), Lune, selene, StyLua.

**Spec:** [GAME_DESIGN.md](../../../GAME_DESIGN.md) (Enemies, Run loop, Input, Cutscenes) and the owner's answers of 2026-12-07 recorded in Task 7.

**Not in this plan:** luck, more than 1 upgrade per chest, a real cutscene, `RunResult` (nothing reads it until the meta project).

## Global Constraints

- Shooters are a smaller share than chasers and fire in random directions. Live bullets have a hard cap.
- Any player may open a chest. It upgrades 1 thing the opener already owns. The whole party pauses while it is open.
- A chest opens when a living player walks into it (owner, 2026-12-07; replaces "Space to open"). Space only skips its cutscene. Bind it through a named action `Confirm` (OwlAction), never a hard-coded key in game logic.
- The server decides hits, which chest opens and what it upgrades. Clients send intent only, with no arguments.
- Client methods are rate limited. A service with a Property must accept the empty property read (MISTAKE.md 9).
- Pure Shared modules are `--!strict`, require nothing and have a Lune spec.
- All numbers are builder proposals and live in `Config.luau`.
- Run `selene src` and `stylua src` before every commit. Claude never starts `rojo serve`.

## Review Focus

1. A level-up or chest pause freezes bullets on the server and the client; none hits during or jumps after. Task 7.
2. A chest does not open during another pause, for a dead player, or from far away. Task 7.
3. The opener leaves, or the run ends, while a chest is open: nobody stays paused or stuck with the panel. Task 5.
4. A loadout with everything at max level: the chest still opens and closes, saying there is nothing to upgrade. Task 2.
5. Two chests close together: only one opens at a time, the other after the first closes. Task 5.

---

### Task 1: Projectiles

**Files:** Create `src/ReplicatedStorage/Shared/Projectiles.luau`; test `tests/Projectiles.spec.luau`.

**Interfaces:**
- `Projectiles.new(capacity: number)` returns `{ count, capacity, ids, xs, zs, vxs, vzs, lifes, nextId }`, live entries at 1..count.
- `Projectiles.fire(p, x, z, vx, vz, life): number?` returns the new id, or nil at capacity.
- `Projectiles.step(p, dt)` moves every bullet and removes those whose life reaches 0.
- `Projectiles.take(p, x, z, radius, out: { number }): number` removes every bullet within `radius` (inclusive), writes their ids to `out[1..n]`, returns n.

- [ ] **Step 1: Write the failing spec**

```luau
local P = require("../src/ReplicatedStorage/Shared/Projectiles")

local p = P.new(2)
assert(P.fire(p, 0, 0, 10, 0, 1) == 1 and P.fire(p, 5, 0, 0, 0, 3) == 2)
assert(P.fire(p, 0, 0, 0, 0, 1) == nil and p.count == 2) -- cap

P.step(p, 0.5)
assert(p.xs[1] == 5 and p.zs[1] == 0)
P.step(p, 0.5) -- the first one's life is over
assert(p.count == 1 and p.ids[1] == 2)

local out = {}
assert(P.take(p, 7, 0, 1.9, out) == 0)
assert(P.take(p, 7, 0, 2, out) == 1 and out[1] == 2 and p.count == 0)

-- several hits at once, none skipped by the swap-remove
local q = P.new(8)
for _ = 1, 5 do
	P.fire(q, 0, 0, 0, 0, 1)
end
P.fire(q, 50, 0, 0, 0, 1)
assert(P.take(q, 0, 0, 1, out) == 5 and q.count == 1 and q.xs[1] == 50)
assert(P.fire(q, 0, 0, 0, 0, 1) == 7) -- ids are never reused
print("Projectiles ok")
```

- [ ] **Step 2:** `lune run tests/Projectiles.spec`. Expected: FAIL, module not found.
- [ ] **Step 3:** Implement it. Remove by swap with the last entry, iterating from `count` down to 1.
- [ ] **Step 4:** Run again. Expected: `Projectiles ok`.
- [ ] **Step 5:** Commit this plan, the module and the spec: `feat: add Projectiles`.

### Task 2: Loadout.upgradable

**Files:** Modify `src/ReplicatedStorage/Shared/Loadout.luau`; test `tests/Loadout.spec.luau`.

**Interfaces:** `Loadout.upgradable(l, maxLevel): { { kind: string, id: string } }`: every held entry below `maxLevel`, weapons first.

- [ ] **Step 1: Add to the spec, before the final print**

```luau
local u = Loadout.new({ "Bolt" })
Loadout.grant(u, "item", "Might", 6, 5)
local list = Loadout.upgradable(u, 5)
assert(#list == 2 and list[1].kind == "weapon" and list[1].id == "Bolt" and list[2].kind == "item")
for _ = 1, 4 do
	Loadout.grant(u, "weapon", "Bolt", 6, 5)
end
list = Loadout.upgradable(u, 5)
assert(#list == 1 and list[1].id == "Might") -- maxed entries drop out
assert(#Loadout.upgradable(u, 1) == 0) -- everything at max
```

- [ ] **Step 2:** `lune run tests/Loadout.spec`. Expected: FAIL.
- [ ] **Step 3:** Implement. **Step 4:** Run: `Loadout ok`. **Step 5:** Commit: `feat: list upgradable loadout entries`.

### Task 3: Server shooters and bullets

**Files:** Modify `Config.luau`, `EnemyService.luau`, `PartyService.luau`, `RunDirectorService.luau`.

**Interfaces:**
- `Config.Enemy` arrays gain kind 3: speed `6`, color `Color3.fromRGB(230, 140, 40)`, size `Vector3.new(2, 3, 2)`, HP `20`, contact DPS `1`. A shooter walks like a chaser and also shoots.
- `Config.Shooter = { Share = 0.1, From = 60, FireEvery = 3, Speed = 20, Life = 4, Damage = 5, HitRadius = 1.5, Capacity = 120 }`.
- `EnemyService.Client.Bullets`: signal, flat array `id, x, z, vx, vz, ...` of bullets fired this tick.
- `EnemyService.Client.BulletsGone`: signal, array of ids that hit a player.
- `EnemyService:TakeBulletHits(x, z): number`: removes the bullets within `HitRadius`, sends `BulletsGone`, returns total damage (`Damage` x the time damage multiplier per bullet).
- `RunDirectorService.Client.Paused = Owl.CreateProperty(false)`, set by `Pause` and `Resume`.

- [ ] **Step 1:** Spawner: a new wave enemy is kind 3 when `elapsed >= From` and a random number is below `Share`, else kind 1.
- [ ] **Step 2:** Inside the not-paused block of `_tick`: `Projectiles.step`, then each kind-3 enemy fires with probability `dt / FireEvery` at a random angle (this needs no per-enemy cooldown state). Send the tick's new bullets in one `Bullets` call.
- [ ] **Step 3:** `PartyService:_tick`: HP loses `ContactDamage * dt + TakeBulletHits(x, z)`, for living players only.
- [ ] **Step 4:** `RunDirectorService`: add and set `Paused`.
- [ ] **Step 5:** All specs, `selene src`, `stylua src`. Commit: `feat: add shooters and server bullets`.

### Task 4: Client bullets

**Files:** Create `src/Client/StarterPlayerScripts/Controllers/BulletController.luau`.

- [ ] **Step 1:** Keep `id -> { part, x, z, vx, vz, life }`. `Bullets` adds a pooled neon ball (size 1.2, y 1.5, no collide, query, touch or shadow); `BulletsGone` releases. Each frame (`Scheduler:OnRender(fn, { Interval = 0 })`), unless `Paused`, advance by `dt` and release at life 0; move with `BulkMoveTo`. Release everything when `RunDirectorService.State` is not `"Running"`. Comment the shortcut: a client that joins mid-flight misses bullets already in the air.
- [ ] **Step 2:** `selene src`, `stylua src`, `rojo build`. Commit: `feat: draw enemy bullets`.

### Task 5: ChestService

**Files:** Create `src/Server/ServerScriptService/Services/ChestService.luau`; modify `EnemyService.luau`, `Config.luau`.

**Interfaces:**
- `Config.Chest = { OpenRadius = 3, Seconds = 5 }`.
- `EnemyService:TakeBossDeaths(): { number }`: `x, z` pairs of bosses killed since the last call, collected in `HitNearest`.
- `ChestService.Client.Chests`: Property, flat array `id, x, z, ...`.
- `ChestService.Client.Opened`: signal `(userId, kind, id, level, seconds)`; `kind` and `id` are `""` and `level` is 0 when nothing could be upgraded.
- `ChestService.Client.Closed`: signal.
- `ChestService.Client:Skip(plr): boolean`. There is no client method to open: the server sees the player reach the chest.
- `Dependencies = { "RunDirectorService", "EnemyService", "PartyService", "LoadoutService" }`; inbound middleware `RateLimiter.perPlayer(5, 1, "ChestService")`.

- [ ] **Step 1:** A tick (at `Config.Net.TickRate`) turns boss deaths into chests, closes an open chest after `Seconds`, and forgets it if the run is over.
- [ ] **Step 2:** In the same tick, only while the run is active (not paused): the first living player within `OpenRadius` of a chest opens that one chest. Grant one random `Loadout.upgradable` entry to that player, pause, fire `Opened` to all, and stop looking until it closes.
- [ ] **Step 3:** `Skip` works only for the opener while open. Closing (skip, timeout, opener leaving) resumes and fires `Closed`.
- [ ] **Step 4:** `selene src`, `stylua src`, `rojo build`. Commit: `feat: add boss chest`.

### Task 6: ChestController

**Files:** Create `src/Client/StarterPlayerScripts/Controllers/ChestController.luau`.

- [ ] **Step 1:** Draw one gold block per entry of `Chests` (size 4 x 3 x 3).
- [ ] **Step 2:** ActionMap `{ Name = "Run", Priority = Enum.ContextActionPriority.High.Value, Actions = { Confirm = { Enum.KeyCode.Space, Enum.KeyCode.ButtonA } } }`. On `"Begin"`: call `Skip()` if my own chest panel is open, else do nothing.
- [ ] **Step 3:** `Opened` shows a placeholder panel: `Chest`, then `<Name>  Lv <n>` or `Nothing to upgrade`; for other players add `Another player opened it`. `Closed`, or a State other than `"Running"`, hides it.
- [ ] **Step 4:** `selene src`, `stylua src`, `rojo build`. Commit: `feat: show chests and skip with the Confirm action`.

### Task 7: Studio check and design record

**Files:** Modify `docs/superpowers/checks/run-loop-gate.md`, `GAME_DESIGN.md`.

- [ ] **Step 1:** Ask the user to run `rojo serve`, connect Studio and approve Play. Temporarily set `BossEvery = 20`, boss HP `100`, `Shooter.From = 0`, low contact damage. Never commit these.
- [ ] **Step 2:** Check and record:

| Check | Pass |
|---|---|
| Shooters | orange enemies exist; live bullets never exceed 120 |
| Hit | a bullet on a standing player lowers HP and disappears |
| Pause | bullet positions unchanged for the whole pause, no jump after |
| Chest | a dead boss leaves one; walking into it upgrades one owned thing; Space skips |
| No open | a chest stays closed during a level-up and for a dead player |
| Timeout | the panel closes by itself after 5 s and the run resumes |
| Wipe while open | "Run over", no panel left |
| Gate | server tick avg at most 2 ms; enemy payload at most 40 KB/s |

- [ ] **Step 3:** In `GAME_DESIGN.md`, change the Input section so Space only skips a cutscene and a chest opens on contact. In Run loop, replace the chest line's "1 to 5" with the owner's answer of 2026-12-07: any player may open it; it upgrades 1 to 6 things the opener owns, depending on luck (first version: 1); the party pauses while it is open.
- [ ] **Step 4:** Restore `Config.luau` with git, add an "M5b check" section, add `MISTAKE.md` entries, commit: `docs: record M5b check and chest decisions`.
