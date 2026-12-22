# Wind Ring as a Cross (2026-12-22)

## Why

The owner found Wind Ring too close to Kunai Fan: both threw a fan of piercing shots at once, and Clone Scroll added shots to both. Wind Ring is to behave like the Cross of Vampire Survivors (https://vampire.survivors.wiki/w/Cross). Kunai Fan does not change.

## What

- A ring is thrown at the nearest enemy in reach. It slows down as it flies out, stops at `Range`, then speeds back up along the same line, passes the spot it was thrown from and flies on `Back` studs before it is gone. It does not home on the player.
- It cuts each enemy once on the way out and once on the way back (as before).
- More rings are thrown one after the other, `Interval` seconds apart, all the same way (no fan). A pause holds them.
- 1 ring at level 1, one more at levels 3 and 5; Clone Scroll adds one a level.
- The look (model, wind spiral, wake) stays; only the path changes.

## Approaches

1. **Cross as in Vampire Survivors (picked by the owner).** Out, slow, back past the player, rings in a row.
2. Keep the fan, only change the way back. Rejected: the fan is what made it look like Kunai Fan.
3. Rework Kunai Fan instead. Rejected: the owner wants Wind Ring changed.

## Change after the first playtest (owner, 2026-12-22)

The row of rings is gone: Wind Ring is always one ring and Clone Scroll does nothing for it. Levels add reach (`PerLevel.Range` 4) and turns (`Turns` 1, one more at levels 3 and 5): after its first turn the ring swings to and fro through the spot it was thrown from, stopping `Range` out on either side, cutting again on each pass, and after its last turn it flies off `Back` studs. `Count` and `Interval` are removed.

## Numbers (proposals)

`Range` 28, `Back` 60, top speed 60 studs a second (at the throw and from the spot it was thrown from on), `Damage` 12 each pass. Level 1 now has one ring instead of two, so early damage drops; tune after a playtest.

## Left to the builder

- The flight is computed from time in `Shared/Boomerang` (server and client use it, so they agree).
- `Fired` sends the turns with the throw, so the client flies the same path.
