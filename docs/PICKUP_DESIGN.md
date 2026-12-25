# Pickup design

Things on the ground that a player walks into during a run. Part of [GAME_DESIGN.md](../GAME_DESIGN.md) (Run loop). How the code does it: [PICKUP_CODE.md](PICKUP_CODE.md).

## Pickups

**Pickups** (built, not yet judged in Studio): things on the ground that a player walks into for an effect at once; nothing is held. The Magnet item (and a crest's pickup range) lets a player take one from farther away, by the same share as for gems, and it flies into them (4 studs without it, 12 at Magnet 5). One lies down at a random spot of the map about every 2 minutes of run time, and a killed enemy has a very small chance to drop one where it died. Five kinds, drawn by weight:
- **Chicken:** heals the taker.
- **Flame:** the taker breathes fire in a long, wide lane in front of them for 10 seconds, like the Nduja Fritta Tanto of Vampire Survivors.
- **Hourglass:** every enemy, bosses and Death too, stands still and hurts no one for 10 seconds, like its Orologion; arrows already flying still land.
- **Vortex:** every XP gem on the ground flies to the taker, with their Insight, into the party's bar.
- **Purge Bell:** every normal enemy dies at once and drops its gems; minibosses, Death and teammates' graves are not touched. Everyone hears it.
- A second Flame or Hourglass while one runs sets the time back, it does not add. A level-up or chest pause holds the timers. The numbers are proposals; the models and icons are the owner's. The models and icons are the owner's. Design: [pickups design](superpowers/specs/2026-12-18-pickups-design.md).
