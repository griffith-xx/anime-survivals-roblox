# Enemy design

How enemies behave in a run, for the owner and anyone designing. Part of [GAME_DESIGN.md](../GAME_DESIGN.md). Enemy models on a map (files, roles, box limit): [ENEMY_CODE.md](ENEMY_CODE.md). Which enemies each map has: [MAP_DESIGN.md](MAP_DESIGN.md).

## Enemies

- Each map has its own set of enemies (see [MAP_DESIGN.md](MAP_DESIGN.md)).
- There are two kinds of enemy behavior. Most enemies are **chasers**: they walk toward the player and deal damage on contact. A smaller share are **shooters**: they shoot arrows from a distance.
- A **shooter** keeps walking toward the nearest player like a chaser and stands only while it attacks. It starts an attack only when a player is within the distance its arrow flies (70 studs, a proposal), so the arrow never falls short. When it attacks it locks the direction to the player at that moment, shows a red "!" over its head (client only) while it draws, and shoots its arrow along the locked line. A player who has left that line is not hit. Design: [shooter aimed shot design](superpowers/specs/2026-12-17-shooter-aimed-shot-design.md).
- Enemies of the same kind differ only in stats (HP, speed, damage) and look.
- Maps have no boss every 5 minutes (owner, 2026-12-22: removed; a pack of minibosses takes its place). The big enemies are the miniboss and Death (see below). "Boss" in other docs ("bosses are not pushed") means these two.

Shooter projectiles are extra data the server must update and replicate, so the number of live enemy projectiles needs a limit. The exact limit and the shooter share per map are left to the builder and to tuning.

## Miniboss and Death

- **Miniboss:** every 2 minutes a big enemy (a random model of the map's pool, its chasers and its shooter if it has one, drawn about 3 times a chaser's size; a shooter model shoots like a shooter, same arrows and rate; owner, 2026-12-20) comes in from the edge and walks at the party like a chaser. Killing it drops a treasure chest, so an evolution can come out of it too. It is never pushed or held back. At 5:00, 10:00, 15:00 and 20:00 a pack of 2 more comes too, in place of the old boss (owner, 2026-12-22; `Config.Timeline.PackEvery`, `PackSize`), so 20 minibosses come in a full run. Numbers are proposals.
- **Death (the 25:00 boss):** a very hard enemy meant to kill the player and force the run to end. It appears when the clock reaches 25:00 and the run does not end then; it goes on until the whole party is dead. It runs faster than a player, has an enormous Hp that does not grow with run time, and kills a player in seconds on contact. It is never pushed, drops no chest, and is the same on every map. It can only be beaten with evolved weapons, but nothing balances that fight yet.
