# Prism Beam refraction (2026-12-22)

Replaces the [beam aimed by walking](2026-12-20-prism-beam-rework-design.md). The owner found it dull, weak and not pretty, and picked "refraction" from four options.

## Rules

- Every `Cooldown` (1.8 s), if an enemy stands within `Range` (35 studs) of the player, the prism over the player fires a beam at the nearest one. Everything in the lane from the player to that enemy (`Width` 2.5 studs) takes `Damage`.
- At the target the beam breaks into `Count` rays: 3, one more at levels 3 and 5, and Clone Scroll adds one for each projectile it gives.
- The rays point at the enemies nearest to the target, nearest first. When fewer enemies are near than there are rays, the rest fan out `RayFan` degrees apart along the beam's own direction, so the beam always splits.
- Each ray is a lane of `Split` studs (18) that starts `Gap` studs (1) past the target, so the target is not hit again, and does `SplitShare` (0.6) of `Damage`.
- One hit per use; nothing lasts, so Arcane Focus no longer helps it.
- With nothing in reach it does not fire and the cooldown does not start.

All numbers are proposals. With them the Balance sheet gives 13.9 damage a second on one enemy at level 1 and 35 at level 5, about the Whip's and the Katana's.

## Look

- The prism model shows over the player for a moment.
- A white beam runs from the prism down to the target, with the plasma crackle round it.
- Where it breaks, a star-burst flash.
- The rays leave in the colours of a rainbow, one colour each in order (red, orange, yellow, green, blue, violet).
- Every beam thins to nothing in 0.35 s.

## Code

- `Shared/Prism.rays`: the ray directions (spec `tests/Prism.spec`).
- `EnemyService:NearestSpots`: where the enemies nearest a point stand.
- `WeaponService:_prism`: the hits and the `Fired` messages.
- `WeaponFxController:_prism`: the look.
- `Shared/Beam.turn` and the server and client beam lists are gone.
