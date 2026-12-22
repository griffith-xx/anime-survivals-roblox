# Mage Weapons and Items Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add 6 mage-themed weapons and 6 items to the global level-up pool, open to every player, so they can be used and tested.

**Architecture:** Pure rules go in `Shared` with Lune specs (`EnemySim` slow/pull/farthest/densest, a new `Defense` module for ward, dodge, revive and leech). Servers call them from `EnemyService`, `WeaponService` and `PartyService`. Four weapons reuse existing branches of `WeaponService._fire` (Blast Tag's `_tags`, Seal's `_zones`, the `HitNearest` path, the `Radius` path); only the beam is a new list. Clients only draw, from `DRAW` entries in `WeaponFxController`.

**Tech Stack:** Luau, OwlKnit services/controllers, Rojo, Lune specs, selene, StyLua.

**Spec:** [2026-12-20-mage-weapons-items-design.md](../specs/2026-12-20-mage-weapons-items-design.md)

## Global Constraints

- Server decides damage, slow, shield, revive, dodge and heal; the client only draws and sends nothing new.
- A boss, miniboss and Death are never slowed or pulled: use `Config.Enemy.Heavy` as the immune set, as knockback does.
- New tests use `assert(cond, "message")` (memory: assert-needs-message). Run a spec with `lune run tests/<Name>.spec`.
- Test with 100 enemies at most (`Config.Timeline.PeakCount`). Studio changes and any Play need the owner's OK first.
- Before any commit: `selene src` and `stylua src`. Commit and push only when the owner asks, so this plan has no commit steps.
- Per-run state lives on the player, never on the character (MISTAKE_INDEX 4); test party rules with 3 players (10).
- Every new weapon and item is added to `Config.Unlocked` (owner chose option A, 2026-12-20); unlock rules come later.
- Icons are the owner's: new rows use `Icon = ""` until given. Sounds: none yet.
- VFX are code-built with the `roblox-vfx` skill; load it before each client task.
- All numbers are proposals.

## Review Focus

- A slow must never apply to a boss, miniboss or Death, and a new slow must not shorten or weaken one already running. Pinned in Task 1.
- Void Orb's pull must never carry an enemy past the orb's centre when it is closer than the pull distance. Pinned in Task 1.
- Continuous contact damage must pop the ward once, give the 1.5 s window, then wait the recharge before it pops again. Pinned in Task 2.
- Phoenix Feather works once per run and is not given back by a respawn or by taking the item again. Pinned in Task 2.
- Soul Vial must not heal more than 3% max HP in one second however many enemies die in one blast. Pinned in Task 2.
- A weapon with nothing in reach (Meteor, Owl, Beam, Void Orb, Frost Nova, Missiles) must not fire and must not start its cooldown. Checked in the Studio tasks (Task 9, 17).

## Files

- Modify `src/ReplicatedStorage/Shared/EnemySim.luau`: slow arrays, `slow`, `slowAll`, `farthest`, `knockToward`, `densest`.
- Create `src/ReplicatedStorage/Shared/Defense.luau`: pure ward, dodge, revive, leech rules.
- Modify `src/ReplicatedStorage/Shared/Loadout.luau`: new mod keys, `weaponStats` fields.
- Modify `src/ReplicatedStorage/Shared/Config/init.luau`: `ITEM_STATS`, `Config.Defense`, weapon registry, `Config.Unlocked`.
- Modify `src/ReplicatedStorage/Shared/Config/Items.luau`: 6 rows. Create 6 files in `Config/Weapons/`.
- Modify `src/Server/.../Run/EnemyService.luau`, `WeaponService.luau`, `PartyService.luau`.
- Modify `src/Client/.../Controllers/Run/WeaponFxController.luau` (6 `DRAW` entries) and the controller that connects `PartyService.Hurt` (a `Guarded` handler).
- Tests: create `tests/Slow.spec.luau`, `tests/Defense.spec.luau`; modify `tests/Loadout.spec.luau`.
- Docs: `docs/WEAPON_CODE.md`, `docs/DEV_TOOLS.md`, `GAME_DESIGN.md`, `scripts/ASSETS.md`, `spreadsheets/GameData.xlsx` (via `scripts/make_game_sheets.py`).

---

