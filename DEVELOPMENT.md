# Developing AnimeSurvivals

Roblox game. Code synced with [Rojo](https://rojo.space). Framework: [OwlKnit](https://github.com/avadakedavra6/owlknit) 1.1.2 (Knit-style): Services on the server, Controllers on the client.

Game design (genre, run loop, look, targets): [GAME_DESIGN.md](GAME_DESIGN.md).

## Setup

Tool versions are pinned in `rokit.toml` (rojo, wally, lune, selene, StyLua).

```sh
rokit install   # install pinned tools
wally install   # fetch OwlKnit into Packages/
rojo serve      # then Connect from Studio's Rojo plugin
selene src      # lint
stylua src      # format
lune run tests/<name>.spec   # run one Shared spec (see Testing)
```

The user runs `rojo serve` themselves. Claude never starts it.

Register the Roblox Studio MCP server once per machine, in Git Bash:

```sh
MSYS_NO_PATHCONV=1 claude mcp add Roblox_Studio -- cmd.exe /c 'cd /d %LOCALAPPDATA%\Roblox && .\mcp.bat'
```

## Layout

DataModel mapping lives in `default.project.json`.

```
src/
  Server/
    ServerScriptService/
    ServerStorage/
  Client/
    StarterGui/
    StarterPlayerScripts/
    StarterCharacterScripts/
  ReplicatedStorage/
    Shared/                code used by both sides
    Assets/                models, animations, effects, maps (Studio-added children are kept: $ignoreUnknownInstances)
  Workspace/
Packages/                  wally install output
ui/                        screen specs (*.json), theme.json, icons/ (icon source PNGs)
scripts/                   upload_asset.py (Open Cloud upload), ASSETS.md (every uploaded asset id)
tests/                     Lune specs for pure modules in Shared
```

`ReplicatedStorage.OwlKnit` points at `Packages/_Index/avadakedavra6_owlknit@1.1.2/owlknit/src`. When the version in `wally.toml` changes, update that path in `default.project.json` too.

## Adding code

- New Service: a ModuleScript in `src/Server/ServerScriptService/Services/Run/` or `Services/Lobby/`.
- New Controller: a ModuleScript in `src/Client/StarterPlayerScripts/Controllers/Run/` or `Controllers/Lobby/`.
- Each Main loads only the folder of the server's mode (`Shared/Mode`); no registration step.
- In Studio, Play starts the lobby, and Start on a pad teleports into a run in a new test server.
- The Workspace attribute `StudioMode` (`Run` or `Lobby`, read in Studio only) forces every test server, including the one a teleport opens. Set it to `Run` to start straight in a run; remove it to test teleports.
- **Current default (owner, 2026-12-08):** `StudioMode` stays `Run`. Do not remove it, also not after a playtest, until the owner says so. While it is set, teleports from the lobby cannot be tested.
- Patterns for Services, Controllers, Signals, Properties, Middleware, OwlData: `.claude/skills/owlknit/SKILL.md`.
- Player data: OwlData with `Backend = "ProfileStore"`.
- `Services/Common/` is loaded in both modes (`Main.server` adds it next to the mode's folder). `PlayerDataService` there loads and releases each player's profile (store `Config.Data.StoreName`, `PlayerData_dev` until the owner says to go live) and lets the lobby equip a kit.
- Kits: `Config/Kits.luau` (one row per kit: weapon, items held from the start, stat bonus); the pure rules are `Shared/Kit.luau` (spec `tests/Kit.spec`). A run starts from the equipped kit, there is no `Config.Loadout.Start`: to test a weapon or an item at the start, change a row of `Config.Kits` (test value, never commit it). `LoadoutService` makes a player's loadout when their data has loaded, and the run does not start before that.
- Studio only: the Workspace attribute `StudioGrant` (a kit id) adds that kit to the player's data, so equipping can be tried. Studio has data store API access off, so data lives for one Play session; to test saving across sessions turn on Game Settings, Security, Enable Studio Access to API Services.

### Enemy models and animation

Minions and bosses are built and animated in different ways. Both are drawn on the client only, by `EnemyRenderController`. They play a `Walk` clip, the shooter also an `Attack` clip, and a paused run stops them.

| | Minions | Bosses |
|---|---|---|
| Folder | `Assets/Enemies/Minions/<Name>/` | `Assets/Enemies/Bosses/<Name>/` |
| Files | `<Name>Data.luau`, `<Name>Clips.luau` | `<Name>.rbxm`, `<Name>Clips.luau` |
| Model | built from boxes by `Shared/ModelBuild` | MeshParts held by `Motor6D` |
| Animation | `Shared/ModelAnimator` | `Shared/BossAnimator` |
| Config | `Config.Enemy.Looks`, `ModelScale`, `ModelBoxes`; shooter: `ShooterLook`, `ShooterBoxes`, `ShooterWholeBones` | `Config.Enemy.BossLook`, `BossScale` |

- **New boss:** the model generator (`D:\CLAUDE\lihfolk-stud-voxel`) writes `<Name>_rig_srgb.glb` with every build. Use that file, not `<Name>_rig.glb` (it stores linear vertex colours and Studio shows them as they are, so the model comes out dark). In Studio use Import 3D on it (unit Stud, keep the pieces separate), then Save to File as `<Name>.rbxm` into the boss folder and delete the imported copy from Workspace. A `.obj` has no rig and Rojo does not sync it.
- **Boss animation:** a generated boss `<Name>Clips.luau` also has `Clips.Play(model, "Walk", speed)`, which returns `stop()`. It drives `Bone` objects. The Importer turns a rig with one piece per bone into `Motor6D` joints without those Bones, so the game does not call it. Use `BossAnimator.new(model, Clips.Walk, scale)` and call `:Step(dt)` each frame.
- A piece named `<bone>_glow<n>` is made Neon and moved onto `<bone>`, because the Importer hangs it on the root.

### Weapons

- `Shared/Config` is a folder (`Config/init.luau`), still required as `ReplicatedStorage.Shared.Config`. Each weapon is its own file, `Config/Weapons/<Id>.luau`, that returns its numbers and is listed in `Config.Weapons` in `init.luau`; the items are `Config/Items.luau`. The look of a weapon is its `Fx` table and its sound its `Sound` table (`Id`, `PitchSpread`, `Volume`, `Gap`), in the same file. To add a weapon: a file in `Config/Weapons/`, a line in `Config.Weapons`, and, to offer it on level-up, its id in `Config.Unlocked.Weapons`. On the client, `WeaponFxController` draws a weapon through its entry in the `DRAW` table (a weapon with none gets placeholder neon lines) and makes its sound from `Sound`. `Config.validate()` runs when the server starts and stops it on a typo in the weapons, items, `Unlocked` or `Evolutions` tables; `Main.server` also runs `Kit.validate` on `Config.Kits`.
- Maps (owner, 2026-12-11): a map is a file in `Config/Maps/<Id>.luau`, listed in `Config.Maps`; `Config.Run.Map` is the default. The lobby's `MapController` (Maps tile, slot 3) keeps the pick in the LocalPlayer attribute `Config.Lobby.MapAttribute`; `LobbyController` sends it with `Play` and `Start`, `LobbyService` checks it with `Config.pickMap` and puts it in the teleport data (`map`), and `Main.server` of the run sets `Config.Run.Map` from it (a live run server waits for its first player; a Studio server with `StudioMode` keeps the default) and the attribute `Map` on ReplicatedStorage, which `ArenaController` reads. `MapService` (Run only) builds it when the server starts: it removes the lobby's `Ground` and any `Baseplate`, and calls `build(map, workspace)` of the module of `Shared` that the map names in `Builder` (`ForestArena`, `FarmArena`; each has a pure `layout` with a spec in `tests/`, and puts the arena floor top at y = 0, as enemy, gem and coffin heights assume) to make `Workspace.Map`. `Arena.treePositions` and the `Floor`, `Outside`, `Trees.Spacing/Scatter/ClearRadius/Trunk/Leaves` fields of `Config/Maps/Forest.luau` are no longer read by `MapService`. Unlock (owner, 2026-12-11, solo runs only): a map row with `Unlock = { After = <map id>, Seconds }` is locked until the profile's `Maps` (set of ids, `PlayerDataService`) has it; `RunDirectorService` saves it when a run that began with one player reaches `Seconds` with the player alive, `LobbyService` turns a pick that is locked into `Config.Run.Map` (`Shared/MapUnlock`, spec `tests/MapUnlock.spec`) and the Maps window shows locked rows from the `Unlocked` property. Studio only: the Workspace attribute `StudioUnlock` (a map id) unlocks it for the player, like `StudioGrant` for kits, and `StudioMap` (a map id) is the map a server forced to Run by `StudioMode` plays (else `Config.Run.Map`). Design: `docs/superpowers/specs/2026-12-11-farm-map-unlock-design.md`. Players are held in the arena by `ArenaController` (client) and `PartyService:_keepInArena` (server, `Config.Party.EdgeMargin` more); enemies appear in the trees past that limit, a uniform spot round the whole edge (`Arena.edgeSpawn`, `Config.Enemy.SpawnDepthMin/Max`; never closer than `SpawnMinDistance` to the player, `BossSpawnMinDistance` for a boss; at most `Config.Timeline.SpawnPerTick` per tick) and are kept within `SpawnDepthMax` past it by `EnemySim.clamp` after the separation. There is no game camera: the party camera was deleted and the new camera system is not designed yet, so a run uses Roblox's default camera.
- A weapon is a file in `Config/Weapons/`. With `Arc` it hits every enemy in an arc; with `Radius` (and `Range = 0`) every enemy in a circle around the player; otherwise the nearest `Targets` enemies.
- Model: `Assets/Weapons/<Name>/<Name>.rbxm`. The Katana is one MeshPart with the tip on +Y, the flat facing Z and the edge on +X. `WeaponFxController` draws it through `DRAW.Katana`, so a second weapon with `Arc` needs its own entry in `DRAW` (without one it gets placeholder neon lines).
- The Pistol (no `Arc`) is one MeshPart too, `Assets/Weapons/Pistol/Pistol.rbxm`. `WeaponFxController` draws it floating at the player's right, turned toward the last target, with `GUN_FIX` mapping the mesh (barrel on +Y, grip toward +X) to the forward direction. Each shot is a bullet that only looks like it flies; the hit is already done on the server. The pistol has a `Splash` radius: everyone within it of the target is hurt too, and the Reach item scales it (`WeaponService.Fired` sends the radius, and the bullet is drawn wider by it). `WeaponService.Fired` sends `(flat, swing, weaponId, area, again)`: the weapon id lets the client tell weapons without an arc apart, `area` is the splash or pulse radius, and `again` is true for a later round of a pulse.
- Blue (`Radius`, `Knockback`, `Rounds`, `RoundGap`) is a pulse around the player. The server hits everything in `Radius` (`EnemyService:HitCircle`) and slides every non-boss enemy in it away by `Knockback` studs over `Config.Knockback.Seconds` (`EnemySim.knockAway`; the push is stored in `kvx/kvz/kbs` and fades to 0). It does this `Rounds` times, `RoundGap` seconds apart, from where the player stands then (`WeaponService._again`, skipped while the run is paused or the player is down), so enemies are held off while the orbs turn. Bosses take the damage but are not pushed. A paused run skips `EnemySim.step`, so a slide freezes with it. The look is `Config.Weapons.Blue.Fx.Count` orbs, each a copy of the part in `Assets/Weapons/Blue/BlueVFX.rbxm` (an invisible part with attachments, `ParticleEmitter`s and a `PointLight`, made in Studio, resized by `Config.Weapons.Blue.Fx.Scale`, with a ribbon `Trail` made in code from `Config.Weapons.Blue.Fx.Trail`), turning around the player at the edge of the radius (`WeaponFxController._pulse`, `_spin`); `Fired` sends `true` as its last argument for a later round, so the client draws the orbs and plays the sound only for the first. It is a look only: an orb does not hit what it passes. `Fired` sends `Splash or Radius` as its area argument.
- Red (`Range` as length, `Width`) is a bolt along the way the character faces. It fires on every cooldown, even with nothing in the lane (the server sends `Fired` with no hits, and the cooldown still runs; the other weapons fire only when they hit). The server reads the flat look vector of the root part and hits everyone in that lane (`EnemyService:HitLane`, `EnemySim.addInLane`) and carries the non-bosses along the shot to the end of the lane (`EnemySim.carryAlong`, in the time the bolt takes to fly it, `Range / Config.Weapons.Red.Fx.Speed`, so they arrive with it); bosses take the damage only. The Reach item lengthens and widens the lane (`Loadout.weaponStats` returns `Width`). The look is one orb, a copy of the part in `Assets/Weapons/Red/RedVFX.rbxm` (`newOrb`; `Config.Weapons.Red.Fx` sets `Speed`, `Scale` and the `Trail`), flying from the player to the end of the lane (`WeaponFxController._bolt`, `_fly`); `Fired` sends `{ dx, dz, length }` in the swing slot and the client routes on the weapon id before it looks at `swing`. A look only. The owner hears `Config.Weapons.Red.Sound` once per bolt, at a slightly random pitch.
- Evolution: `Config.Evolutions` lists recipes (`{ To, Weapons = {a, b} }` or `{ To, Weapon, Item }`). `Shared/Evolution` (`ready`, `apply`; spec `tests/Evolution.spec`) decides and applies them. `Evolution.usedUp` gives the weapons of every recipe whose `To` is held; `LevelUpService` leaves those out of the weapon pool, so Blue and Red are never offered once Purple is held, evolved into or started with (their slots stay free). `ChestService._openChest` checks `Evolution.ready` first, calls `LoadoutService:Evolve`, and rolls one result fewer; `Opened` sends the evolved id as its last argument and `ChestController` draws the purple first line.
- Purple (`Charge`, `Radius`, no `Range`, `MaxLevel = 1`, so never offered or upgraded; not in `Config.Unlocked.Weapons`) is a delayed circle blast. `WeaponService._fire` sees `Charge`, calls `_charge` (fires the `Charge` signal `(userId, seconds)` and sets the cooldown) and `_blast` runs after `Charge` seconds: it waits while the run is paused, drops the blast if the player is gone or down, hits everyone in `Radius` (`EnemyService:HitCircle`) and sends `Fired` with the weapon id, even with no hits. On the client `WeaponFxController._charge` makes a Blue and a Red orb above the head that meet (`_wind`) and become a Purple orb (a copy of `Assets/Weapons/Purple/PurpleVFX.rbxm`, held in a Model so `ScaleTo` can grow it), and `_boom`/`_grow` grow it to `Radius / Config.Weapons.Purple.Fx.OrbReach` on the blast. `Purple.rbxm` in the same folder is an unused mesh. A look only. The owner hears `Config.Weapons.Purple.Sound` once per blast and the whole screen flashes purple for everyone (`_flash`).
- Dev chat command (owner, 2026-12-10): in a run, `/give <weapon or item> [level]` (for example `/give Purple`, `/give Reach 8`; no level means the maximum) puts it in the caller's loadout. `DevController` reads the chat command, `DevService` decides on the server: only the owner passes (the Roblox login is the proof of who the player is, there is no extra password), anyone else gets no reply. The owner's UserId is `Owner` in `src/Server/ServerStorage/Config/Dev.luau`, a server-only file so an exploiter cannot read it. Pure rules and spec: `Shared/Dev.luau`, `tests/Dev.spec`. It works in a live game too, so that UserId is the only gate; protect the Roblox account with 2-Step Verification.
- Studio-only debug camera (`DebugCameraController`): T on or off, right-button drag or arrow keys to orbit, wheel to zoom, G to look at the player or a weapon model.
  - **Before the real release (owner, 2026-12-10, not done yet):** delete `DebugCameraController`, or move it to another key, or put it behind an admin/dev system so that only the owner can use it in production.
- Icon: `ui/icons/weapons/<Name>_icon.png`. Rojo does not sync a `.png`: upload it as `Image` with `scripts/upload_asset.py` and put the id in the weapon's `Icon`.

### UI

Build every new screen, window, HUD piece or prize animation with the `stud-ui` skill (`.claude/skills/stud-ui/SKILL.md`). Load it before starting UI work.

- The kit is `Shared/KitUI`, `Shared/KitSkins` and `Shared/ChestBox`; the skill's art is in `.claude/skills/stud-ui/assets/`.
- Write the UI as a Controller (see "Adding code"), not as the skill's `StudUI` LocalScript in `StarterPlayerScripts` or its `example_StudDemo`. Use the demo only as a reference for how to call the kit.
- The kit is client-only and only shows state. Money, prices, spins and prize rolls are decided by the server (see Security); a client number is never the truth.
- Upload the kit's PNGs with `scripts/upload_asset.py` (each at most 1024 x 1024), record the ids in `scripts/ASSETS.md`, and put the ids in the Controller. Do not use the skill's local preview folder (`KitPreview_TEMP`) for the game.
- Studio changes and playtests still need the user's OK first (see Testing). Ignore the skill's rules about Google Drive.

### Uploaded assets

Record every asset uploaded to Roblox in [scripts/ASSETS.md](scripts/ASSETS.md).

### Luau

- Use `--!strict` only in files that are pure Luau and do not use OwlKnit. OwlKnit ships no type declarations, so strict mode does not work in files that require it.

### Testing

Test through Roblox Studio MCP or a Luau script.

- Pure modules in `Shared` (rules, stats, math) have a Lune spec in `tests/<Name>.spec.luau`, written with `assert`. Run it with `lune run tests/<Name>.spec`. Add or update the spec when such a module's rules change.
- Test with 150 enemies at most, the peak in `Config.Timeline.PeakCount` (owner, 2026-12-11; it was 200 from 2026-12-08). Performance checks use that count.
- Reading logs through MCP (`get_console_output`) is allowed without asking.
- Ask the user first, saying which one is needed, before adding or changing anything in Studio through MCP, and before starting a playtest with Play.

#### Driving a playtest through MCP

- Press real input first: `user_mouse_input` and `user_keyboard_input` (Client) work.
- When timing matters, send the whole sequence with its waits in one call: separate calls are seconds apart.
- `execute_luau` cannot get a Service or Controller (`Owl.GetService` says it does not exist). It can require pure modules in `Shared`.
- For what input cannot reach, call the remotes from a Client script: `ReplicatedStorage.OwlKnit.Comm.<Service>`, folders `Owl_RF` (Client methods), `Owl_RE` (Signals) and `Owl_RP` (Properties). Each remote is named by `OwlShared.HashName` of the method or signal name.
- `screen_capture` shows ScreenGuis and particles but not BillboardGuis. Check those by their properties, or the user looks.
- A playtest reads and writes the user's real saved data.

### Input

Bind input through named actions, never hard-coded keys inside gameplay logic, so controller and mobile support can be added later without rewriting gameplay code. Use OwlAction (see the OwlKnit docs).

## Skills

Use all available skills as normal.

When a skill conflicts with this file (OwlKnit instead of plain Knit or RemoteEvents, scripts only in `src/`), this file wins.

## Security

The server is authoritative: never trust the client. For every Client-callable method and Signal:

- Validate argument types and ranges on the server. Use OwlKnit's type-checker middleware (`.claude/skills/owlknit/docs/security/type-checker.md`).
- Rate-limit with OwlKnit's rate-limiter middleware (`.claude/skills/owlknit/docs/security/rate-limiter.md`).
- Check ownership, cooldowns, distance and state on the server before acting. Damage, rewards, currency and stats are computed on the server only.
- Never let the client send results (damage dealt, items earned, positions to teleport to); it sends intent only.

## Git

- `main`: default branch. Claude merges `develop` into `main` and pushes `main` only when the user asks for it.
- Merge without switching branches: `git fetch . develop:main` (fast-forward only), then `git push origin main`.
- `develop`: integration branch.
- Work happens on a branch per task or plan, cut from `develop` in the same folder: `git checkout -b feature/<name> develop`. There are no worktrees and no second copy of the project, so `rojo serve` always runs from this one folder.
- Small tasks need no branch: change them directly on `develop` (owner, 2026-12-08). Commit and push still only when the user asks.
- Switching branches while `rojo serve` runs can leave scripts missing in Studio. Before any `git checkout` Claude asks the user to stop `rojo serve`, and after it asks them to start it again and reconnect Studio. Claude never starts it.
- Claude merges `feature/<name>` into `develop` (`git checkout develop`, then `git merge feature/<name>`, with `rojo serve` stopped) only when the user asks for it, then deletes the branch with `git branch -d feature/<name>`.
- Claude writes the commit messages.
- Before every commit, run `selene src` and `stylua src`.
