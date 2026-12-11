# Forest map design

Date: 2026-12-11. Status: waiting for owner approval. Size: a project (new Shared module, three existing systems touched, one new Service).

## Intent

A run today happens on one flat grey plate, `Workspace.Ground`, 2048 x 2048 studs, with no edge. The player can walk a thousand studs in any direction, and nothing tells them they are somewhere. The owner wants the first real map: a green forest, a closed arena with open ground in the middle and trees around the edge, so a run feels like being trapped in a clearing (owner, 2026-12-11).

This is the first of several maps ([GAME_DESIGN.md](../../../GAME_DESIGN.md) already says each map has its own enemies and difficulty and unlocks in order). This design builds one map and the data shape that later maps reuse. It does not build map choice, map unlocking or per-map enemies.

## Goals

- A closed rectangular arena, about 3 times the camera's view in each direction (owner, 2026-12-11: "medium, about 3x the screen"). Proposal for the number: 300 x 210 studs, kept in one Config value.
- A forest look: green floor, a dense ring of trees at the edge, a few trees scattered inside as decoration.
- Trees do not block enemies (owner, 2026-12-11). Only the arena edge limits movement.
- Players cannot leave the arena. Enemies stay inside it too, including when they spawn.
- A player at the edge sees forest, not the grey plate or the void, beyond the tree ring (see Camera: the view reaches 99 studs past the player, so the edge needs scenery outside the ring).
- A second map later is a new data row and new tree art, not new systems.
- 200 enemies still run without lag (the peak in `Config.Timeline.PeakCount`).

## Non-goals

- Map choice in the lobby, sending the map through the teleport, and unlocking maps. There is one map, and the run uses it.
- Different enemies, bosses or difficulty per map.
- Obstacles that block enemies or players inside the arena, water, hazards.
- Real tree models from the voxel model generator. The first trees are built from boxes in code.
- Any change to the lobby.

## Anti-goals (a failure even if it technically works)

- Enemies spawn or walk outside the tree ring, so a player sees them appear out of the trees or never meet them.
- The camera shows the empty void or the old grey plate beyond the ring.
- The camera is stopped early at the edge, so a player at the wall is partly off screen.
- The tree parts cost frames when 200 enemies are on screen.
- A second map needs the first one's code to be rewritten.

## Constraints

- Server authoritative ([DEVELOPMENT.md](../../../DEVELOPMENT.md), Security): the server builds the map and decides where players and enemies may be. The client camera only follows.
- Enemies are plain data in `EnemySim`, not Models. The arena limit goes into that data, not into physics.
- Owner decision (2026-12-11): the party camera (`CameraController`), the shared frame and the camera lock are deleted. Players move freely inside the arena; the camera is Roblox's default until a new camera system is designed (a later project). The arena limit is now the only limit on players: the server clamps them in `PartyService:_keepInArena` (with `Config.Party.EdgeMargin` of tolerance) and a small client `ArenaController` stops the local character exactly at the limit.
- `Workspace` keeps whatever the place holds (`$ignoreUnknownInstances`), and Studio's default Baseplate stays under the repo's Ground (MISTAKE 12). The run must not trust that only `Ground` is there.
- Pure rules in `Shared` get a Lune spec ([DEVELOPMENT.md](../../../DEVELOPMENT.md), Testing); a Lune spec does not prove the Studio behaviour (MISTAKE 6), so a Studio playtest checks the claims below with numbers.
- Studio changes and playtests need the owner's OK first.

## Approaches considered

1. **Hand-built map in Studio, saved as `.rbxm` and cloned at run start.** Full control of the look. Fixed size, every new map is built by hand again, and every Studio edit needs the owner.
2. **Code places the pieces from a data row per map (chosen).** The server reads the map's row (size, floor colour, tree settings) and builds the floor, the tree ring and the scattered trees at run start. A later map is a new row plus new trees.
3. **Everything from boxes in code, with no model assets ever.** The least work now, but a worse look for good, and a different look later means changing code.

The owner chose 2, starting with trees made of boxes. Replacing the box tree with a generator model later changes only the tree builder.

## Design

### Data: `Config.Maps`

Following the weapons pattern, each map is a file `Config/Maps/<Id>.luau`, listed in `Config.Maps` in `Config/init.luau`. `Config.Run.Map = "Forest"` says which one a run uses (a single value now; the teleport will set it later). Forest holds:

- `HalfX`, `HalfZ`: the arena half sizes (proposal 150 and 105, centred on the origin).
- `Floor`: colour and material of the ground.
- `Outside`: colour of the ground beyond the band (proposal: a dark green, so the far edge of the view reads as deep forest).
- `Trees`: `BandDepth` (how many studs the tree band is thick, proposal 40), spacing in the band, how many scattered trees inside, a seed so the placement is the same every run, and the colours of trunk and leaves.
- `Margin`: how far inside the ring the limit sits, so characters and enemies stop in front of the trunks, not in them.

`Config.validate()` checks the map (sizes positive, a positive limit (`Half - Margin > 0`), a known `Config.Run.Map`).

### `Shared/Arena.luau` (pure, spec `tests/Arena.spec`)