### Task 0: Branch

- [ ] **Step 1:** Ask the owner to stop `rojo serve`, then `git checkout -b feature/mage-weapons-items develop`. Ask them to start `rojo serve` and reconnect Studio afterwards.
- [ ] **Step 2:** The design doc already carries the three amendments this plan makes (3 owls at the top level, the Frost Amulet roll in `WeaponService._after`, Phoenix `Hp + PerLevel * (level - 1)`). Meteor Staff reuses Blast Tag's `_tags` list and Void Orb reuses `_zones`; if the builder finds a reason to differ, update the doc.

### Task 1: EnemySim rules (slow, pull, farthest, densest)

**Files:** Modify `src/ReplicatedStorage/Shared/EnemySim.luau`; Create `tests/Slow.spec.luau`.

**Interfaces:**
- Produces, all in `EnemySim`:
  - `sim.slow: {number}` (strength 0..1) and `sim.slows: {number}` (seconds left), set to 0 in `spawn`, swapped in `remove`.
  - `EnemySim.slow(sim, i: number, strength: number, seconds: number)`: if one is running, keep the larger strength and the longer time; else set both.
  - `EnemySim.slowAll(sim, idx: {number}, n: number, strength: number, seconds: number, immune: {[number]: boolean})`.
  - `EnemySim.farthest(sim, x, z, range, k, out): number`: same contract as `nearest`, farthest first.
  - `EnemySim.knockToward(sim, idx, n, x, z, distance, seconds, immune)`: like `knockAway` toward (x, z), travel `min(distance, dist)`, none for an enemy on the point.
  - `EnemySim.densest(sim, x, z, range, radius, samples: number, randomInt): (number?, number?)`: picks up to `samples` random enemies within `range` of (x, z), returns the position of the one with most enemies within `radius`; nil, nil when none is in range.
- `EnemySim.step` multiplies walking speed by `1 - slow[i]` while `slows[i] > 0` and ages `slows[i]` by dt for every enemy (also a pushed or holding one).

- [ ] **Step 1: Write `tests/Slow.spec.luau`** (model it on `tests/Knockback.spec.luau`: a `field` helper and a `run` helper stepping with `speeds = {4, 4}`). Assertions:
  - slowed 0.5 for 1 s walks half as far as an unslowed one over the same time; after 1 s it walks at full speed again.
  - `slowAll` with `immune = {[2] = true}` leaves a kind-2 enemy untouched (`sim.slows[i] == 0`) and slows kind 1.
  - a second `slow(0.3, 5)` on one slowed `(0.5, 2)` leaves `(0.5, 5)`; a third `slow(0.8, 0.5)` leaves `(0.8, 5)`.
  - `remove` keeps the swapped enemy's slow: remove index 1 of 2, the moved enemy keeps its own `slow` and `slows`.
  - `farthest(k = 2)` over enemies at distance 5, 10, 20, 50 with range 30 returns the 20 then 10 ones; with `k` above the count returns only those in range.
  - `knockToward` with `distance = 6` on an enemy 4 studs from the point leaves it at the point after the slide (never past); an enemy on the point does not move; an immune kind does not move.
  - `densest` with enemies: three clustered at (30, 0), one alone at (-30, 0), `samples = 8`, `radius = 5`, returns a cluster member's position; with no enemy in range returns nil, nil. Use `randomInt = function(a, b) return a end`.
- [ ] **Step 2:** `lune run tests/Slow.spec` fails (functions missing).
- [ ] **Step 3: Implement** the Interfaces above in `EnemySim.luau`. `slow`/`slows` are parallel arrays like `kvx`; update the `Sim` type, `new`, `spawn`, `remove`. Add the slow ageing at the top of the per-enemy loop of `step`, before the push `continue`.
- [ ] **Step 4:** `lune run tests/Slow.spec` and `lune run tests/Knockback.spec` and `lune run tests/EnemySim.spec` all pass.

### Task 2: Defense rules, new stats, `Config.Defense`

**Files:** Create `src/ReplicatedStorage/Shared/Defense.luau`, `tests/Defense.spec.luau`; Modify `Shared/Loadout.luau`, `Shared/Config/init.luau`, `tests/Loadout.spec.luau`.

