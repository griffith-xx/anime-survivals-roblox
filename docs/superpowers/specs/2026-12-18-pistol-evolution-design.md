# Pistol evolution (Cannon): design

Note (owner, 2026-12-18): after the first test the rate and damage were cut. `Cooldown` is 0.6 s and `Damage` 30 (not 0.1 s and 12); the numbers below are the first proposal.

Status: approved by the owner, name Cannon (2026-12-18). Date: 2026-12-18. Size: a small change (a recipe, one weapon file, one server branch, one client look).

## Intent

The second evolved weapon, after Purple. A Pistol at its top level (5) while the player holds a Clone Scroll (any level) turns, when a boss or miniboss chest is opened, into a weapon that fires a stream of big bullets that pierce everything in their path. The owner's words (2026-12-18): "a big bullet that pierces several enemies, Clone Scroll helps, no cooldown". The owner picked a stream of bullets (about 7 to 10 a second) over a beam or one long shot.

## Goals

- A second evolution, and the first of the kind B recipe (one weapon plus a named item; the item stays).
- Feels like the Pistol grown up: the same aim (the nearest enemy), a much heavier, faster, piercing shot.
- Clone Scroll still helps the evolved weapon (more bullets), so the item is worth keeping after the evolution.

## Non-goals

- No levels (like Purple, `MaxLevel = 1`), no new item, no new chest rule.
- No real flying bullets on the server (approach B below).

## Anti-goals

- A weapon that lags the server: the stream must stay cheap at 100 enemies.
- A weapon that makes the Pistol pointless before the evolution, or a Pistol that is never worth taking.
- Kind B recipes that look done but were never run in the game (see Testing).

## Constraints

- The weapon tick is `Config.Net.TickRate` (15 a second) and `Loadout` keeps a cooldown floor of 0.1 s (`MIN_COOLDOWN`), so "no cooldown" is the fastest rate the tick allows: one volley per tick at most, about 7.5 volleys a second.
- The server is authoritative: the hit is done on the server when the weapon fires; the client only draws the bullet.
- Test with 100 enemies at most (`Config.Timeline.PeakCount`).

## Approaches

- **A. A lane hit at once, bullets drawn by the client (chosen by the owner).** Each cooldown the server aims at the nearest enemy and hits everyone in a wide lane (`EnemyService:HitLane`), the way Kunai Fan's `_kunai` does. The client draws the big bullet flying along the lane. Cheapest, one precedent already works, Clone Scroll plugs into `Count`. Trade-off: enemies are hit when the bullet leaves, before it reaches them (as with the Pistol and Red now).
- **B. Real bullets on the server that hit what they pass (like Gale Ring).** Damage matches the picture, but more state, more care on pause, death and the live-projectile cap. Kept as the way to go if A feels wrong in play; the recipe and config would not change.
- **C. A continuous beam.** Dropped: the owner chose the stream.

## Design

- **Recipe:** `Config.Evolutions` gets `{ To = "Cannon", Weapon = "Pistol", Item = "CloneScroll" }`. `Shared/Evolution` already handles it: Pistol is replaced in its slot by Cannon at level 1, Clone Scroll stays, and Pistol is never offered again (`usedUp`).
- **Weapon file** `Config/Weapons/Cannon.luau`, like `Purple.luau`: `MaxLevel = 1`, not in `Config.Unlocked.Weapons`, added to `Config.Weapons`. Fields: `Damage`, `Cooldown` (0.1, which the tick rounds up), `Range`, `Width` (the lane, so the Reach item widens and lengthens it), `Count = 1` (Clone Scroll adds one bullet per level, so up to 4), `Gap` (studs between two bullets of a volley), `NoCarry = true`, `Fx`, `Sound`, `Icon`, `Description`.
- **Server:** a branch in `WeaponService._fire` for the weapon: aim at the nearest enemy within `Range` (`EnemyService:AimAhead` with a half angle of 180, as the Gale Ring does), and fire only when one is in reach, like the Pistol (no target, no shot, the cooldown does not start). A volley is `Count` parallel lanes side by side, each offset sideways by `Gap`, every one a `HitLane` with no carry and no knockback, sent as its own `Fired` with `{ dx, dz, range }` like the kunai. An enemy in two lanes is hit twice; that is the price of standing in front of several bullets.
- **Client:** `DRAW.Cannon` draws one big neon bullet per `Fired` flying along its lane at `Fx.Speed`, taken from a pool (up to about 4 bullets a tick, so parts are reused, not created and destroyed). The sound plays at most once every `Sound.Gap` seconds for the owner, quieter, like the Pistol's.
- **Numbers, all proposals to tune in play:** `Damage` 12 (the Pistol at level 5 does 20 every 0.28 s, 71 a second to one target; this is about 90 a second to each enemy in the lane), `Range` 40 (Pistol 32), `Width` 5, `Gap` 5, `Fx.Speed` 200.

## My calls (not yet confirmed by the owner)

- Name: `Cannon` (a placeholder; easy to rename: the id, `Name`, the file).
- Bullets of a volley run side by side and parallel, not in a fan.
- It aims at the nearest enemy all round (not only the front) and fires only with a target in reach.
- Icon: the Pistol's, until the owner gives one. Bullet: made in code, no model. Sound: the Pistol's shot.
- Damage 12 for every bullet of a volley; a critical hit (Spirit Mask) is rolled once per volley, like the other weapons.

## Testing

- A Lune spec for the recipe: the first kind B recipe in the real `Config.Evolutions` is ready at Pistol 5 plus Clone Scroll 1, not ready at Pistol 4 or without the scroll, and `apply` leaves the item (extend `tests/Evolution.spec` and `tests/RealConfig.spec`).
- Studio, with the owner's OK: give Pistol at level 5 and Clone Scroll (`/give`, or `StudioFullLoadout`), open a chest (`/chest`), check that the chest screen shows the evolution line, the slot turns into Cannon, Clone Scroll is still held and the Pistol is not offered again. Then judge the look and the rate in the game camera with 100 enemies, and read the console of a clean Play.
- Kind B has never run in the game: also check the Index and the chest window show a recipe with an item (`IndexController`, `ChestController`, `ChestDemoController` read `Config.Evolutions`).

## Left to the builder

The exact numbers above, the bullet's look (colour, size, trail), the pool size, `Gap` and `Count` handling at the arena edge, and the game data sheet (`scripts/make_game_sheets.py`) and the `docs/WEAPON_CODE.md` and `GAME_DESIGN.md` text for the new weapon.
