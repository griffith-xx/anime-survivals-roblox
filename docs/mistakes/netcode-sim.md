# Mistakes: Replication and enemy simulation

Entry numbers are the same as in [MISTAKE_INDEX.md](../../MISTAKE_INDEX.md). Add a new entry here and in the index.

## 1. A constant render delay behind server time made enemies step at 15 Hz

- **What happened:** The client drew enemies at `GetServerTimeNow() - 0.15` and blended the two newest samples. Every gate number passed (60 FPS, 28 KB/s, 0.1 ms tick), yet enemies moved in one 0.67-stud step every fourth frame instead of gliding.
- **Why:** Snapshots come every 1/15 s. A time that trails the clock by a constant is older than the second-newest sample for every packet phase, so the interpolator held that sample and jumped on each new packet. No constant delay fits between two samples. The clocks themselves agreed within 7 ms.
- **Fix:** `SnapshotInterpolator.renderTime` anchors the render clock to the newest packet, one tick behind it, advancing in real time and held at the newest. Spec added first.
- **How to avoid:** FPS and bandwidth do not show smoothness. Measure the on-screen speed of an enemy per frame (distance / dt). A smooth horde shows a speed close to the sim speed on nearly every frame. A stepped one shows a few fast frames among many still ones. If a design buffers only two samples, check that the render time can actually fall between them.

## 7. Separation that pushes less than the enemies walk leaves a pile

- **What happened:** The first M3 Studio run killed the player in 15 s even at a fifth of the damage: 37 enemies were within 3 studs of the player (limit 12). Every Lune spec passed, including the spec of the separation itself.
- **Why:** `EnemySim.step` moved every enemy 0.67 studs toward the player each tick, and `SpatialGrid.separate` pushed an overlapping pair apart by at most (2 - d) / 2 each. The two balance at a distance of about 0.67, so a crowd presses together. More passes or neighbours did not fix it.
- **Fix:** `SpatialGrid.separate` records how many others overlap each enemy and `EnemySim.step` skips an enemy overlapped by `Config.Enemy.CrowdLimit` or more. `tests/CrowdSim.spec` runs step and separation together for 10 s and failed first.
- **How to avoid:** Test two systems that act on the same value together (here walking and separating), not only each alone. A crowd needs a spec with the real counts (the peak count of chasers around one target) and a bound on how many end up near the target.

## 8. Pausing the run stopped the snapshots, so clients swept the whole horde

- **What happened:** The first M4 Studio run measured a 50-stud jump of enemies when a level-up pause ended, and the pause measurement itself was invalid (the tracked enemy parts were gone).
- **Why:** `EnemyService._tick` returned early while the run was paused, so no `Snapshot` was sent. After `StaleSeconds = 1` the client `sweep` removed every enemy as stale; on resume they all came back at once.
- **Fix:** While paused `_tick` skips top-up, step, rebuild and separate, but still reads targets and sends the snapshot, so the client keeps seeing the same positions.
- **How to avoid:** A pause that freezes the simulation must not freeze the replication. Check it by counting enemy parts on the client across a pause (stays 300, positions unchanged), not by following parts that may be unparented.

## 10. A shared frame limited only the player who was moving

- **What happened:** In a 3-player Studio test a player ended 67 studs from the middle of a frame that allows 50. Two others had walked the other way and the middle moved away from the first.
- **Why:** The edge check asked only "is the mover inside the frame?". The camera follows the mean, so a move by one player can push another out. A 2-player party hides this, because both ends of the pair reach the limit together.
- **Fix:** `PartyCamera.range` gives the positions where nobody, mover or others, ends up outside. `tests/PartyCamera.spec` walks three players for 20000 steps and checks everyone each step.
- **How to avoid:** For a rule about the whole party, test the rule on every member after each move, with at least 3 players.

## 25. Enemies were pushed out through the nearest wall, so they piled on one or two sides

- **What happened:** In a run, enemies appeared in heaps along one edge or two, and a 60-enemy start plus 30 per tick refilled kills in bursts. A simulation of the old rule with the player in the middle put 191 of 200 enemies on the north and south edges (3 east, 6 west); with the player near a corner, all of them on two edges, 21 exactly on the clamp line.
- **Why:** `Arena.spawnOutside` took a point on a ring around the player and pushed it out through the nearest wall, so the ring was squashed onto that wall. A point already outside was clamped to the deepest row, which stacks them on one line.
- **Fix:** `Arena.edgeSpawn` picks a uniform spot round the whole edge (spec in `tests/Arena.spec`), `EnemyService:_spawnAt` retries up to 8 spots to keep `Config.Enemy.SpawnMinDistance` from the player, and `Config.Timeline.SpawnPerTick` is 4. The same simulation now gives about 25% of 200 on each of E/W and 30% on each of S/N, wherever the player stands, none closer than 20 studs.
- **How to avoid:** Test a placement rule by counting where 200 of them land for several player positions, not by checking one point. Any rule that moves a point to the nearest border or clamps it concentrates points there.