**Interfaces:**
- `Config.Defense = { Ward = { Recharge = 25, PerLevel = 4, Window = 1.5 }, Dodge = { PerLevel = 0.06, Max = 0.3, Window = 0.5 }, Revive = { Hp = 0.4, PerLevel = 0.1, Grace = 3, Push = 10 }, Leech = { PerLevel = 0.002, MaxPerSecond = 0.03 } }`.
- `Defense.new(): State` with `{ wardReadyAt = 0, dodgeAt = 0, revived = false, leechFrom = 0, leechSum = 0 }`.
- `Defense.ward(s, now, level, cfg): boolean`: true only when `level > 0` and `now >= s.wardReadyAt`; then sets `wardReadyAt = now + cfg.Recharge - cfg.PerLevel * level`.
- `Defense.dodge(s, now, level, roll, cfg): boolean`: false while `now < s.dodgeAt` or `level == 0`; otherwise sets `dodgeAt = now + cfg.Window` and returns `roll < min(cfg.Max, cfg.PerLevel * level)`.
- `Defense.revive(s, level, cfg): number?`: nil when `level == 0` or already used; else marks used and returns `cfg.Hp + cfg.PerLevel * (level - 1)`.
- `Defense.leech(s, now, level, kills, maxHp, cfg): number`: HP to heal, `kills * maxHp * cfg.PerLevel * level`, never more than `cfg.MaxPerSecond * maxHp` summed over any one-second window starting at `leechFrom`.
- `Loadout.neutral()` gains `ward = 0, chill = 0, revive = 0, duration = 1, leech = 0, dodge = 0`; `ITEM_STATS` in `Config/init.luau` gains the same six keys.
- `Loadout.weaponStats` returns the new fields `Slow`, `SlowSeconds`, `Owls`, and `Duration` multiplied by `mods.duration`; `SlowSeconds` also multiplied by `mods.duration`. Input `def` and `PerLevel` types gain `Slow`, `SlowSeconds`, `Owls`.

- [ ] **Step 1: Write `tests/Defense.spec.luau`** with a literal `cfg` copy of `Config.Defense` (Config needs Roblox). Assertions:
  - ward at level 1: first call at t = 0 returns true; calls at t = 1 and t = 20.9 return false; at t = 21 returns true (recharge 25 - 4 * 1); level 0 never.
  - dodge: with `roll = 0`, level 5 true at t = 0; at t = 0.3 (inside the window) false even with roll 0; at t = 0.6 true; `roll = 0.31` at level 5 is false (cap 0.3); level 1 `roll = 0.07` false, `0.05` true.
  - revive: level 1 returns 0.4, then nil; a new state at level 3 returns 0.6.
  - leech: level 5, maxHp 100, 1 kill returns 1.0; 100 kills at the same `now` returns at most 3; a second call in the same second returns 0 once the cap is spent; a call at `now + 1.1` heals again.
- [ ] **Step 2:** `lune run tests/Defense.spec` fails (module missing).
- [ ] **Step 3: Implement** `Defense.luau` (`--!strict`, pure, no Roblox) and add `Config.Defense` to `Config/init.luau` next to `Config.Crit`.
- [ ] **Step 4:** Extend `tests/Loadout.spec.luau`: `Loadout.neutral()` has the six keys at their start values; an item with `Stat = "duration"`, `PerLevel = 0.15` at level 2 gives `mods.duration == 1.3`; `weaponStats` of a def with `Duration = 2` and `mods.duration = 1.3` returns `2.6`; a def with `SlowSeconds = 2`, `PerLevel.SlowSeconds = 0.3` at level 3 and `mods.duration = 1` returns `2.6`; `Owls = 1`, `PerLevel.Owls = 0.5` at level 5 returns `3`. Implement in `Loadout.luau` and `ITEM_STATS`.
- [ ] **Step 5:** `lune run tests/Defense.spec`, `tests/Loadout.spec`, `tests/RealConfig.spec` pass.

### Task 3: EnemyService wrappers and `WeaponService._after`

**Files:** Modify `Services/Run/EnemyService.luau`, `Services/Run/WeaponService.luau`.

