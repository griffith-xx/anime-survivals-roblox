# Pickup design

Things on the ground that a player walks into during a run. Part of [GAME_DESIGN.md](../GAME_DESIGN.md) (Run loop). How the code does it: Pickups in [DEVELOPMENT.md](../DEVELOPMENT.md).

## Pickups

**Pickups** (built, not yet judged in Studio): things on the ground that a player walks into for an effect at once; nothing is held. One lies down at a random spot of the map every 3 to 4 minutes of run time, and a killed enemy has a very small chance to drop one where it died. Three kinds, drawn by weight:
- **Chicken:** heals the taker.
- **Flame:** the taker breathes fire in a long, wide lane in front of them for 10 seconds, like the Nduja Fritta Tanto of Vampire Survivors.
- **Hourglass:** every enemy, bosses and Death too, stands still and hurts no one for 10 seconds, like its Orologion; arrows already flying still land.
- A second Flame or Hourglass while one runs sets the time back, it does not add. A level-up or chest pause holds the timers. The numbers are proposals; the models and icons are the owner's. More kinds may follow (a kill-all, a gem vacuum). Design: [pickups design](superpowers/specs/2026-12-18-pickups-design.md).
