# Weapon evolution, and Purple (Blue + Red)

> **Built 2026-12-10; this spec is the picture at the start of the work.** What differs in the code now:
> - `Config` is a folder: Purple's numbers are `Config/Weapons/Purple.luau`, its look `Config.Weapons.Purple.Fx` (was `Config.PurpleFx`), its sound `Config.Weapons.Purple.Sound` (was `Config.Sound.PurpleBoom`; the owner gave the sound).
> - Purple's `Radius` is 120 (the whole camera view), not 30, and the screen flashes purple at the blast (`Fx.FlashColor`, `FlashTransparency`, `FlashSeconds`). The wind-up orbs hang 8 studs up (`Fx.Height`) and Red is drawn at Blue's size there.
> - There is no `Evolved` flag: an evolved weapon is simply one that is not in `Config.Unlocked.Weapons`. Weapons used up by an evolution are found with `Evolution.usedUp` (a recipe whose `To` is held), and `LevelUpService` leaves them out of the offers, so they also do not come back when the player started with the evolved weapon.
> - `Fired` for Purple is drawn through the `DRAW` table of `WeaponFxController`.
> Current state: [DEVELOPMENT.md](../../../DEVELOPMENT.md) and the code.

A feature of the run loop. Rules for the project: [DEVELOPMENT.md](../../../DEVELOPMENT.md), [MISTAKE.md](../../../MISTAKE.md). Game rules it extends: [GAME_DESIGN.md](../../../GAME_DESIGN.md), sections Run loop and Weapons.

Status: waiting for the owner's approval (2026-12-10). Calls marked (owner) were decided by the owner in conversation; calls marked (proposal) are the builder's and can be rejected.

## Intent

`GAME_DESIGN.md` says weapons "can evolve when their conditions are met (proposal)" and that the 30:00 boss can only be beaten with evolved weapons, but nothing else about evolution is decided or built. The owner wants evolution to be the moment that turns a run around: an evolved weapon is far stronger than what it came from.

This design builds **the evolution system** and **one recipe, Blue + Red -> Purple**. The owner chose to build the system first (owner): Purple is **not** the weapon that beats the 30:00 boss, and the 30:00 boss is not touched.

## Goals

- **Two kinds of recipe (owner):**
  - A, weapon + weapon: both weapons of a named pair are at their maximum level.
  - B, weapon + item: the named weapon is at its maximum level and the player holds the named item at any level. The item need not be maxed.
