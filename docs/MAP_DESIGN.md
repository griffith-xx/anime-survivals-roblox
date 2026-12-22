# Map design

The maps of the game, for the owner and anyone designing. Part of [GAME_DESIGN.md](../GAME_DESIGN.md). How maps are built and added in code: [MAP_CODE.md](MAP_CODE.md); their enemy models: [ENEMY_CODE.md](ENEMY_CODE.md); how enemies behave: [ENEMY_DESIGN.md](ENEMY_DESIGN.md).

## Maps

- The game has multiple maps, each with its own enemies and its own difficulty; later maps are harder. The chosen map is sent to the reserved server when the party is teleported, and the server loads it. Layout, number of maps and rewards per map are not decided beyond the four below. How maps are built and added: [docs/MAP_CODE.md](MAP_CODE.md); their enemy models: [docs/ENEMY_CODE.md](ENEMY_CODE.md).
- Maps unlock one at a time in order. The main condition is to survive 20 minutes on the previous map in a run begun alone (a party run unlocks nothing yet); other conditions may be added later. The unlock is saved with the player's data and the Maps window shows the lock and a locked "More maps soon" row.
- Every map is the same size, 300 x 210 studs. Players walk freely inside it, held in by a limit near the edge; enemies appear just outside the limit and walk in, and are kept close to it. Trees and decor block no one.
- A map has one number, its enemy power: enemies do that times the damage and get a smaller Hp bonus, half of it, so Hp is always below the power. The map picker shows only a skull and `x1.2`, no words. Death is the same on every map. Power, Gold multiplier and unlock are proposals.

| Map | Power | Gold | Opens by | Look and enemies |
|---|---|---|---|---|
| Forest | 1.0 | 1.0 | open from the start | Closed forest arena: green floor with grass, flowers and small rocks to walk through, a loose row of round trees and two rows of tall pines behind, on a band 100 studs deep; no trees on the fighting ground. Its boss and shooter are borrowed by the other maps for now. |
| Farm | 1.2 | 1.5 | 20:00 on Forest | A fence on the walkable edge, a wall of hay bales, cornfield rows, a barn and silo on the north side; low vegetable plots and hay stacks in a checkerboard to walk through. Chasers Carrot Grunt and Cabbage Crawler, shooter Corn Gunner (slings stones), miniboss a big Cabbage Crawler; the boss is still the forest's. |
| Ninja | 1.4 | 2.0 | 20:00 on Farm | A walled village courtyard: sand yard with low decor, a low stone wall, a ring of ninja houses, an outer wall with a watchtower on each corner and a gate on the north, trees and mountains beyond (about 5500 props, frame rate still to be checked). Chasers Rogue Ninja, Puppet Warrior and Toad Summon (the Toad is the miniboss); shooter and boss are the forest's for now. |
| Mage | 1.7 | 2.5 | 20:00 on Ninja | A world of magic at night in violet and blue: dark stone floor with a painted rune circle, low mushrooms, crystal shards and rune stones, mana crystals as the light, ruined pillars, arches, obelisks and wizard towers round the outside, floating islands in the sky (about 2200 props; not yet seen in Studio). Chasers Imp Jester and Demon Brute (the Demon Brute is the miniboss), shooter Hex Warlock (throws an orb); the boss is the forest's (the Imp Caster is only a concept). |

The Skeleton (owner, 2026-12-20) is a chaser on every map: it is in each map's `Enemies.Chasers`, so it is also one of the models a miniboss can be.

Designs: [forest map](superpowers/specs/2026-12-11-forest-map-design.md), [farm map and unlock](superpowers/specs/2026-12-11-farm-map-unlock-design.md). Each map has its own music. The Forest band was sized for the old camera and is still to be judged with the default one.