**Interfaces:**
- `EnemyService:HitNearest(..., random: boolean?, farthest: boolean?)`: a tenth parameter; when true use `EnemySim.farthest` instead of `nearest` in both paths.
- `EnemyService:HitChill(x, z, radius, damage, strength, seconds, struck, deadXZ): (number, number)`: `addInCircle`, `EnemySim.slowAll(..., Config.Enemy.Heavy)`, then `_strike` (slow before `_strike`, which removes the dead by swap).
- `EnemyService:HitPull(x, z, radius, damage, pull, struck, deadXZ): (number, number)`: `addInCircle`, `EnemySim.knockToward(..., pull, Config.Knockback.Seconds, Config.Enemy.Heavy)`, then `_strike`.
- `EnemyService:DensestSpot(x, z, range, radius, samples): (number?, number?)`: wraps `EnemySim.densest` with the file's `randomInt`.
- `EnemyService:SlowStruck(struck, hits, chance, strength, seconds)`: marks the ids in `struck[1 + 4k]` in a set in one pass over `sim.ids`, then for each live, non-grave, non-Heavy enemy in it rolls `RANDOM:NextNumber() < chance` and calls `EnemySim.slow`.
- `WeaponService:_after(userId: number, hits: number, kills: number)`: drops gems for `kills` from `self._deadXZ` (what each site does now), and nothing else yet.

- [ ] **Step 1:** Add the four EnemyService methods and the `farthest` parameter. Existing callers stay as they are (the new parameter is optional).
- [ ] **Step 2:** In `WeaponService`, add `_after` and replace every `for k = 1, kills do self.GemService:Drop(...)` loop with `self:_after(userId, hits, kills)`: in `_report`, `_stepTags`, `_kunai`, `_again`, `_blast`, `_burst` and the end of `_fire` (the `userId` is in scope at each; `_report` and `_stepTags` pass `hits` too). This is a no-behaviour-change refactor.
- [ ] **Step 3:** `selene src` and `stylua src` clean. With the owner's OK, playtest a run with existing weapons (`/give Katana`, `/give Blue`) and check gems still drop and the console is clean.

### Task 4: Arcane Missiles

**Files:** Create `Config/Weapons/ArcaneMissiles.luau`; Modify `Config/init.luau`, `WeaponService.luau`, `WeaponFxController.luau`.

**Interfaces:** `Config.Weapons.ArcaneMissiles` (`Name = "ArcaneMissiles"`, `Title = "Arcane Missiles"`, `Icon = ""`, `Damage = 10`, `Cooldown = 1.2`, `Range = 40`, `Targets = 3`, `PerLevel = { Damage = 4, Cooldown = -0.05, Targets = 0.5 }`, `Fx = { Color = Color3.fromRGB(190, 120, 255), Speed = 70 }`, a `Description`).

- [ ] **Step 1:** Add the file, register it in `Config.Weapons` and `Config.Unlocked.Weapons`. No `WeaponService` change: it takes the final `HitNearest` branch with `Targets` and no `Random`.
- [ ] **Step 2:** In the `else` branch of `_fire`, count targets as `stats.Owls or stats.Targets` (Task 11 needs it) and pass `def.Random, def.Farthest` to `HitNearest`.
- [ ] **Step 3:** `DRAW.ArcaneMissiles` calls a new `WeaponFxController:_missiles(folder, flat, targets)`: for each of the first `targets` entries in `flat` (the id, x, z, damage groups after the three header numbers) fly one violet orb from the player along a curved path to the target in `Fx.Speed`, using the pooled neon parts the Pistol uses. A look only.
- [ ] **Step 4:** `lune run tests/RealConfig.spec` passes; `selene src`, `stylua src`. With the owner's OK: `/give ArcaneMissiles`, check 3 orbs fly to 3 different enemies and nothing fires with no enemy in 40 studs.

### Task 5: Frost Nova

**Files:** Create `Config/Weapons/FrostNova.luau`; Modify `Config/init.luau`, `WeaponService.luau`, `WeaponFxController.luau`.

**Interfaces:** `Config.Weapons.FrostNova` (`Damage = 8`, `Cooldown = 4`, `Range = 0`, `Radius = 14`, `Slow = 0.5`, `SlowSeconds = 2`, `PerLevel = { Damage = 4, Cooldown = -0.2, Radius = 1.5, SlowSeconds = 0.3 }`, `Fx = { Color = Color3.fromRGB(140, 210, 255) }`).

