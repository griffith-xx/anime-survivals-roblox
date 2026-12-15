# Adding a map

A map is one row in `Config.Maps` plus a module that builds it. Everything else (the picker card, the unlock chain, the
Gold multiplier, saving the unlock, the enemy power) reads that row, so there is nothing else to register. Done for
Ninja on 2026-12-15; use `Config/Maps/Ninja.luau` and `Shared/NinjaArena.luau` as the newest example.

## Steps

1. **The builder: `src/ReplicatedStorage/Shared/<Name>Arena.luau`.** It exports
   - `layout(cfg, random) -> items`: plain maths, no Roblox types, so a Lune spec can run it. `random()` gives 0 up to
     (not including) 1; never call `math.random` or `math.randomseed` (the same seed must give the same map).
   - `build(map, parent) -> (Folder, number)`: makes a Folder named `Map` under `parent` and returns it and the number of
     props. `map` is the row of `Config.Maps`. Use `Random.new(map.Seed)` for `random`.
   - If the owner gives a ready file (like `Ninja.luau`, dropped at the repo root), convert it: rename the module, take the
     numbers from the config row, swap its random for `random`, and add `build`. Afterwards move the original out of the
     repo (Ninja's is in `D:\Github\Roblox\owner-sources\`) so the root stays clean; do not delete it.
2. **Heights.** The arena floor top must be at y = 0 (enemies, gems and graves assume it). If the file puts it elsewhere,
   keep its numbers and lower everything in `build` (`LIFT` in `NinjaArena`). No two tops on one plane, and the floor,
   the ground round it and the outside plate must be solid (MISTAKE.md 24). Keep a 10 stud strip beyond the walkable edge
   empty: enemies appear there (MISTAKE.md 25).
3. **The row: `src/ReplicatedStorage/Shared/Config/Maps/<Id>.luau`.** Copy `Ninja.luau` or `Farm.luau`. Fields:
   `Name`, `Builder` (the module name in `Shared`), `Enemies` (model names in `Assets/Enemies`; see
   [ADD_ENEMY.md](ADD_ENEMY.md)), `Power` (at least 1, 1 is normal), `GoldMultiplier` (at least `Power`), `Music`, `HalfX`, `HalfZ`,
   `Margin`, `BandDepth`, `Seed`, `Unlock = { After = "<map id>", Seconds = n }` (leave it out for an open map) and
   `Lighting`. `Config` checks `Power` and `GoldMultiplier` at start, and `MapUnlock.validate` checks the chain.
4. **Register it** in `Config/init.luau`: `Config.Maps = { ..., <Id> = require(script.Maps.<Id>) }`.
5. **The picture in the Maps window:** add an entry to `PREVIEW` in `Controllers/Lobby/MapController.luau` (`sky`, `ground`,
   `art`) and, for a new `art` word, a branch in `picture()` that paints it. A screenshot upload can replace it later
   (record the id in `scripts/ASSETS.md`).
6. **A spec: `tests/<Name>Arena.spec.luau`.** Copy `NinjaArena.spec` or `FarmArena.spec`. Put the numbers in the spec; do
   not require the `Config/Maps` file there, it uses `Color3` and Lune cannot load it. Check there is enough, nothing in the
   arena or the spawn strip, nothing outside the ground, and the same seed gives the same map.
7. **The docs:** one bullet under Maps in `GAME_DESIGN.md` (look, numbers that are proposals, what is a stand-in).

## Checks

```sh
stylua src tests
selene src
lune run tests/<Name>Arena.spec      # then every tests/*.spec
```

Then in Studio (ask the user first, see DEVELOPMENT.md Testing):

- To play the map in a run, set `Config.Run.Map` to its id in `Config/init.luau` for the test, with the Workspace attribute
  `StudioMode` on `Run` (do not change `StudioMode` yourself). Never commit that change. The lobby pick travels with the
  teleport, but teleports are not testable while `StudioMode` is set.
- To see it in the lobby picker as open, set the Workspace attribute `StudioUnlock` to its id.
- Read the console after Play: `[MapService] map <Name> built props=... parts=...`.
- Measure the FPS with 150 enemies (`Config.Timeline.PeakCount`). The prop count matters: Forest has about 240, Farm 2300,
  Ninja 5500 (MISTAKE.md 15). If it is slow, cut props before anything else.

## Things that bit before

- A new enemy model is drawn from its biggest boxes only (`Enemies.ModelBoxes`): look at it in game next to the full
  model before calling it wired (MISTAKE.md 32).
- Studio's default `Baseplate` is removed by `MapService`; do not build a floor into the place itself (MISTAKE.md 12).
- Enemies, kits and the look are original and only inspired by anime (GAME_DESIGN.md); check an uploaded picture's
  silhouette before uploading (MISTAKE.md 31).
