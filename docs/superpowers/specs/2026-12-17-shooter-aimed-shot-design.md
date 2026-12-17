# Shooter: walk in, lock a direction, shoot along it (design)

Date: 2026-12-17. Size: small change (shooter behaviour only). Status: built and played by the owner; this is the state after their playtests.

## Intent

The owner wants a shooter the player can read and dodge. It used to walk up to chaser range and shoot an arrow in a random direction, so it felt like a chaser that stops now and then, and the shot was either unavoidable or pointless.

## Behaviour (owner, 2026-12-17)

1. The shooter keeps walking toward the nearest player like a chaser. It stands only while it attacks.
2. It starts an attack (now and then, `Config.Shooter.FireEvery`) only when a player is within `Config.Shooter.Range` (70 studs).
3. When the attack starts it locks the direction to the nearest player at that moment. The direction is not updated afterwards, so a player who moves is not followed.
4. While it draws (`ReleaseSeconds`) a red "!" shows over its head. It goes when the arrow leaves.
5. The arrow flies along the locked direction, `Range` plus one hit radius far (`Life` is worked out from `Range`, so it never falls short of a player at the edge of the range). A player who has left that line is not hit.

## Goals, non-goals, anti-goals

- Goal: a shooter's hit is avoidable by a player who sees the "!" and moves.
- Goal: the server stays the only judge of hits. The "!" is a look only.
- Non-goal: no stand-off distance and no retreat. Chasers and shooters walk the same way (`Config.Enemy.StopRadius`).
- Non-goal: no new hit rule (no ground circle, no area blast). The arrow stays a straight bullet.
- Anti-goal: more enemy bullets than `Config.Shooter.Capacity`, or a client cost per telegraph that grows with the horde (the "!" is made once per shooter model and reused).

## Design

- **Aim and reach.** `EnemySim.attack(..., tx, tz, targetCount, reach)`: a free shooter rolls its start chance; if the nearest target is within `reach` it stores `atan2` toward it and starts, else nothing starts. With no target nothing starts. `EnemyService` passes `Config.Shooter.Range` as `reach`. The `Shooting` signal still carries the enemy id and the angle.
- **Telegraph.** `EnemyRenderController:_showSign` makes a `BillboardGui` with a "!" once per rig, above the model's top, `AlwaysOnTop`, `Config.Shooter.SignSize` pixels, `SignColor`. It counts down `ReleaseSeconds` in `_animate` (so a pause stops it) and is hidden by `_dropSign` at the release or when the rig goes back to walking (also when the shooter is released).
- **Specs.** `tests/EnemySim.spec`: attack aims at the nearest of two targets, does not start with no target or out of reach, gives a real angle with a target on the shooter.

## History of the numbers

- `Range` was a stop distance first: 22, then 35, then 70 (too near each time). The owner then asked for the shooter to keep walking, so it became only the distance at which an attack may start and the arrow's range.
- `FireEvery` went from 3 to 6 (3 was too much).
- A red lane on the ground (along the locked line, as long as the arrow flies) was built first and replaced by the "!" at the owner's request; its code is deleted. The "!" does not show the direction.

## Left to the builder

- The final numbers (`Range`, `FireEvery`, arrow speed, `SignSize`) after more playtests, with 100 enemies at most.
- The "!" height (model height plus 1.5 studs) and look on the other maps' shooters.
- Config `Share = 1` and `From = 0` are test values (only shooters spawn); the real ones are 0.1 and 60.