- [ ] **Step 1:** Add the file, register it, add to `Config.Unlocked.Weapons`.
- [ ] **Step 2:** In the `stats.Radius` branch of `_fire`, when `def.Slow` is set call `EnemyService:HitChill(px, pz, stats.Radius, stats.Damage, def.Slow, stats.SlowSeconds, struck, deadXZ)` instead of `HitCircle`. It then fires and starts its cooldown only when something was hit, through the existing end of `_fire`.
- [ ] **Step 3:** `DRAW.FrostNova` reuses `_wave(folder, x, z, radius, Fx.Color)` for an ice ring growing from the player plus a few white sparks.
- [ ] **Step 4:** With the owner's OK: `/give FrostNova`, check enemies in the circle walk at half speed for 2 s and a boss does not slow.

### Task 6: Void Orb

**Files:** Create `Config/Weapons/VoidOrb.luau`; Modify `Config/init.luau`, `WeaponService.luau`, `WeaponFxController.luau`.

**Interfaces:** `Config.Weapons.VoidOrb` (`Damage = 6` per tick, `Cooldown = 7`, `Range = 35`, `Radius = 10`, `Duration = 2`, `Tick = 0.5`, `Pull = 3`, `BlastMult = 3`, `PerLevel = { Damage = 3, Cooldown = -0.3, Radius = 1, Duration = 0.2 }`, `Fx = { Color = Color3.fromRGB(110, 40, 200) }`).

- [ ] **Step 1:** Add the file, register it, add to `Config.Unlocked.Weapons`.
- [ ] **Step 2:** In `_fire` add `elseif def.Pull then` before the `Zone` branch: put the orb where `NearestSpot(px, pz, stats.Range)` says (nothing there: no orb, no cooldown), insert into `self._zones` a zone with `pull = def.Pull` and `blast = stats.Damage * def.BlastMult`, send `Fired({userId, x, z}, { stats.Duration }, id, stats.Radius)`, set the cooldown.
- [ ] **Step 3:** In `_stepZones`, a zone with `pull` ticks with `EnemyService:HitPull(zone.x, zone.z, zone.stats.Radius, zone.stats.Damage, zone.pull, ...)` instead of `HitSpots`; when it ends (not when its player is lost) a zone with `blast` hits `HitCircle(zone.x, zone.z, zone.stats.Radius, zone.blast, 0, ...)` and sends `Fired` with no swing so clients draw the blast.
- [ ] **Step 4:** `DRAW.VoidOrb`: with a swing, a dark violet sphere with swirling particles at the spot for `swing[1]` seconds (like `_seal`); without a swing, `_wave`. Judge on the Mage map's floor (MISTAKE_INDEX 22, 28).
- [ ] **Step 5:** With the owner's OK: `/give VoidOrb`, check enemies slide to the orb and are hurt each half second, the blast comes at the end, and nothing slides past the middle.

### Task 7: Ward Charm and Phoenix Feather

**Files:** Modify `Config/Items.luau`, `Config/init.luau` (`Unlocked.Items`), `Services/Run/PartyService.luau`, the controller that connects `PartyService.Hurt` (find it with `grep -rn "Hurt:Connect" src/Client`).

**Interfaces:**
- Items: `WardCharm` (`Title = "Ward Charm"`, `Stat = "ward"`, `PerLevel = 1`, `PerLevelText = "Pops on the first hit, then recharges 4 s faster per level"`, `Icon = ""`), `PhoenixFeather` (`Title = "Phoenix Feather"`, `Stat = "revive"`, `PerLevel = 1`, `MaxLevel = 3`, `PerLevelText = "Stand up once after dying: +10% HP per level"`). `Info` and `Description` as for the others.
- `PartyService.Client.Guarded = Owl.CreateSignal()` fires `(userId: number, kind: string)` with `"ward"`, `"dodge"` or `"phoenix"`.
- `PartyService._defense: {[Player]: Defense.State}`, created lazily, cleared in `OwlOnPlayerRemoving`.

