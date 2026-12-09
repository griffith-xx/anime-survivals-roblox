# Pulse: a weapon that hits everything around the player, and knockback

Small feature in the run loop. Rules for the project: [DEVELOPMENT.md](../../../DEVELOPMENT.md), [MISTAKE.md](../../../MISTAKE.md).

Status: waiting for the owner's approval (2026-12-09). The owner chose the pulse and the knockback; calls marked (proposal) are the builder's and can be rejected.

## Intent

The run has a katana (an arc ahead) and a pistol (a shot at the nearest enemy). The owner wants a weapon that deals damage all around the player, the first of its kind, and that is slow in the first levels, not a constant tick. It also pushes the enemies back, so the player gets room to breathe.

## Goals

- A **pulse**: every few seconds a ring goes out from the player and every enemy inside the radius takes damage once and is pushed away from the player (owner's decision).
- Slow at level 1: about one pulse every 3 seconds; each level shortens the wait and grows the radius (owner: "not frequent in the first levels").
- Knockback is a slide, not a jump: an enemy gets a push away from the player that fades out in about a quarter of a second, and walks toward the player again afterwards (owner chose this over an instant move).
- Bosses are not pushed (proposal: they are big, have a lot of HP and the owner has no special moves for them).
- The flash and the damage number appear once per pulse per enemy, not every tick.
- The server decides who is hit, the damage and the push; the client only draws the ring and the slide it already sees in the snapshots.

## Non-goals

- No constant damage field (a second aura weapon, if wanted later).
- No knockback for the katana, the pistol or bolt and lance. The push belongs to the weapon (a `Knockback` field), so they can get it later.
- No stun beyond the slide, no damage when an enemy is pushed into another or a wall, no sound, no model (the ring is a drawn effect).
- No new item. The Reach item scales the radius through `ReachScale` like the other weapons.

## Anti-goals

- The player stands still and the pulse locks the horde away for ever. The push lasts about 0.25 s and the pulse is never closer than about 2 s, so an enemy can always come back.
- Enemies are pushed off the map or through one another, or the horde piles up on one side so that the separation pass makes it jitter.
- The client decides who is hit, or the ring shows a radius that is not the one the server used.
- The frame rate or the server tick with 200 enemies (`Config.Timeline.PeakCount`) gets worse.
- A paused run (level-up, chest) lets the slide go on or stops the snapshots (MISTAKE.md 8).

## Approaches

1. **Move the enemy at once.** The simplest: add the push to the position in one step. Rejected: clients receive positions 15 times a second, so it looks like a jump, not a slide.
2. **A fading push in the sim (chosen).** Each enemy gets a push velocity and a time left; `EnemySim.step` moves it by that and does not walk it toward the player until the push is over. Positions are replicated as they are today, so the client needs nothing new for the slide. The cost is three more arrays in `EnemySim`, kept in `spawn` and `remove`, and specs.
3. **A client-only slide.** Rejected: the server would not know where the enemy is, so hits and contact damage would disagree with what the player sees.

## The design

**Data (proposals, in `Config`).** `Config.Weapons.Pulse = { Name = "Pulse", Damage = 10, Cooldown = 3, Radius = 8, Knockback = 6, PerLevel = { Damage = 5, Cooldown = -0.25, Radius = 1 } }`. `Knockback` is the distance in studs. `Config.Knockback = { Seconds = 0.25 }` is how long the slide takes. At level 5 the pulse comes every 2 s and reaches 12 studs. Added to `Config.Unlocked.Weapons`.

**Rules (pure, with specs).**
- `Loadout.weaponStats` also returns `Radius` (grown by Reach like `Splash`) and `Knockback` for a weapon that has them.
- `EnemySim` gets `kvx`, `kvz` (the push velocity at its start) and `kbs` (seconds left). `EnemySim.knock(sim, i, ux, uz, distance, seconds)` sets them so the enemy slides `distance` studs away along the unit vector (u) while the speed falls evenly to 0. `EnemySim.step` moves a pushed enemy and skips its walk; `spawn` and `remove` keep the three arrays in line.

**Server.**
- `EnemyService:HitCircle(x, z, radius, damage, knockback, struck, deadXZ)`: every enemy within the radius of the player (`EnemySim.addInCircle`) takes the damage through `_strike`, and each one that lives and is not a boss is pushed away from (x, z) with `EnemySim.knock`.
- `WeaponService._fire` calls it for a weapon that has a `Radius`. Like the others it fires and starts its cooldown only when it hit something. `Fired` sends the radius in the same last slot as the splash.
- The corpse buff and the damage numbers work as for the other weapons (they come from `_strike`).

**Client.** `WeaponFxController` draws a ring: a flat neon disc that grows from the player to `Radius` in a short time and fades, at the shooter's position from the `Fired` packet. One new section in `Config` for its look (proposals: colour, seconds, thickness).

**Check.** Specs for the sim rules and `weaponStats`. A Studio playtest with the pulse as the starting weapon: the distance enemies slide (about `Knockback`), that bosses stay, that the horde walks back, the frame rate and the server tick at 200 enemies, and that a paused run does not move anything.

## Left to the builder

- The exact numbers (damage, cooldown, radius, knockback, slide time), the ring's colour and speed, and an icon (the HUD shows the name until one is uploaded).
- Whether an enemy that is attacking (a shooter) is pushed in the middle of its attack: proposal, yes, with no special case.
