# Frost Nova rework: freeze, then shatter

Owner, 2026-12-22. The old Frost Nova (a ring that slows by half for 2 seconds) was dull, its slow was not felt, and it did not look good. The owner chose "freeze, then shatter".

## Rule

- Every cooldown, if an enemy is within `Radius` of the player, the ring hurts everything in it for `Damage` and freezes it for `SlowSeconds` (1.2 s).
- A frozen enemy does not walk, deals no contact damage and starts no shot. A shooter already drawing holds its draw until the freeze ends.
- When the freeze ends, the ice shatters: every enemy within `ShardRadius` (4 studs) of each frozen enemy still alive takes `Shatter` (1) times the damage, once. Overlapping circles do not add up.
- Bosses, minibosses and Death are hurt but never frozen, and a boss never shatters.
- Arcane Focus lengthens the freeze (`SlowSeconds`), and the shatter waits for it.
- The freeze and the shatter run on the run clock: a level-up or chest pause holds them.
- A player who is down or gone loses the shatter, like a Blast Tag. The freeze still runs out on its own.

## Numbers (proposals)

| | Level 1 | Per level |
|---|---|---|
| Damage | 3 | +1.5 |
| Cooldown | 3.5 s | -0.15 s |
| Radius | 14 | +1.5 |
| Freeze | 1.2 s | none |
| Shatter | 1 times the damage | none |
| ShardRadius | 4 | none |

The damage was cut the same day (owner, 2026-12-22: it should be a crowd control weapon, not a damage one; it was Damage 6 +3 a level and Shatter 3; Shatter was then cut again from 2 to 1). The balance sheet now puts it at 1.7 to 6.2 damage per second on one enemy and 21 to 155 on a crowd at levels 1 to 5. Tune it after a playtest.

## How it is built

- `EnemySim`: a slow of strength 1 is a freeze (`EnemySim.frozen`). It keeps its exact time, and a weaker slow on a frozen enemy is ignored, so a Frost Amulet proc does not move the shatter. `sumWithin` leaves frozen enemies out, and `attack` skips them.
- `EnemyService:SpotsOf(ids, out)`: where the living enemies with those ids stand, without bosses or graves.
- `WeaponService`: the `Radius` branch with `def.Shatter` stores `{ userId, id, ids, left, stats }` in `_shatters`, stepped by `_stepShatters` in `_tick`. The nova's `Fired` swing is `{ seconds, x1, z1, ... }`, and the shatter's `Fired` swing is `{ 0, x1, z1, ... }`.
- `WeaponFxController`: on the nova, `_frost` (the old look) plus `_iceBlocks` (an Ice-material block on each frozen enemy for the freeze). On the shatter, `_shatter` draws shards from each spot and a burst at the first `Fx.MaxBursts` spots. At most `Fx.MaxBlocks` spots are drawn.

## Not done

- No sound of its own for the shatter.
- An enemy killed while frozen leaves its block until the freeze ends.
- Not yet seen in Studio.
