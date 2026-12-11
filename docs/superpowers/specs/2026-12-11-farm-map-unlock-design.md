# Farm map and map unlock (design)

Date: 2026-12-11. Status: approved by the owner on 2026-12-11; plan in `docs/superpowers/plans/2026-12-11-farm-map-unlock.md`.

## Intent

The game has one map (Forest). The owner wants a second map, Farm, and the rule from GAME_DESIGN.md that maps open one at a time: surviving 20 minutes on a map unlocks the next. This first version covers a player who runs alone; parties come later.

## Goals

- Farm is playable as a map: same arena size as Forest (300 x 210, players walk 292 x 202), built from the owner's `Farm.luau` (fence on the walkable edge, hay-bale wall, cornfield rows, barn and silo on the north side).
- A solo run that reaches 20:00 with the player alive unlocks Farm for that player. The unlock is saved with the player's data.
- The Maps window shows Farm as locked, with the reason, until it is unlocked. The server refuses a map the player has not unlocked.
- The next map after Farm is added with data only (a row in `Config.Maps` and a builder), no new rule code.

## Non-goals

- No new enemies: Farm uses the Forest enemy set (owner, 2026-12-11). Per-map enemies and difficulty come later.
- A party run does not unlock anything yet, and nothing is checked for a friend of the host (owner, 2026-12-11: solo first). The host's pick of a map a friend has not unlocked, and "a friend who survives 20 minutes unlocks it for themselves", are left for later.
- No toast or sound when the unlock happens, no best-time display, no map thumbnails.

## Anti-goals

- The client decides what is unlocked. It only shows state; the server checks the pick and writes the unlock.
- An unlock lost because the player left the run server before the data was saved.
- Farm's floor at another height than Forest's (the game assumes the arena floor top is at y = 0, see `ForestArena`).

## Constraints

- Server authoritative: unlock data is written by the run server, read by the lobby; every client call that carries a map id is checked against the saved data.
- OwlKnit and OwlData with ProfileStore; `PlayerDataService` (Common, both modes) already loads and releases the profile.
- `Farm.luau` uses `math.randomseed`, which would make the whole server's random numbers repeat: use `Random.new(seed)`, as `ForestArena` does.
- Parts: Farm must not cost more FPS than Forest at the peak of 150 enemies (measure, it has props of many sizes).

## Approaches considered

Building the maps: (a) one builder module per map, the map's data names it, `MapService` calls `build(map, parent)` (chosen); (b) one data-driven builder for every map. (b) does not fit: Farm has a barn, a silo and tilted roof slabs that are code, not a table.

Saving the unlock: (1) a set of unlocked map ids in the profile, the rule in `Config.Maps.<Id>.Unlock` (chosen by the owner); (2) the best time survived per map, the unlock worked out from it. (2) survives a change of the rule without touching saved data but is more data and code than the first version needs.

## Design

**Data.** `Config/Maps/Farm.luau`: `Name`, `Builder = "FarmArena"`, `HalfX`, `HalfZ`, `Margin`, `BandDepth`, `Seed`, `Lighting` (a warm afternoon, proposal), and `Unlock = { After = "Forest", Seconds = 1200 }`. `Forest.luau` gains `Builder = "ForestArena"`; it has no `Unlock`, so it is always open. `Config.validate` checks that `Builder` is a module of `Shared`, that `Unlock.After` is a map, and that no map is its own ancestor. The tree fields `Config.validate` asks for today (`Trees.Spacing`) are only checked on a map that has `Trees`.

**Builders.** `Shared/ForestArena.luau` changes its call to `build(map, parent)` (it reads `HalfX`, `HalfZ`, `Margin`, `Trees.BandDepth`, `Trees.Seed` from the map). `Shared/FarmArena.luau` is `Farm.luau` with the same three fixes as the forest: the arena floor top at y = 0 (band at -0.25, outside at -0.5; fence posts, bales, corn stand on them), `Random.new(seed)` through `layout(cfg, random)` so a Lune spec can run it, and no second `SpawnLocation`. `MapService` picks the builder with `require(Shared[map.Builder])`. Lighting: `MapLight.apply(map.Lighting)` as now.

**Rules.** `Shared/MapUnlock.luau` (pure, spec `tests/MapUnlock.spec`): `isUnlocked(saved, id, maps)` (a map with no `Unlock` is always open, else `saved[id] == true`), `resolve(saved, picked, maps, default)` (the picked map when it exists and is unlocked, else `default`), `nextAfter(id, maps)` (ids of the maps whose `Unlock.After` is `id` and the seconds needed).

**Saving.** The profile gets `Maps = {}` (set of unlocked ids). `PlayerDataService` publishes it as a Client property `Unlocked` (sorted list, like `Owned`) and gets a server method `Unlocked(plr)` and `Unlock(plr, id)`. Studio only: the Workspace attribute `StudioUnlock` (a map id) unlocks it, like `StudioGrant` does for kits.

**Granting.** `RunDirectorService` remembers at the start whether the run has one player. While running, once `Elapsed()` reaches the `Seconds` of a map whose `Unlock.After` is the run's map, and the run is solo and its player is alive (not Down), it calls `PlayerDataService:Unlock(plr, id)` once. It is saved at that moment, not at the end of the run.

**Checking.** `LobbyService:Play` and `:Start` resolve the sent map id with `MapUnlock.resolve` against the caller's saved data (the host's for a pad), so a locked map becomes `Config.Run.Map`.

**Showing.** `MapController` lists every map in `Config.Maps`, ordered by unlock chain (Forest, then Farm). A locked row has no Select button and reads "Locked: survive 20:00 on Forest". The "More maps soon" row stays below the last map.

**Docs.** DEVELOPMENT.md (Maps paragraph, StudioUnlock) and GAME_DESIGN.md (Farm, the solo-only unlock) are updated; `docs/superpowers/specs/2026-12-11-forest-map-design.md` stays as the Forest record.

## Left to the builder

- The look of Farm's Lighting values; the exact Farm floor colours (taken from `Farm.luau`).
- The wording of the locked row.
- How `PlayerDataService:Unlock` writes (`profile:Set("Maps." .. id, true)`, as `StudioGrant` does for kits).

## Checks

- `lune run tests/MapUnlock.spec`, `tests/FarmArena.spec` (no prop inside the walkable area or the spawn strip, all inside the ground, same seed same farm), `tests/ForestArena.spec`.
- Studio Play: Farm builds with no error, the character stands at y = 3, enemies stand on the floor at y = 0 height, the FPS at 150 enemies is not worse than Forest's; the Maps window shows Farm locked, and unlocked after `StudioUnlock`; with the Run default set to Farm in a test, 20:00 solo writes the unlock (the console line and the next lobby window show it).