- [ ] **Step 1:** Add the two Items rows and the ids to `Config.Unlocked.Items`.
- [ ] **Step 2:** In `PartyService:_tick`, before `if now < (self._shield[plr] or 0)` and only when damage is coming (`dps > 0 or hits > 0`) and the player is not already shielded: `if Defense.ward(d, now, mods.ward, Config.Defense.Ward)` then `self._shield[plr] = now + Config.Defense.Ward.Window` and fire `Guarded(userId, "ward")`. The existing shield check then zeroes this tick's damage.
- [ ] **Step 3:** Where `hp` is computed and before it is stored, if `hp <= 0` and `Defense.revive(d, mods.revive, Config.Defense.Revive)` returns a fraction: set `hp = self._max[plr] * fraction`, `self._shield[plr] = now + Config.Defense.Revive.Grace`, `self.EnemyService:PushAway(pos.X, pos.Z, Config.Defense.Revive.Push, Config.Defense.Revive.Push)` and fire `Guarded(userId, "phoenix")`. The player never reaches `_kill`.
- [ ] **Step 4:** Client: next to the `Hurt` handler add `Guarded`: a ring flash on that player's character, cyan for `ward`, orange for `phoenix`, white for `dodge`, a look only.
- [ ] **Step 5:** `lune run tests/RealConfig.spec`; `selene src`, `stylua src`. With the owner's OK and 3 test players: `/give WardCharm`, stand in a horde: damage stops for 1.5 s once, then resumes until the recharge; `/give PhoenixFeather`, die once: back at 40% HP with enemies pushed out, die again: a grave appears. Check a respawn (Reset Character) does not give the feather back.

### Task 8: Frost Amulet

**Files:** Modify `Config/Items.luau`, `Config/init.luau`, `WeaponService.luau`, `Config/init.luau` (`Config.Chill = { Slow = 0.3, Seconds = 2 }`).

**Interfaces:** Item `FrostAmulet` (`Title = "Frost Amulet"`, `Stat = "chill"`, `PerLevel = 0.1`, `Info = "chance a hit slows"`, `Icon = ""`).

- [ ] **Step 1:** Add the row, `Config.Chill`, and the id to `Config.Unlocked.Items`.
- [ ] **Step 2:** In `WeaponService:_after`, when the player's `mods.chill > 0` and `hits > 0`, call `EnemyService:SlowStruck(self._struck, hits, mods.chill, Config.Chill.Slow, Config.Chill.Seconds * mods.duration)`. `_after` needs the player: `Players:GetPlayerByUserId(userId)` and `self.LoadoutService:Mods(plr)`.
- [ ] **Step 3:** With the owner's OK: `/give FrostAmulet` 5 times to level 5 (50%): about half of hit enemies walk at 70% speed for 2 s; a boss does not.

### Task 9: Batch 1 Studio checkpoint

- [ ] **Step 1:** Ask the owner for permission to Play with `StudioMode = Run`. Give all six batch 1 ids with `/give`, run to 100 enemies, read the console (`get_console_output`) for errors and read the frame rate; report the numbers.
- [ ] **Step 2:** Confirm every new id appears in a level-up offer for a fresh player (the pool comes from `Config.Unlocked` through `PlayerDataService:UnlockedWeapons` and `UnlockedItems`; read both if an id is missing).
- [ ] **Step 3:** Stop. The owner judges batch 1 before batch 2 starts.

### Task 10: Meteor Staff

**Files:** Create `Config/Weapons/MeteorStaff.luau`; Modify `Config/init.luau`, `WeaponService.luau`, `WeaponFxController.luau`.

**Interfaces:** `Config.Weapons.MeteorStaff` (`Damage = 45`, `Cooldown = 6`, `Range = 45`, `Radius = 12`, `Tag = true`, `Delay = 1`, `Dense = 8`, `PerLevel = { Damage = 15, Cooldown = -0.3, Radius = 1 }`, `Fx = { Color = Color3.fromRGB(255, 90, 60) }`).

