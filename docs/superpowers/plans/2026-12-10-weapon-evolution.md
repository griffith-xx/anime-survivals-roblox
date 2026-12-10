# Weapon Evolution Implementation Plan

> **Built 2026-12-10; this plan is the picture at the start of the work.** What differs in the code now:
> - `Config` is a folder: Purple's numbers are `Config/Weapons/Purple.luau`, its look `Config.Weapons.Purple.Fx` (was `Config.PurpleFx`), its sound `Config.Weapons.Purple.Sound` (was `Config.Sound.PurpleBoom`; the owner gave the sound).
> - Purple's `Radius` is 120 (the whole camera view), not 30, and the screen flashes purple at the blast (`Fx.FlashColor`, `FlashTransparency`, `FlashSeconds`). The wind-up orbs hang 8 studs up (`Fx.Height`) and Red is drawn at Blue's size there.
> - There is no `Evolved` flag: an evolved weapon is simply one that is not in `Config.Unlocked.Weapons`. Weapons used up by an evolution are found with `Evolution.usedUp` (a recipe whose `To` is held), and `LevelUpService` leaves them out of the offers, so they also do not come back when the player started with the evolved weapon.
> - `Fired` for Purple is drawn through the `DRAW` table of `WeaponFxController`.
> Current state: [DEVELOPMENT.md](../../../DEVELOPMENT.md) and the code.

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A boss chest turns a ready recipe into an evolved weapon, and the first recipe, Blue + Red, gives Purple: a wide purple blast around the player after a wind-up where the Blue and Red effects meet above the head.

**Architecture:** A recipe table in `Config.Evolutions` and a pure module `Shared/Evolution.luau` (specced with Lune). `ChestService` locks one rolled result to the evolution. Purple is a normal entry in `Config.Weapons` with a `Charge`: the server tells clients to draw the wind-up, waits, then hits a circle with the existing `EnemyService:HitCircle`. The client reuses `newOrb` and the `BlueVFX`, `RedVFX` and `PurpleVFX` parts.

**Tech Stack:** Luau, OwlKnit 1.1.2 (Services and Controllers), Rojo, Lune for specs, selene, StyLua, Roblox Studio MCP for the playtest.

**Spec:** [docs/superpowers/specs/2026-12-10-weapon-evolution-design.md](../specs/2026-12-10-weapon-evolution-design.md). Read it with this plan: it holds the rules, the numbers and the owner's decisions.

## Global Constraints

- Reply to the owner in Thai; code, commands, paths and errors stay as they are (CLAUDE.md).
- The server is authoritative: no client-callable method is added; the client only draws (DEVELOPMENT.md, Security).
- `--!strict` only in pure files with no OwlKnit (`Evolution.luau` is one; the services and controllers are not).
- `Shared` modules do not require one another; `Evolution.luau` must not require `Loadout.luau`.
- New spec asserts carry a message: `assert(cond, "message")`. Old asserts are left alone.
- Run `selene src` and `stylua src` before every commit. Commit and push only when the owner asks. Claude never starts `rojo serve`.
- Test with 200 enemies at most (`Config.Timeline.PeakCount`).
- A playtest, and any change made in Studio through MCP, needs the owner's yes first. A playtest reads and writes the owner's real save data.
- Test values put into `Config` for a playtest are never committed: restore with `git checkout -- <file>` (MISTAKE.md 5).
- The 30:00 boss is not touched.
- Weapon ids and numbers (proposals from the spec): `Purple`, `MaxLevel = 1`, `Damage = 250`, `Cooldown = 12`, `Radius = 30`, `Charge = 1.5`.

## Review Focus

1. A chest rolls 1 result while a recipe is ready: the evolution only, no upgrade (Task 1 test: `Loadout.chestRoll` with a count of 0 gives nothing).
2. A player who evolved rebuilds Blue and Red to their maximum: no second Purple (Task 1 test: `ready` is nil when `To` is held).
3. The player is down, has left, or the run has ended when the wind-up finishes: the blast is dropped with no error (Task 8 playtest).
4. The run is paused (level-up, chest) during the wind-up: the blast waits and is not lost (Task 8 playtest).
5. A blast that hits 200 enemies at once: the frame rate, the server tick and the damage-number ring hold (Task 8 playtest).

---

### Task 0: Branch

