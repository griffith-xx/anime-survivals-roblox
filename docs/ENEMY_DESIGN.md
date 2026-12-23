# Enemy design

How enemies behave in a run, for the owner and anyone designing. Part of [GAME_DESIGN.md](../GAME_DESIGN.md). Enemy models on a map (files, roles, box limit): [ENEMY_CODE.md](ENEMY_CODE.md). Which enemies each map has: [MAP_DESIGN.md](MAP_DESIGN.md).

## Enemies

- Each map has its own set of enemies (see [MAP_DESIGN.md](MAP_DESIGN.md)).
- There are two kinds of enemy behavior. Most enemies are **chasers**: they walk toward the player and deal damage on contact. A smaller share are **shooters**: they shoot arrows from a distance.
- A **shooter** keeps walking toward the nearest player like a chaser and stands only while it attacks. It starts an attack only when a player is within the distance its arrow flies (70 studs, a proposal), so the arrow never falls short. When it attacks it locks the direction to the player at that moment, shows a red "!" over its head (client only) while it draws, and shoots its arrow along the locked line. A player who has left that line is not hit. Design: [shooter aimed shot design](superpowers/specs/2026-12-17-shooter-aimed-shot-design.md).
- Enemies of the same kind differ only in stats (HP, speed, damage) and look.
- Maps have no boss every 5 minutes (owner, 2026-12-22: removed; a pack of minibosses takes its place). The big enemies are the miniboss and Death (see below). "Boss" in other docs ("bosses are not pushed") means these two.

Shooter projectiles are extra data the server must update and replicate, so the number of live enemy projectiles needs a limit. The exact limit and the shooter share per map are left to the builder and to tuning.

## Set pieces

Owner, 2026-12-23: enemies only ran into the player and shot, so a run played the same all the way through. From 1:30, then every 2 minutes (so never with a miniboss), one set piece is aimed at a living player picked at random, the two taking turns. A banner warns the whole party. All numbers are proposals (`Config.Events`).

- **Swarm:** 30 enemies in a block run straight through where the player stands, at 30 studs a second (a player walks 16), from 60 studs out. They do not turn and face the way they run, not the players; they are gone once past. The player steps out of the path or shoots through it.
- **Ring:** 64 enemies appear 42 studs round the player and close in slowly (4 studs a second at the start, half a chaser's speed), with 4 times the Hp. The player has to open a gap. What is left of it is gone after 20 seconds (no XP, no kill), so it cannot trail behind the party for the rest of the run. Near a wall the part of the ring past it is left out.
- Both are the map's chasers tinted red and drop XP as usual. On contact a ring enemy hurts about 3 times as much as a chaser, a swarm runner about 6 times (owner, 2026-12-23: twice what it did). Enemies do not block a character, so the hurt is what keeps a player in.
- A ring's enemies come on top of the wave: the normal ones keep coming while it stands. Both set pieces stay under the most enemies at once (200): when the field is full, the farthest ordinary enemies are taken away to make room (no XP, no kill).

## Miniboss and Death

- **Miniboss:** every 2 minutes a big enemy (a random model of the map's pool, its chasers and its shooter if it has one, drawn about 3 times a chaser's size; a shooter model shoots like a shooter, same arrows and rate; owner, 2026-12-20) comes in from the edge and walks at the party like a chaser. Killing it drops a treasure chest, so an evolution can come out of it too. It is never pushed or held back. At 5:00, 10:00, 15:00 and 20:00 a pack of 2 more comes too, in place of the old boss (owner, 2026-12-22; `Config.Timeline.PackEvery`, `PackSize`), so 20 minibosses come in a full run. Numbers are proposals.
- **Death (the 25:00 boss):** a very hard enemy meant to kill the player and force the run to end. It appears when the clock reaches 25:00 and the run does not end then; it goes on until the whole party is dead. It runs faster than a player, has an enormous Hp that does not grow with run time, and kills a player in seconds on contact. It is never pushed, drops no chest, and is the same on every map. It can only be beaten with evolved weapons, but nothing balances that fight yet.