- [ ] **Step 1:** Add the file, register, unlock.
- [ ] **Step 2:** In the `def.Tag` branch of `_fire`, pick the spot with `if def.Dense then self.EnemyService:DensestSpot(px, pz, stats.Range, stats.Radius, def.Dense) else NearestSpot(px, pz, stats.Range)`. The rest (the `_tags` entry, `_stepTags`, the cooldown) is the Blast Tag's.
- [ ] **Step 3:** `DRAW.MeteorStaff` like `DRAW.BlastTag` with a red ring that closes (`_tag`) and a falling rock then `_wave` on the blast.
- [ ] **Step 4:** With the owner's OK: `/give MeteorStaff`, check it lands on the thickest group and not on a lone enemy when a group exists.

### Task 11: Spirit Owl

**Files:** Create `Config/Weapons/SpiritOwl.luau`; Modify `Config/init.luau`, `WeaponService.luau` (the `Farthest` flag, set up in Task 4), `WeaponFxController.luau`.

**Interfaces:** `Config.Weapons.SpiritOwl` (`Damage = 7`, `Cooldown = 0.8`, `Range = 45`, `Owls = 1`, `Splash = 2`, `Farthest = true`, `PerLevel = { Damage = 3, Cooldown = -0.03, Owls = 0.5 }`). The `Fired` swing carries `{ targets, owls }`.

- [ ] **Step 1:** Add the file, register, unlock. In the `else` branch of `_fire` send `swing = { targets, stats.Owls }` for it (Missiles keeps `{ targets }`).
- [ ] **Step 2:** `DRAW.SpiritOwl`: keep `swing[2]` hovering owls (neon blocks with two wings) above the player, posed each frame like `_poseGun`, and on each `Fired` send the nearest free owl diving to its target and back. Owls are removed when their player leaves.
- [ ] **Step 3:** With the owner's OK: `/give SpiritOwl` next to a shooter enemy: it is hit first because it is farthest. Judge whether it feels like Arcane Missiles; the owner may cut it.

### Task 12: Prism Beam

**Files:** Create `Config/Weapons/PrismBeam.luau`; Modify `Config/init.luau`, `WeaponService.luau`, `WeaponFxController.luau`.

**Interfaces:** `Config.Weapons.PrismBeam` (`Damage = 6` per tick, `Cooldown = 8`, `Range = 25`, `Width = 3`, `Duration = 4`, `Tick = 0.1`, `Spin = 2.5`, `Beam = true`, `PerLevel = { Damage = 2, Cooldown = -0.4, Range = 2, Duration = 0.3 }`, `Fx = { Color = Color3.fromRGB(255, 220, 255) }`). `WeaponService._beams` list of `{ userId, id, stats, angle, left, wait, tick, spin }`.

- [ ] **Step 1:** Add the file, register, unlock.
- [ ] **Step 2:** In `_fire` add `elseif def.Beam then` before the `Width` branch: start only when `NearestSpot(px, pz, stats.Range)` finds an enemy; insert a beam at a start angle taken from the player's facing and send `Fired({userId, px, pz}, { stats.Duration, def.Spin, angle }, id, stats.Range)`; set the cooldown.
- [ ] **Step 3:** `_stepBeams(dt)` (called from `_tick` after `_stepTags`): while the player's root exists (`_rootOf`) advance `angle += def.Spin * dt`, and every `Tick` call `EnemyService:HitLane(root.X, root.Z, cos(angle), sin(angle), stats.Range, stats.Width / 2, stats.Damage, 0, ...)`, then `_after`, and send `Fired` with no swing when something was hit. Drop the beam when `left <= 0` or the player is gone or down.
- [ ] **Step 4:** `DRAW.PrismBeam`: a neon bar `Range` long and `Width` wide turning round the player at `Spin` on `self._time` for `swing[1]` seconds from `swing[3]`, following the player's position.
- [ ] **Step 5:** With the owner's OK: `/give PrismBeam`, check the visible bar lines up with what is hit (measure with a still enemy at 20 studs) and a pause (level-up with one player) holds the beam.

### Task 13: Arcane Focus

**Files:** Modify `Config/Items.luau`, `Config/init.luau`.

**Interfaces:** Item `ArcaneFocus` (`Title = "Arcane Focus"`, `Stat = "duration"`, `PerLevel = 0.15`, `Info = "effect duration"`, `Icon = ""`).

- [ ] **Step 1:** Add the row and the unlock. `Loadout.weaponStats` already scales `Duration` and `SlowSeconds` (Task 2), and Frost Amulet scales its slow in Task 8.
- [ ] **Step 2:** With the owner's OK: `/give Seal` and `/give ArcaneFocus`: the Seal lasts longer (compare with `stats.Duration * 1.15` in the log).

