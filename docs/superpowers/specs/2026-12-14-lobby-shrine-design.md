# Lobby map: a shrine courtyard in the forest

Date: 2026-12-14. Approved by the owner (option A).

**Superseded 2026-12-16** by [the voxel lobby](2026-12-16-lobby-voxel-design.md): `Shared/LobbyShrine` and its spec are deleted. Kept as history.

## Intent

The lobby is the first thing a player sees. It replaces the grey studded plate with a place that reads as an anime game.

## Approaches

1. **Shrine courtyard in the forest** (chosen): torii over the party pads, stone path, lanterns, sakura. Clearest identity, more new parts.
2. Warrior camp: campfire and tents. Less new work, weaker identity.
3. Sky island: unrelated to the run maps and needs fall handling.

## Design

- Courtyard 112 x 104 studs; players can walk on to the shrine wall (about 183 x 175), closed by invisible walls there. No inner fence (owner).
- Open surroundings: no forest backdrop (owner, after the first preview). Sakura scattered at random inside the courtyard and outside the fence.
- A white, tile-roofed shrine wall at the edge of the ground stops the view running out (owner).
- Party pads stay where `Config.Lobby.Pads` puts them, each under a torii. No change to party or teleport code.
- The spawn plate is moved to face the pads and hidden.
- Low decoration (grass, petals, stones) is walked through and ignored by raycasts. Lantern posts and sakura trunks are solid.
- Built by `Shared/LobbyShrine` from `LobbyService`, so it exists only on lobby servers. It removes the grey `Ground` there.

## Not included

Shops, NPCs, new screens, music, a lighting change.