- [ ] **Step 1:** Ask the owner to stop `rojo serve`. Then `git checkout -b feature/weapon-evolution develop` (the untracked spec, plan, `Purple.rbxm` and icon come along). Ask the owner to start `rojo serve` again and reconnect Studio.

### Task 1: Evolution rules (pure)

**Files:**
- Create: `src/ReplicatedStorage/Shared/Evolution.luau`
- Create: `tests/Evolution.spec.luau`

**Interfaces:**
- Produces:
  - `export type Recipe = { To: string, Weapons: { string }?, Weapon: string?, Item: string? }`: A has `Weapons` (two ids), B has `Weapon` and `Item`.
  - `Evolution.ready(l: Loadout, recipes: { Recipe }, maxLevel: MaxLevel): Recipe?` where `Loadout = { weapons: { Entry }, items: { Entry } }`, `Entry = { id: string, level: number }`, `MaxLevel = number | (id: string) -> number` (declare these types locally, as `OfferRoll.luau` does).
  - `Evolution.apply(l: Loadout, recipe: Recipe): boolean`

- [ ] **Step 1: Write the failing spec** `tests/Evolution.spec.luau`, requiring `../src/ReplicatedStorage/Shared/Evolution` and `.../Loadout` (and `.../OfferRoll`). Use `local cap = function(id) return if id == "Purple" then 1 else 5 end` as `maxLevel` and `local recipeA = { To = "Purple", Weapons = { "Blue", "Red" } }`, `local recipeB = { To = "Storm", Weapon = "Pistol", Item = "Haste" }`. Assertions:
  - `ready` A: Blue 5 and Red 5 gives `recipeA`; the same with Red held first gives it; Blue 4 gives nil; Red missing gives nil; Purple already held (`{ id = "Purple", level = 1 }` plus Blue 5 and Red 5) gives nil.
  - `ready` B: Pistol 5 with Haste 1 gives `recipeB`; Haste missing gives nil; Pistol 4 gives nil; with both recipes ready, the first in the list is returned.
  - `apply` A on `{ Katana 2, Blue 5, Pistol 1, Red 5 }`: returns true; weapons are `Katana, Purple, Pistol` in that order, Purple at level 1; items unchanged.
  - `apply` B on `{ Pistol 5 }` with `{ Haste 3 }`: the weapon is `Storm` at level 1, the item `Haste` still 3.
  - `apply` A with Red missing returns false and the loadout is unchanged.
  - `Loadout.chestRoll(l, cap, 0, pick)` returns `{}`; `Loadout.upgradable({ weapons = { { id = "Purple", level = 1 } }, items = {} }, cap)` returns `{}`; `OfferRoll.candidates("weapon", { { id = "Purple", level = 1 } }, { "Blue" }, 6, cap)` contains no `Purple`.
- [ ] **Step 2:** Run `lune run tests/Evolution.spec`. Expected: FAIL (module not found).
- [ ] **Step 3:** Implement `Evolution.luau` (`--!strict`, pure). `ready` skips a recipe whose `To` is held as a weapon; checks A (every id in `Weapons` held with `level >= cap(id)`) or B (`Weapon` held at its cap, `Item` held at level 1 or more). `apply` checks first, then mutates: A removes the two entries and inserts `{ id = To, level = 1 }` at the index of the first removed one; B sets the weapon entry's `id = To, level = 1`.
- [ ] **Step 4:** Run `lune run tests/Evolution.spec` and `lune run tests/Loadout.spec`. Expected: both print their `ok` line.
- [ ] **Step 5:** `selene src`, `stylua src`. Commit when the owner asks: `feat: pure rules for weapon evolution`.

### Task 2: Config for Purple and the recipe

**Files:**
- Modify: `src/ReplicatedStorage/Shared/Config.luau` (after `Config.Weapons`, and next to `Config.BoltFx`)