### Task 14: Soul Vial

**Files:** Modify `Config/Items.luau`, `Config/init.luau`, `PartyService.luau`, `WeaponService.luau`.

**Interfaces:** Item `SoulVial` (`Title = "Soul Vial"`, `Stat = "leech"`, `PerLevel = 1`, `PerLevelText = "+0.2% max HP healed per kill per level"`). `PartyService:Leech(plr: Player, kills: number)`: `Defense.leech(...)` with `LoadoutService:MaxHp(plr)` and `mods.leech`, then `self:Heal(plr, amount)` when above 0.

- [ ] **Step 1:** Add the row and unlock; add `PartyService:Leech`.
- [ ] **Step 2:** In `WeaponService:_after`, when `kills > 0` and `mods.leech > 0` call `self.PartyService:Leech(plr, kills)`. Kills are credited to the player whose weapon made the hit; the pickup Flame does not heal. If a kill turns out not to be attributable at a site, use the party's kills there and say so in the design doc.
- [ ] **Step 3:** With the owner's OK: `/give SoulVial` at level 5, kill a pile with Blue: the heal numbers show a few HP, never more than 3% max HP in a second.

### Task 15: Blink Cloak

**Files:** Modify `Config/Items.luau`, `Config/init.luau`, `PartyService.luau`.

**Interfaces:** Item `BlinkCloak` (`Title = "Blink Cloak"`, `Stat = "dodge"`, `PerLevel = 1`, `PerLevelText = "+6% chance to dodge a hit per level"`).

- [ ] **Step 1:** Add the row and unlock.
- [ ] **Step 2:** In `PartyService:_tick`, in the same block as the ward and only if the ward did not pop: `elseif Defense.dodge(d, now, mods.dodge, math.random(), Config.Defense.Dodge)` then `self._shield[plr] = now + Config.Defense.Dodge.Window` and fire `Guarded(userId, "dodge")`.
- [ ] **Step 3:** With the owner's OK: `/give BlinkCloak` at level 5, stand in a horde: damage drops by about 30% over time and arrows sometimes vanish.

### Task 16: Docs and sheets

- [ ] **Step 1:** `docs/WEAPON_CODE.md`: one paragraph for each new weapon (rules, the `Fired` swing it sends, the `DRAW` entry). `docs/DEV_TOOLS.md`: the new ids work with `/give`. `GAME_DESIGN.md`: the weapons and items sections (all open to every player for now, owner 2026-12-20). `scripts/ASSETS.md`: a line listing the 12 missing icons as owed by the owner.
- [ ] **Step 2:** `python scripts/make_game_sheets.py` and check `GameData.xlsx` has the new rows.
- [ ] **Step 3:** If a mistake was made and fixed while building, add it to `docs/mistakes/` and `MISTAKE_INDEX.md` (next number 34).

### Task 17: Batch 2 and final checkpoint

- [ ] **Step 1:** `lune run` every spec in `tests/` that was touched plus `RealConfig.spec`; `selene src`; `stylua src`.
- [ ] **Step 2:** With the owner's OK, Play with all 12 given at 100 enemies: console clean, frame rate reported, each weapon fires only with something in reach, a level-up offers new ids.
- [ ] **Step 3:** Report to the owner what was and was not tested, then ask whether to commit.

## Self-review notes

- Spec coverage: every weapon and item in the design has a task (Tasks 4 to 6, 10 to 12 for weapons; 7, 8, 13 to 15 for items); the slow status is Task 1 and 3; unlock stopgap is in each task; docs in Task 16. Evolutions are a non-goal.
- Type names used across tasks match: `EnemySim.slow/slowAll/farthest/knockToward/densest`, `EnemyService:HitChill/HitPull/DensestSpot/SlowStruck`, `Defense.ward/dodge/revive/leech`, `Config.Defense`, `Config.Chill`, `WeaponService:_after`, `PartyService:Leech`, signal `Guarded`.
- What cannot be tested in Lune (`WeaponService`, `PartyService`, `WeaponFxController`) is checked in Studio steps that need the owner's OK.
