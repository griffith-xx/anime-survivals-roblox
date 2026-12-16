# Lobby map: a voxel shrine courtyard

Date: 2026-12-16. From the owner's reference image (a blocky Japanese lobby). Replaces the shrine courtyard of [2026-12-14-lobby-shrine-design.md](2026-12-14-lobby-shrine-design.md).

## Intent

The lobby keeps its job (party pads, then a run) and gets the look of the reference: bright, blocky, studded, with a round plaza, a big torii and a portal.

## Design

- Module `Shared/LobbyVoxel` (spec `tests/LobbyVoxel.spec`), built by `LobbyService:OwlInit` as `Workspace.LobbyMap`. It removes the grey `Ground` and moves the place's `SpawnLocation` onto the plaza. `layout()` is plain maths; `build()` lowers everything by `LIFT` = 1 because the floor is at y = 0 in the game.
- Walkable yard 128 x 144, closed by invisible walls on its edge. A cream wall with a dark stepped tile roof stands outside them. Behind it: a loose ring of sakura (about 22), voxel hills, cube clouds.
- Open middle: a round plaza (radius 27) with a glowing cyan ring; the spawn is its centre, facing north. Nothing solid and tall stands on the plaza, the spawn, the path to the pads or a pad (`LobbyVoxel.check`).
- North of the plaza: a path with two chevrons, a paved terrace under `Config.Lobby.Pads` (the pads are drawn by `LobbyService`, not by the map), then a path to the big red torii with a purple portal.
- West: two stalls facing the plaza, green roof (weapons) and yellow roof (a pink pixel heart on a book). East: a leaderboard. (The reference's three training dummies on a glowing ring were built and removed on 2026-12-16 at the owner's word; do not add them back.)
- Sakura stand on four raised grass beds and beside the paths; low flowers, grass and stones are walked through and ignored by raycasts. Stone lanterns (12), red and white fences.
- Grass and the sakura tops use the Studs surface (the reference is studded).
- Lighting is unchanged (`Config.Lobby.Lighting`, bright daylight).

## Stand-ins (no game code behind them)

The stalls, the leaderboard board and the portal are scenery. A stall or the board can later become a click or a prompt that opens an existing window (Crests, Upgrades). The portal is flat neon discs: a particle swirl would replace them.

## Not checked yet

Never run in Studio when this was written (no Studio session). Look at it in Play: the Studs surface, the portal, the heights at the pads (a pad is 0 .. 0.4, the terrace tiles 0 .. 0.3), and `Workspace.WhipTestPlate` (x = 60, z = 40, Studio only, see DEVELOPMENT.md), which now lies inside the yard next to the dummies: move it or delete it.

The sandbox that made the layout, with its preview renderer and pictures, is `D:\CLAUDE\roblox-map-builder\builds\lobby_voxel`. The module in this repo is the one that ships; they differ in how they get their random numbers and pads.