**Interfaces:**
- Produces:
  - `Config.Evolutions: { { To: string, Weapons: { string } } }` = `{ { To = "Purple", Weapons = { "Blue", "Red" } } }`
  - `Config.Weapons.Purple` with `Name = "Purple"`, `MaxLevel = 1`, `Damage = 250`, `Cooldown = 12`, `Range = 0`, `Radius = 30`, `Charge = 1.5`, `PerLevel = { Damage = 0, Cooldown = 0, Radius = 0 }`, and a comment that it is evolved only: not in `Config.Unlocked.Weapons`. No `Icon` yet (Task 7).
  - `Config.PurpleFx = { Scale = 1, Height = 4, Apart = 4, MeetShare = 0.6, GrowFrom = 0.6, OrbReach = 4, BlastSeconds = 0.3, FadeSeconds = 0.4 }`, each with a one-line comment (studs above the root, studs each effect starts from the middle, share of the wind-up spent moving together, Purple's start scale, studs the unscaled effect reaches (measured in Task 8), seconds the blast takes to grow, seconds it fades). No `Trail`.

- [ ] **Step 1:** Add the three tables as above. `Purple` must not appear in `Config.Unlocked.Weapons`.
- [ ] **Step 2:** Run all specs: `for t in tests/*.spec.luau; do lune run tests/$(basename $t .luau); done`. Expected: every line ends with `ok`.
- [ ] **Step 3:** `selene src`, `stylua src`. Commit when the owner asks: `feat: add the Purple weapon and the Blue + Red recipe to Config`.

### Task 3: Evolve at the chest (server)

**Files:**
- Modify: `src/Server/ServerScriptService/Services/Run/LoadoutService.luau`
- Modify: `src/Server/ServerScriptService/Services/Run/ChestService.luau` (`_openChest`, the `Opened` comment)

**Interfaces:**
- Consumes: `Evolution.ready`, `Evolution.apply` (Task 1), `Config.Evolutions`, `Config.maxLevel` (Task 2).
- Produces:
  - `LoadoutService:Evolve(plr: Player, recipe: Evolution.Recipe): boolean`: applies the recipe to the player's loadout and sends it (`_send`); false when the player has no loadout or `Evolution.apply` fails.
  - `ChestService.Client.Opened` fires `(userId, chestId, upgrades, seconds, evolved: string?)`, `evolved` being the recipe's `To`.

- [ ] **Step 1:** Implement `LoadoutService:Evolve`.
- [ ] **Step 2:** In `ChestService:_openChest`: after `count` is drawn, `local recipe = Evolution.ready(loadout, Config.Evolutions, Config.maxLevel)`; if there is one and `LoadoutService:Evolve` succeeds, set `evolved = recipe.To` and roll `count - 1` upgrades, else `count`. Grant the upgrades as now. Fire `Opened` with `evolved` as the fifth argument. Update the signal's comment.
- [ ] **Step 3:** Verify by reading: with no recipe ready the flow is identical to before (same roll, same `Opened` payload plus a nil). Run all specs; `selene src`; `stylua src`. The Studio check is in Task 8.
- [ ] **Step 4:** Commit when the owner asks: `feat: a boss chest evolves a ready recipe`.

### Task 4: Purple's wind-up and blast (server)

**Files:**
- Modify: `src/Server/ServerScriptService/Services/Run/WeaponService.luau`

**Interfaces:**
- Consumes: `Config.Weapons.Purple.Charge`, `Loadout.weaponStats` (already returns `Radius`, `Damage`, `Cooldown` with the Reach, Might and Haste mods), `EnemyService:HitCircle(x, z, radius, damage, knockback, struck, deadXZ)`.
- Produces:
  - `WeaponService.Client.Charge`: a signal `(userId: number, seconds: number)`, sent when a Purple wind-up starts. Add its comment next to `Fired`.
  - `Fired` with weapon id `"Purple"` at the blast: `({ userId, px, pz, <hits> }, nil, "Purple", radius)`, sent even when nothing was hit.
  - `WeaponService:_charge(userId: number, stats, id: string, seconds: number)` and `WeaponService:_blast(userId: number, stats, id: string)`.

- [ ] **Step 1:** At the top of `_fire`, for a weapon whose `Config.Weapons[held.id].Charge` is set: call `_charge`, set `next[held.id] = now + stats.Cooldown`, and return (it fires every cooldown whether or not anything is near).
- [ ] **Step 2:** `_charge` fires `Client.Charge:FireAll(userId, seconds)` and `task.delay(seconds, function() self:_blast(userId, stats, id) end)`.
- [ ] **Step 3:** `_blast`: return when the run is not running; while the run is running but not active, `task.wait(0.1)` and check again (a pause delays it); return when the player is gone, has no root part or is not alive (`PartyService:IsAlive`). Then, from where the player stands, call `HitCircle(px, pz, stats.Radius, stats.Damage, 0, struck, deadXZ)`, drop gems for each kill like `_again`, and fire `Fired` as above with `stats.Radius`.
- [ ] **Step 4:** Verify by reading that the path for every other weapon is unchanged. Run all specs; `selene src`; `stylua src`. The Studio check is in Task 8.
- [ ] **Step 5:** Commit when the owner asks: `feat: Purple charges, then blasts the circle around its player`.

### Task 5: The chest line (client)

**Files:**
- Modify: `src/Client/StarterPlayerScripts/Controllers/Run/ChestController.luau` (the `Opened` handler)

**Interfaces:**
- Consumes: the fifth argument `evolved: string?` of `Opened` (Task 3), `Config.Evolutions`, `Config.Weapons`, `Config.Items`.

- [ ] **Step 1:** Set `panel.RichText = true`. In the `Opened` handler take `evolved`; when set, find the recipe in `Config.Evolutions` by `To`, and insert as the first line `<font color="#B060FF">NAME + NAME → TO</font>` (names from `Config.Weapons`, and `Config.Items` for a recipe B item). The "Nothing to upgrade" line must not show when there is an evolution.
- [ ] **Step 2:** Verify by reading the panel text for `evolved == nil` (unchanged), `evolved` with no upgrades, and `evolved` with upgrades. `selene src`; `stylua src`. The Studio check is in Task 8.
- [ ] **Step 3:** Commit when the owner asks: `feat: show an evolution as the first line of the chest`.

### Task 6: The wind-up and the blast (client)

**Files:**
- Modify: `src/Client/StarterPlayerScripts/Controllers/Run/WeaponFxController.luau`

**Interfaces:**
- Consumes: `WeaponService.Charge` and `Fired` (Task 4), `Config.PurpleFx`, `Config.Weapons.Purple`, `Config.PulseFx` and `Config.BoltFx` (the looks of the Blue and Red orbs), the existing `newOrb(source, cfg, position)`, `stopOrb(orb)`, `BLUE_ORB`, `RED_ORB`.
- Produces: `PURPLE_ORB = ReplicatedStorage.Assets.Weapons.Purple.PurpleVFX :: BasePart`; `WeaponFxController:_charge(folder, userId, seconds)`, `:_wind(now)` (called each frame next to `_spin` and `_fly`), `:_boom(folder, flat, radius)`.

- [ ] **Step 1:** `newOrb` must accept a `cfg` with no `Trail` (skip the ribbon when it is nil). Check that Blue and Red still get their ribbon.
- [ ] **Step 2:** Connect `WeaponService.Charge` in `OwlStart` to `_charge`. In the `Fired` handler route `weaponId == "Purple"` to `_boom` before the `swing` test.
- [ ] **Step 3:** `_charge` records `{ player, blue, red, born, seconds }` in `self._winds` (create the table in `OwlInit` next to `_pulses`): a Blue orb and a Red orb made with `newOrb`. `_wind(now)` follows the player's root part: for the first `MeetShare` of the wind-up the two orbs move from `Apart` studs either side (Blue on -X, Red on +X) to the point `Height` studs above the root, eased; at the meeting both are stopped (`stopOrb`) and a Purple orb (`newOrb(PURPLE_ORB, Config.PurpleFx, ...)` held in a `Model` so `ScaleTo` can be called each frame) takes their place and grows from `GrowFrom` to 1 until the wind-up ends. A wind-up whose player has gone is cleaned up.
- [ ] **Step 4:** `_boom` takes the wind-up of `flat[1]` (or makes a Purple orb at the packet's position when there is none) and, over `BlastSeconds`, scales it up to `radius / OrbReach` (the Light's `Range` is scaled by hand, as `newOrb` does), then fades over `FadeSeconds` and removes it. The flashes and damage numbers need nothing here: they read the same `Fired` packet.
- [ ] **Step 5:** Verify by reading that a player's own wind-up never leaves an orb behind when `Fired` does not arrive (a timeout of `seconds + 2` removes it). `selene src`; `stylua src`. The Studio check is in Task 8.
- [ ] **Step 6:** Commit when the owner asks: `feat: draw Purple's wind-up and blast`.

### Task 7: Icon

**Files:**
- Rename: `ui/icons/GojoPurple_icon.png` to `ui/icons/Purple_icon.png` (the convention is `<Name>_icon.png`, and the real anime name stays out of the repo, per GAME_DESIGN.md Look)
- Modify: `scripts/ASSETS.md`, `src/ReplicatedStorage/Shared/Config.luau` (`Config.Weapons.Purple.Icon`)

- [ ] **Step 1:** Rename the file. Ask the owner before uploading: it sends the picture to Roblox. After a yes: `python scripts/upload_asset.py --file ui/icons/Purple_icon.png --name Purple_icon --asset-type Image --description "Weapon icon"` (needs `ROBLOX_API_KEY` and `ROBLOX_USER_ID` or `ROBLOX_GROUP_ID`; if they are not set, the owner uploads it).
- [ ] **Step 2:** Put the id in `Config.Weapons.Purple.Icon = "rbxassetid://<id>", -- ids: scripts/ASSETS.md` and add a row `| Purple_icon | <id> | Config.Weapons.Purple.Icon, from ui/icons/Purple_icon.png | <date> |` under Images in `scripts/ASSETS.md`.
- [ ] **Step 3:** `selene src`; `stylua src`. Commit when the owner asks: `feat: Purple icon`.

### Task 8: Studio gate and documents

**Files:**
- Modify: `GAME_DESIGN.md`, `DEVELOPMENT.md`
- Modify (test values only, restored afterwards): `src/ReplicatedStorage/Shared/Config.luau`

- [ ] **Step 1:** Ask the owner for a playtest (it reads their real save data). With a yes, and with `rojo serve` connected, set test values in `Config`: `Config.Weapons.Blue.MaxLevel = 1`, `Config.Weapons.Red.MaxLevel = 1`, `Config.Loadout.Start = { "Blue", "Red" }`, `Config.Timeline.BossEvery` small (a few seconds). Wait about 2 s for Rojo, then Play (`StudioMode = Run` stays set).
- [ ] **Step 2:** Check by numbers and by looking (screen capture; a ScreenGui and particles show, a BillboardGui does not):
  - the chest panel's first line is the purple `Blue + Red → Purple`; the loadout then holds Purple and neither Blue nor Red; a roll of 1 gives no other line;
  - the wind-up: two effects meet above the head and follow the player, Purple grows, then the blast;
  - the blast: damage numbers and flashes come at the blast, not before; enemies within 30 studs take about 250, enemies outside take none; a boss is hurt and not pushed;
  - a second Purple does not arrive when Blue and Red are rebuilt to the maximum (set the test values again);
  - the player dying or the run ending during the wind-up: no error in either console, no orb left behind;
  - a level-up or chest during the wind-up: the blast comes after the pause;
  - 200 enemies in the circle: frame rate and server tick hold (measure in its own Play, with only the frame counter: MISTAKE.md 5); the visible glow reaches about `Radius` studs, and `Config.PurpleFx.OrbReach` is set from that.
  - the server and client consoles of a clean Play have no warning.
- [ ] **Step 3:** Restore every test value: `git checkout -- src/ReplicatedStorage/Shared/Config.luau` (this also drops any edit made since the last commit, so commit the earlier tasks first), then set the measured `Config.PurpleFx.OrbReach` again by hand.
- [ ] **Step 4:** Update the documents. `GAME_DESIGN.md`: replace "Weapons can evolve when their conditions are met (proposal)" with the owner's rules (two recipe kinds, at a boss chest, one result locked to the evolution, the two weapons of recipe A merge into one); the chest line in Run loop; a Purple bullet in Weapons; a line that Purple is not the 30:00 boss weapon. `DEVELOPMENT.md`: a Purple bullet in Weapons (`Config.Evolutions`, `Shared/Evolution`, `WeaponService._charge` and `_blast`, `WeaponFxController._charge` and `_boom`, `PurpleVFX.rbxm`), and that `Purple.rbxm` is not used. Add an entry to `MISTAKE.md` only if a mistake turned up.
- [ ] **Step 5:** Run all specs, `selene src`, `stylua src`. Report the playtest numbers to the owner. Commit when the owner asks: `docs: weapon evolution and Purple`. Merging into `develop` is only when the owner asks, with `rojo serve` stopped (DEVELOPMENT.md, Git).

## Not in this plan

- The blast sound (the owner has none yet; `Config.Sound.PurpleBoom` stays unset and nothing plays).
- The 30:00 boss, other recipes, a separate evolution scene.
- The mesh model `Purple.rbxm`, which no task uses.