- **Evolution happens when a boss chest is opened, and only then (owner).** If a recipe is ready when the chest opens, one of the chest's rolled results is **locked** to be the evolution (owner). A chest that rolls 1 result gives the evolution only; one that rolls 3 gives the evolution and 2 other upgrades. (Reading of the owner's example, to be confirmed: "N rolled = 1 evolution + N-1 upgrades".)
- **Recipe A: the two weapons are removed and one new weapon takes their place (owner).** One weapon slot comes back.
- **Recipe B** (proposal, not asked for yet but the system supports it): the weapon is replaced by the evolved one; the item stays.
- **Purple (owner's description):** every so often a purple explosion goes off around the player, in a wide circle, and hurts every enemy near with very heavy damage.
- **The wind-up is shown (owner):** the Blue and Red effects hang above the character's head, come together and turn into the Purple effect, then it blows up. The hit happens at the blast, not at the start of the wind-up.
- **The chest screen shows it (owner, option 1):** a first line in the list, such as `Blue + Red -> Purple`, in purple, then the other upgrades as now.
- More recipes can be added by adding a row to a table, not by changing code.

## Non-goals

- The 30:00 boss, the "can only be beaten with evolved weapons" rule, and any weapon that is built to beat it (owner).
- A separate evolution scene with its own animation and sound. Option 2 of the chest screen, left for later (owner picked option 1).
- Levels for Purple: it has none, its numbers are fixed (proposal; it is the end of the line). Items still change it through the usual mods.
- Evolution at level-up, or by any way other than the boss chest.
- Any recipe other than Blue + Red. The type for recipe B and its spec are built, but no B recipe is in `Config` yet.

## Anti-goals

- Evolution is decided or applied on the client, or the chest result differs between players. The server rolls and applies it.
- A chest where the evolution is lost: a ready recipe must always be taken, whatever the roll count is.
- The two weapons vanish and no Purple arrives (a failed grant halfway). The change to the loadout is one step that either happens whole or not at all.
- Purple turns up in level-up offers, or can be upgraded, or can be rolled by a chest as an upgrade.
- The damage numbers appear before the blast, or the blast hurts enemies that are outside the circle that was drawn.
- A blast that hits 200 enemies (`Config.Timeline.PeakCount`) drops the frame rate or the server tick.
- Purple is useless (too weak to notice) or removes the whole run's challenge from minute 5 to 25 (too strong). The numbers are proposals, tuned by playtest.

## Approaches

**Where the rules live.**
1. **A recipe table in `Config` and a pure module (chosen).** `Config.Evolutions` lists the recipes; `Shared/Evolution.luau` finds a ready recipe, applies it and plans a chest. Pure rules, so they get a Lune spec like `Loadout`. A new recipe is a new row.
2. **Blue + Red written straight into `ChestService`.** Faster for one recipe, but the owner will add more, and a pure module can be specced.
3. **Evolve at level-up.** Against the owner's rule (chest only).

**When Purple hits.**
1. **The server waits, then hits (chosen).** At the start of the wind-up the server tells clients to draw it; after the wind-up it hits and sends the usual `Fired` for the blast. The same way Blue's later rounds are scheduled (`task.delay`, `WeaponService._again`).
2. **The server hits at once and the client delays the picture.** Rejected: the damage numbers and the white flashes come at the start, before the blast.

**The wind-up picture.**
1. **Reuse the three VFX parts and `newOrb` (chosen).** `BlueVFX`, `RedVFX` and `PurpleVFX` are already in the repo and `newOrb` already clones and scales them. The blast is the Purple orb grown fast to the circle's size.
2. **Particles built in code.** Rejected: the owner made the effects in Studio and asked for them.

## The design

**Data (`Config`).**
- `Config.Evolutions = { { To = "Purple", Weapons = { "Blue", "Red" } } }`. A recipe B row is `{ To = ..., Weapon = ..., Item = ... }`. Rows are tried in order; at most one evolves per chest (proposal).
- `Config.Weapons.Purple` (proposals; tuned by playtest): `Name = "Purple"`, `MaxLevel = 1`, `Evolved = true`, `Damage = 250`, `Cooldown = 12`, `Radius = 30`, `Charge = 1.5` (seconds of wind-up), `Range = 0`, `PerLevel = { Damage = 0, Cooldown = 0, Radius = 0 }`, no `Knockback` and no `Rounds`. 250 is more than a chaser has for the whole run (20 Hp growing to about 70) and a sixth of the boss's 1500. 30 studs is most of the camera frame (50 by 35 half-extents).
- `Purple` is not in `Config.Unlocked.Weapons`, so level-up never offers it. `MaxLevel = 1` makes `Config.maxLevel`, `Loadout.upgradable` and `OfferRoll` treat it as already maxed.
- `Config.PurpleFx` for the look (seconds the effects take to meet, height above the head, how fast the blast grows, its fade).
- `Config.Sound.PurpleBoom` is left empty until the owner gives a sound; nothing plays when it is empty.

**Rules (pure, with specs, `Shared/Evolution.luau`).**
- `Evolution.ready(loadout, recipes, maxLevel)` returns the first recipe whose condition holds, or nil. A: both weapons held with level at the cap given by `maxLevel(id)`. B: the weapon held at its cap and the item held at level 1 or more. A recipe is skipped when the player already holds its `To` weapon, so a player who rebuilds Blue and Red after evolving does not get a second Purple.
- `Evolution.apply(loadout, recipe)`: A removes both weapons and adds `{ id = To, level = 1 }` where the first of the two stood; B changes the weapon's id to `To`, level 1, and keeps the item. The held order of the other entries is kept. It changes nothing and returns false when a needed entry is missing.
- The chest count is not a function of its own: `ChestService` rolls `count - 1` upgrades with `Loadout.chestRoll` when a recipe is ready (so `count` 1 gives the evolution alone) and `count` upgrades otherwise. A weapon at its cap is not upgradable, so the roll can use the loadout before it changes, and Blue, Red and Purple can never be rolled as upgrades. (`Shared` modules do not require one another, so `Evolution` stays free of `Loadout`.)

**Server.**
- `LoadoutService:Evolve(plr, recipe)` calls `Evolution.apply` and sends the new weapons.
- `ChestService:_openChest` calls `Evolution.ready`, applies the evolution (if any) and then rolls and grants the upgrades through `Grant`, and sends `Opened(userId, chestId, upgrades, seconds, evolved)` where `evolved` is the recipe's `To` or nil. Nothing new is callable by a client.
- `WeaponService._fire`, for a weapon with `Charge` (Purple): it fires on every cooldown whether or not anything is near (like Red) and starts the cooldown at once; it sends the new Signal `WeaponService.Charge(userId, seconds)`, then `task.delay(Charge, ...)` runs the blast from where the player stands then: `EnemyService:HitCircle` with no knockback (bosses take the damage and are not pushed), gem drops as for other weapons, and `Fired` with weapon id `"Purple"` and the radius. If the player is down or the run has ended, the blast is dropped; if the run is paused (level-up, chest) it waits until the run resumes (proposal).
- The first Purple blast comes at once, since a new weapon has no cooldown yet (`next[id] or 0`). Fine: the chest screen pauses the run, and the blast follows the wind-up after it closes.

**Client (`WeaponFxController`, `ChestController`).**
- `Charge` (any player's, so the party sees it): above that player's head, following their root part, a Blue orb and a Red orb (`newOrb` with `BLUE_ORB` and `RED_ORB`) start a little apart and move together; when they meet they are removed and a Purple orb (`PurpleVFX`) takes their place at that spot and grows a little until the wind-up ends.
- `Fired` with `"Purple"`: the Purple orb is scaled up fast to the radius of the circle and fades (a kept `Model` holder so `ScaleTo` can be called every frame). The flashes and damage numbers come from the same packet as for other weapons. The owner hears `Config.Sound.PurpleBoom` once, if set.
- `newOrb` takes a settings table whose `Trail` may be missing; Purple has no ribbon trail.
- `ChestController`: when `evolved` is set, the first line of the panel is `<From names joined by " + "> -> <To>` in purple (the panel uses `RichText`); the rest is as now. The recipe is found in `Config.Evolutions` by `To`, so the client reads no new data.
- The HUD shows Purple by name until an icon is uploaded, as it does for a weapon with no `Icon`.

**Documents to update when it is built.** `GAME_DESIGN.md` (Run loop: replace the "Weapons can evolve (proposal)" line with the owner's rules; Weapons: Purple; Run loop: the chest), `DEVELOPMENT.md` (Weapons: Purple and the evolution module), and `MISTAKE.md` only if a mistake turns up.

## Check

- **Specs** `tests/Evolution.spec.luau`, written first: `ready` for A (both maxed, one at 4 of 5, one missing, in either held order, `To` already held), `ready` for B (weapon maxed with the item at 1, item missing, weapon not maxed), `apply` for A (both gone, Purple at level 1, a free slot, other weapons untouched and in order) and for B (weapon replaced, item kept), and that `Loadout.chestRoll` with a count of 0 gives nothing and that `Loadout.upgradable` and `OfferRoll.candidates` leave a maxed Purple out.
- **Studio playtest**, by numbers, because specs cannot see what Roblox does (MISTAKE.md 6): temporarily set `Config.Weapons.Blue.MaxLevel` and `Config.Weapons.Red.MaxLevel` to 1, give a charm in `Config.Charms` the weapon Blue and equip it (the run starts from the equipped charm; `Config.Loadout.Start` no longer exists), and add Red with a second test row or a level-up, and make the first boss come early (`Config.Timeline.BossEvery`), then restore every test value with `git checkout -- <file>` (MISTAKE.md 5). Check that the chest panel shows the purple line; that the loadout then holds Purple and neither Blue nor Red; that the wind-up shows two effects meeting above the head and following the player; that damage and flashes come at the blast and not before; that enemies within 30 studs take about 250 and those outside take none; that a boss is hurt and not pushed; that a paused run holds the blast; and the frame rate and the server tick when a blast hits 200 enemies (the damage-number ring and the flash must keep up).
- Read the client and server consoles of a clean Play for warnings.

## Left to the builder

- All numbers in `Config.Weapons.Purple` and `Config.PurpleFx`, the exact path of the two effects before they meet, how the blast grows and fades.
- A sound for the blast and an icon for Purple (the owner supplies them; uploaded assets go in `scripts/ASSETS.md`).
- How to wait out a pause during the wind-up (poll each tick or schedule again), as long as the blast is never lost to a pause.

## Calls to check

- **Roll count:** N rolled results become 1 evolution plus N-1 upgrades (the owner's example read this way).
- **One evolution per chest** even when two recipes are ready (there is only one recipe now).
- **No levels for Purple**, fixed numbers.
- **Bosses take the full 250** and are not pushed.
- **A pause during the wind-up** delays the blast instead of cancelling it.
- **The first blast comes right after the chest closes** rather than after one full cooldown.
- **Blue and Red can be offered again after evolving** (they stay in `Config.Unlocked.Weapons`); the owner has not said whether they should leave the pool once Purple is held. Left as it is.
- **The mesh model `Assets/Weapons/Purple/Purple.rbxm`** (one MeshPart, a voxel black hole with a ring, the same as the icon) is not used by this design; the owner can say if the blast should use it.
