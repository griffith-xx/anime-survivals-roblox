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
spreadsheets/               GameData.xlsx: what each weapon, item and crest does, and the Balance sheets (enemy Hp by minute, weapon damage per second, hits to kill a chaser); scripts/make_game_sheets.py rewrites it from Config
tests/                     Lune specs for pure modules in Shared
```

`ReplicatedStorage.OwlKnit` points at `Packages/_Index/avadakedavra6_owlknit@1.1.2/owlknit/src`. When the version in `wally.toml` changes, update that path in `default.project.json` too.

## Adding code

- New Service: a ModuleScript in `src/Server/ServerScriptService/Services/Run/` or `Services/Lobby/`.
- New Controller: a ModuleScript in `src/Client/StarterPlayerScripts/Controllers/Run/` or `Controllers/Lobby/`.
- Each Main loads only the folder of the server's mode (`Shared/Mode`); no registration step. A Controller in `Controllers/Common/` loads in both modes (the client Main adds it next to the mode's folder, as the server does for `Services/Common/`).
- In Studio, Play starts the lobby, and Start on a pad teleports into a run in a new test server.
- The Workspace attribute `StudioMode` (`Run` or `Lobby`, read in Studio only) forces every test server, including the one a teleport opens. Set it to `Run` to start straight in a run; remove it to test teleports.
- **Current default (owner, 2026-12-08):** `StudioMode` stays `Run`. Do not remove it, also not after a playtest, until the owner says so. While it is set, teleports from the lobby cannot be tested.
- **Auto level-up (owner, 2026-12-12):** off by default again (`Config.PrefOffByDefault = { [Config.Pref.Auto] = true }`). It was on only to ease development; the Settings switch turns it on for testing.
- Patterns for Services, Controllers, Signals, Properties, Middleware, OwlData: `.claude/skills/owlknit/SKILL.md`.
- Player data: OwlData with `Backend = "ProfileStore"`.
- Analytics: every event goes through `TrackingService` (`Services/Common/`): the onboarding funnel (joined, started a run, reached 2, 5, 10, 20 and 25 minutes) and the custom events `RunStarted` and `RunEnded` (value = seconds played). Roblox already charts sessions and D1/D7 retention, do not add events for them. Studio runs are not recorded: check the `[TrackingService]` console lines there, and the Creator Dashboard after publishing (charts lag about a day).
- `Services/Common/` is loaded in both modes (`Main.server` adds it next to the mode's folder). `PlayerDataService` there loads and releases each player's profile (store `Config.Data.StoreName`, `PlayerData_dev` until the owner says to go live) and lets the lobby equip a crest.
- Crests (were kits, 2026-12-16): `Config/Crests.luau` (one row per crest, its Basic version: weapon, items held from the start, stat bonus); the pure rules are `Shared/Crest.luau` (spec `tests/Crest.spec`). Copies and tiers (owner, 2026-12-18): `Config.CrestTiers` (`Order`, `Mult` the bonus multiplier of each tier, `MergeCost` copies of one tier for 1 of the next); the saved `Crests[id]` is `{ [tier]: copies }` (an old save holds `true`, read as 1 Basic copy and rewritten only when that crest changes) beside `Equipped` and `EquippedTier`; `PlayerDataService` buys a copy (`BuyCrest`), `Equip(id, tier)` and `MergeCrest(id, tier)`, and publishes the `Copies` Property (`Crest.view`). A run starts from the equipped crest, there is no `Config.Loadout.Start`: to test a weapon or an item at the start, change a row of `Config.Crests` (test value, never commit it). `LoadoutService` makes a player's loadout when their data has loaded, and the run does not start before that.
- Missions: `Config/Missions.luau` (one row per mission: goal, value, reward weapon), rules in `Shared/Missions.luau` (spec `tests/Missions.spec`), `MissionService` (run) finishes them and saves through `PlayerDataService`. `Config.Unlocked.Weapons` is what a new player has. To test one without finishing the real mission, give its row a temporary `Test...` id and a low value: once the row is renamed back the saved test id is ignored (never commit it).
- Studio only: the Workspace attribute `StudioStartAt` (seconds, for example 1680) starts a run that far in, skipping the bosses already passed and never saving the map unlocks it passes, and `StudioFullLoadout` (true) gives every weapon and item at its top level as far as the slots go, to test the late game and Death. Remove both to play normally.
- Gold and permanent upgrades: `Config/Upgrades.luau` (rows and prices) and `Config.Gold`, rules in `Shared/Upgrades.luau` (spec `tests/Upgrades.spec`). `RewardService` saves a run's Gold through `RunDirectorService:OnPayout`, times the map's `GoldMultiplier`; `PlayerDataService` holds the balance and sells levels in the lobby.
- Studio only: the Workspace attributes `StudioGold` (adds that much Gold on join) and `StudioUpgradeLevel` (sets every upgrade to that level, 0 to 5), to test the shop and a run with upgrades. Both write the player's data.
- Pickups (owner, 2026-12-18): `Config/Pickups.luau` (one row per kind and the spawn numbers), pure rules in `Shared/Pickups.luau` (spec `tests/Pickups.spec`), `PickupService` (run) owns the ground, the timer and the effects, `PickupController` draws them. A new kind is a row plus, for a new `Effect`, one branch in `PickupService:_apply`. Models are `Assets/Pickups/<Model>/<Model>.rbxm`, icons are in `ui/icons/pickups/`. `/pickup <Chicken|Flame|Hourglass>` puts one in front of the caller ([DEV_TOOLS](docs/DEV_TOOLS.md)). The Flame hits go out as `Fired` with the id `Flame` (`WeaponService:Emit`), which is not in `Config.Weapons`.
- Chat command `/coindemo [1-30]` (lobby and run): flies that many Gold coins (`Shared/CoinFx`) to the player, to judge the effect. Client only, no Gold is given.
- Chat command `/boxdemo [1-50] [luck 0-100]` (lobby only): shows the crest box result screen with a made-up roll (no number means 10 boxes, no luck means 0), to judge its look and sound. Client only: nothing is charged, rolled by the server or saved, and locked crests can come up too.
- Crest box (owner, 2026-12-18): `Config/CrestBox.luau` (`Order` and `Chests`: for each of the four chest kinds `Title`, `Icon`, `Odds` in percent and `Price`; `Counts`) and `Config/CrestLuck.luau` (luck from unlock progress), pure rules in `Shared/CrestBox.luau` (spec `tests/CrestBox.spec`, checked by `CrestBox.validate` at server start and in `tests/RealConfig.spec`). `PlayerDataService` sells chests (`BuyChest(chestId, count)`, Gold, lobby only, the player must be within 1.5 times `LobbyVoxel.Config.Shop.Radius` of the stall) and opens the owned ones (`OpenBox(chestId, count)`, lobby only, returns the groups already sorted); the saved key `Chests` (chest id to how many) is the `Chests` Property; it also publishes the `Luck` Property and stamps every copy it adds with an order number: the saved keys `CrestSeq` and `CrestAdded` (`"id:tier"` to the counter when a copy was last added; never shown, only for sorting). `CrestBoxController` draws the Chances window (`:Show(chestId)`) and the result screen and opens chests (`:Open(chestId, count)`), both called by `BackpackController` from its tile menu; there is no Box tile. `ShopController` opens a window of four chest cards (price, Buy x1, Buy x10) when the player walks within `LobbyVoxel.Config.Shop.Radius` of the green stall (`LobbyService` puts the Common and Epic chest models on its counter), `Shared/ChestTile` is the tile both windows draw, `BackpackController` is the chest grid (tiles, hover tip, press menu), `IndexController` the weapon and item list. To test: `StudioChests` (a whole number) adds that many chests of every kind on join, saved with the data, and `StudioUnlock` (a map id) for luck; `StudioUnlock` is saved with the data. The sheet `Crest box` of `GameData.xlsx` is written by `scripts/make_game_sheets.py`.
- Studio only: the Workspace attribute `StudioGrant` (a crest id) adds `StudioGrantCopies` (a whole number, default 1) Basic copies of that crest on every join, so equipping and merging can be tried (Gun and 100 or more copies to merge). The crests window and merging work in the lobby only (`StudioMode` = `Lobby`). Data lives for one Play session when Studio has data store API access off; with it on (Game Settings, Security, Enable Studio Access to API Services) a Play writes the saved data, so a grant and `StudioGold` add up from Play to Play: remove the attributes after the first Play.

### Enemy models and animation

Minions and bosses are built and animated in different ways. Both are drawn on the client only, by `EnemyRenderController`. They play a `Walk` clip, the shooter also an `Attack` clip, and a paused run stops them.

| | Minions | Bosses |
|---|---|---|
| Folder | `Assets/Enemies/Minions/<Name>/` | `Assets/Enemies/Bosses/<Name>/` |
| Files | `<Name>Data.luau`, `<Name>Clips.luau` | `<Name>.rbxm`, `<Name>Clips.luau` |
| Model | built from boxes by `Shared/ModelBuild` | MeshParts held by `Motor6D` |
| Animation | `Shared/ModelAnimator` | `Shared/BossAnimator` |
| Which models a map uses | `Enemies.Chasers`, `Shooter` (optional; the miniboss is drawn at random from these) in `Config/Maps/<Id>.luau` | `Enemies.Boss`, `BossScale` in the same file |
| Shared config | `Config.Enemy.ModelScale`, `ModelBoxes` (a map's `Enemies.ModelBoxes` overrides the box limit of all its minions); shooter: `ShooterBoxes` | `Config.Enemy.FinalLook`, `FinalScale` (Death, every map) |

A shooter model needs a bone for what flies (the map's `ShotBone`, drawn at `ShotScale`; `ShooterWholeBones` keeps all boxes of small bones) and an `Attack` clip timed to `Config.Shooter.AttackSeconds` and `ReleaseSeconds`. A map's `Power` (1 is normal) multiplies the damage of the enemies on it, and a smaller share of it (`Config.Enemy.HpShare`) their Hp: `Shared/Difficulty` (spec `tests/Difficulty.spec`).

- **New boss:** the model generator (`D:\CLAUDE\lihfolk-stud-voxel`) writes `<Name>_rig_srgb.glb` with every build. Use that file, not `<Name>_rig.glb` (it stores linear vertex colours and Studio shows them as they are, so the model comes out dark). In Studio use Import 3D on it (unit Stud, keep the pieces separate), then Save to File as `<Name>.rbxm` into the boss folder and delete the imported copy from Workspace. A `.obj` has no rig and Rojo does not sync it.
- **Boss animation:** a generated boss `<Name>Clips.luau` also has `Clips.Play(model, "Walk", speed)`, which returns `stop()`. It drives `Bone` objects. The Importer turns a rig with one piece per bone into `Motor6D` joints without those Bones, so the game does not call it. Use `BossAnimator.new(model, Clips.Walk, scale)` and call `:Step(dt)` each frame.
- A piece named `<bone>_glow<n>` is made Neon and moved onto `<bone>`, because the Importer hangs it on the root.

### Weapons

Weapons (config, hit rules, looks, sounds, evolution): [docs/WEAPONS.md](docs/WEAPONS.md). How each weapon and item behaves in the game: [docs/WEAPON_DESIGN.md](docs/WEAPON_DESIGN.md), [docs/ITEM_DESIGN.md](docs/ITEM_DESIGN.md). The dev `/give` and `/chest` commands: [docs/DEV_TOOLS.md](docs/DEV_TOOLS.md).

Hit flash (owner, 2026-12-15): `EnemyRenderController:_flash` starts at most `Config.HitFx.FlashPerFrame` new white flashes in one frame; an enemy already white only has its timer extended. A blast on a whole horde therefore flashes only some of them. Not yet measured with a big area hit: see [the code review](docs/reviews/2026-12-15-code-review.md), Client 1.

Maps (how one is chosen and built, how to add one): [docs/MAPS.md](docs/MAPS.md). Enemy models on a map: [docs/ENEMIES.md](docs/ENEMIES.md).

### VFX

Make every new weapon, hit or screen effect with the `roblox-vfx` skill (a personal skill in `~/.claude/skills/roblox-vfx`; owner, 2026-12-16). Load it before starting VFX work.

- Take textures from its library (`sim/textures/lib`, search with `python sim/tex/lib/find_tex.py <word> <look>`), upload the PNG with `scripts/upload_asset.py` as `Image`, keep a copy in `ui/vfx/` and record the id in `scripts/ASSETS.md`. The Whip's wind is the example: `Config.Weapons.Whip.Fx.Gust`, `WeaponFxController._lash`.
- The effect is drawn in code by `WeaponFxController` from the weapon's `Fx` table in `Config/Weapons/<Id>.luau`, as a look only: the server has already hit.
- Roblox's rules from the skill that matter here: `ParticleEmitter.Size` is half the drawn width, and `LightEmission` 1 adds colour to the ground behind it (see MISTAKE_INDEX.md 22), so judge an effect in the game camera on the real ground.
- **Whip test plate (owner, 2026-12-16; Studio only, not in the repo):** `Workspace.WhipTestPlate` in the lobby, at x = 60, z = 40, away from the pads. A plate with a blue marker for the player, a yellow arrow for its facing (+X), red posts on the edge of the hit area (the plate was drawn for 180 degrees, the hit is 90 now) (radius `Config.Weapons.Whip.Range`) and the swing plane drawn as `WeaponFxController._lash` does, with `UP`, `RIGHT` and `DOWN` labels under it. It shows the effect in Edit mode: select `SwingPlane.SurfaceGui.Pic` and set `ImageRectOffset` to `256 * (frame % 4), 256 * (frame // 4)` to see another frame. It is only in the place file: save the place to keep it, and delete it before the release (it is in the lobby that players see).
- Use the skill's own checks that apply to code-built effects. Its browser sim and Studio kit export are not part of this project's flow: the result is still tested in Studio with the owner's OK (see Testing).

### UI

Design every new screen, window, HUD piece or prize animation with the `roblox-ui-packs` skill (a personal skill in `~/.claude/skills/`). Load it before starting UI work. For game icons and store thumbnails use the `roblox-thumbnails` skill.

- The `stud-ui` skill is back (owner, 2026-12-15) as a personal skill at `~/.claude/skills/stud-ui`, outside the repo (about 330 MB, never put it in the repo). Read its `SKILL.md` look rules before UI work: the approved and rejected looks, and how a pop is made (ink icon, a burst behind it, a colour opposite the icon). Its `kit/` is the old copy of the code kit; the live one is in `src/`, and where they differ `src/` wins. Ignore its rules about Google Drive folders, test place ids and mirroring.
- The code kit is `Shared/KitUI`, `Shared/KitSkins` and `Shared/ChestBox`. Build new screens with it and match the existing windows (`Shared/BannerWindow`, `Shared/SettingsWindow`); the skills only supply the design and the assets.
- Write the UI as a Controller (see "Adding code"), never as a LocalScript in `StarterPlayerScripts`. A Figma design from the skill is a reference, not the thing that ships.
- The kit is client-only and only shows state. Money, prices, spins and prize rolls are decided by the server (see Security); a client number is never the truth.
- Upload PNGs with `scripts/upload_asset.py` (each at most 1024 x 1024), record the ids in `scripts/ASSETS.md`, and put the ids in the Controller.
- Studio changes and playtests still need the user's OK first (see Testing). Ignore the skills' rules about Figma files or Google Drive when they conflict with this file.

### Uploaded assets

Record every asset uploaded to Roblox in [scripts/ASSETS.md](scripts/ASSETS.md).

**Only button icons get an ink outline before upload (owner, 2026-12-14).** Item icons are uploaded as the owner gave them. For a button icon, never upload it as it was given: make the ink copy, look at it, upload that one and keep the original file unchanged. For `ui/icons/<folder>/<Name>_icon.png`, the script writes `<Name>_icon_sticker.png`; rename it to `<Name>_icon_ink.png`:

```sh
python scripts/make_stickers.py ui/icons/<folder>/<Name>_icon.png ui/icons/<folder> --size 512 --white 0 --ink 0.025 --color 1.0 --contrast 1.0
```

### Luau

- Use `--!strict` only in files that are pure Luau and do not use OwlKnit. OwlKnit ships no type declarations, so strict mode does not work in files that require it.

### Testing

Test through Roblox Studio MCP or a Luau script.

- Pure modules in `Shared` (rules, stats, math) have a Lune spec in `tests/<Name>.spec.luau`, written with `assert`. Run it with `lune run tests/<Name>.spec`. Add or update the spec when such a module's rules change.
- Test with 100 enemies at most, the peak in `Config.Timeline.PeakCount` (owner, 2026-12-17; it was 150 from 2026-12-11 and 200 from 2026-12-08). Performance checks use that count.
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