Pure functions, written with the spec first:

- `Arena.edgeSpawn(limitX, limitZ, along, depth)`: where an enemy appears (owner, 2026-12-11: in the trees, outside what players can walk). `along` (0 to 1) is how far once round the edge, so a uniform `along` spreads enemies over the four sides by length; `depth` studs past the limit. It replaced `Arena.spawnOutside` (2026-12-11), which pushed a point near the player out through the nearest wall and piled enemies on one or two sides.
- `Arena.treePositions(map)`: the positions of the ring band (`Trees.BandDepth` studs thick, starting at the limit and going outward) and of the scattered trees inside, from the seed (positions only, no Instances), so the spec can check that no tree stands in the clearing or inside the limit except the scattered ones, that the band has no gap wider than a tree, and that the same seed gives the same result.

### Building the map: `MapService` (Run only)

A new Service in `Services/Run/`. At run start it removes `Workspace.Ground` (and any `Baseplate`) and builds, all under one folder `Workspace.Map`: a green floor part of the arena size plus the band, a larger floor of the `Outside` colour under everything (2048 x 2048, the size of the old plate, so no void shows past the band), and the trees from `Arena.treePositions`. Trees are anchored, `CanCollide = false` for the scattered ones; the ring's trees are also non-colliding, since the limit is by clamp, not physics. It builds before the run starts and the run waits for it, the way the run already waits for the loadout (MISTAKE 23: check the log order in Studio).

The tree is a small function: a trunk box and two or three stacked leaf boxes, slightly varied by the seed. One function, easy to replace.

### Limiting players

`CameraController` is deleted, with the frame stop it carried. `ArenaController` (client, Run) clamps the local character to `Half - Margin` on each axis every frame. `PartyService:_keepInArena` clamps every character on the server to the same limit plus `Config.Party.EdgeMargin`, so a lagging client is never pulled back and a cheating one cannot leave. A player at the wall slides along it. `PartyCamera.range`, `PartyCamera.stop` and the `FrameHalf*` config go with the frame; `PartyCamera.center` stays, and so do `CameraLock` and `Config.Camera`, unused until the new camera system.

### Limiting enemies

- `EnemyService:_spawnAt` places the spawn point with `Arena.edgeSpawn`, `Config.Enemy.SpawnDepthMin` to `SpawnDepthMax` (2 to 10) studs past the limit players stop at. Enemies then walk in through the trees. `EnemySim.clamp` holds them within `SpawnDepthMax` past that limit, not at the limit, so a new enemy is not pulled onto the wall before it has walked in.
- `EnemySim.clamp(sim, halfX, halfZ)` (new, pure, in `tests/EnemySim.spec`) pulls every enemy inside the limit. `EnemyService._tick` calls it after `SpatialGrid.separate`, the last thing that moves enemies in a tick, so walking, knockback, carry and separation can never leave anyone outside. Positions change only in `EnemySim.step`, `SpatialGrid.separate` and `EnemySim.spawn`; the builder re-checks this list.
- Enemy projectiles are not limited; they may fly out and vanish by their existing range.

### Camera

There is none of ours. Measured before it was deleted (`Config.Camera` height 49, back 34, 70 degree vertical field of view, 16:9), the old camera showed a trapezoid of ground: 100 wide 34 studs behind the target and 290 wide 99 studs in front of it. The tree band (`BandDepth` 40) and the dark outside floor were sized to hide the edge from that view. The new camera system will have its own view, so the band depth is judged again then. The part count of the band is `BandDepth` times the perimeter divided by the tree spacing; it is one Config number.

## Verification

- `lune run tests/Arena.spec` passes: edgeSpawn, treePositions as listed above.
- Studio, one Play with `StudioMode = Run` (owner's OK first): the console shows the map built before `run started`; a solo character walks into each of the four edges and stops inside the limit; a screen capture at each edge and corner shows no void and no grey plate, only trees and dark forest floor; with 200 enemies, none is found outside the limit over the run's first minutes; FPS at 200 enemies measured against the same count on the old plate (own Play, frame counter only, MISTAKE 5).
- Co-op: a 3-player Studio test with players at an edge (the shared frame rule and the arena together; see MISTAKE 10).

## Left to the builder

- Tree look: sizes, number of leaf boxes, colours that read as forest from the game camera (judge on screen, not by RGB; MISTAKE 13 and 22).
- Ring thickness, spacing, number of scattered trees, floor colour and material.
- `BandDepth`, tree spacing and the `Outside` colour, chosen from screen captures at the wall and the FPS at 200 enemies.
- Whether trees may be merged or unioned to cut the part count, if the FPS check asks for it.

## Calls made without the owner (proposals)

- Arena 300 x 210 studs: 3 times the 100 x 70 player frame in each direction, and about 2.4 times the ground area the camera shows. If the owner means 3 times the visible ground in each direction, it is about 600 x 400.
- Limit by clamp, not by invisible physical walls: no tunnelling, one mechanism for frame and arena, fewer instances.
- Scattered inside trees are decoration only; no gameplay effect.
- `Config.Run.Map = "Forest"` stands in for map choice until the teleport carries it.
- Enemy projectiles are not clamped.
