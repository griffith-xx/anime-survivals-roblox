# Developing Stud Survivors

Roblox game. Code synced with [Rojo](https://rojo.space). Framework: [OwlKnit](https://github.com/avadakedavra6/owlknit) 1.1.2 (Knit-style): Services on the server, Controllers on the client.

Game design (genre, run loop, look, targets): [GAME_DESIGN.md](GAME_DESIGN.md); the parts that grow often are in `docs/*_DESIGN.md` (weapons, items, enemies, maps, crests, pickups, UI).

## Where to write docs

Write a change in the file of its topic, never in `GAME_DESIGN.md` or `DEVELOPMENT.md` when the topic has its own file. Work on a weapon goes in `docs/WEAPON_DESIGN.md` (how it behaves) and `docs/WEAPON_CODE.md` (how the code does it), and so on:

| Topic                               | How it behaves          | How the code does it  |
| ----------------------------------- | ----------------------- | --------------------- |
| Weapons, evolution                  | `docs/WEAPON_DESIGN.md` | `docs/WEAPON_CODE.md` |
| Items                               | `docs/ITEM_DESIGN.md`   | `docs/WEAPON_CODE.md` |
| Enemies, bosses                     | `docs/ENEMY_DESIGN.md`  | `docs/ENEMY_CODE.md`  |
| Maps                                | `docs/MAP_DESIGN.md`    | `docs/MAP_CODE.md`    |
| Crests, crest boxes                 | `docs/CREST_DESIGN.md`  | `docs/CREST_CODE.md`  |
| Pickups                             | `docs/PICKUP_DESIGN.md` | `docs/PICKUP_CODE.md` |
| Screens, windows                    | `docs/UI_DESIGN.md`     | `docs/UI_CODE.md`     |
| Effects                             |                         | `docs/VFX_CODE.md`    |
| Studio test settings, chat commands |                         | `docs/DEV_TOOLS.md`   |

- Never write history in `GAME_DESIGN.md` or `DEVELOPMENT.md`: no dates, no "reworked", no "was X, now Y", no "tested by the owner". They say only what is true now, in a line or two, with a link to the topic file. The history, the owner's reasons and the test notes go in the topic file (or the spec in `docs/superpowers/specs/`).
- A topic with no file of its own yet (run loop, co-op, Gold, missions) is written in `GAME_DESIGN.md` or `DEVELOPMENT.md` as it is now, still with no history; when it grows, give it a `docs/<TOPIC>_DESIGN.md` or `_CODE.md` and a row here.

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
asset-library/             model files kept for later: not synced into the game
scripts/                   upload_asset.py (Open Cloud upload), ASSETS.md (every uploaded asset id)
spreadsheets/               GameData.xlsx: what each weapon, item and crest does, and the Balance sheets (enemy Hp by minute, weapon damage per second, hits to kill a chaser); scripts/make_game_sheets.py rewrites it from Config. It is not rewritten after every change: only when the owner asks for an update, so it can lag behind Config (Config is the truth)
tests/                     Lune specs for pure modules in Shared
```

`ReplicatedStorage.OwlKnit` points at `Packages/_Index/avadakedavra6_owlknit@1.1.2/owlknit/src`. When the version in `wally.toml` changes, update that path in `default.project.json` too.

## Adding code

- New Service: a ModuleScript in `src/Server/ServerScriptService/Services/Run/` or `Services/Lobby/`.
- New Controller: a ModuleScript in `src/Client/StarterPlayerScripts/Controllers/Run/` or `Controllers/Lobby/`.
- Each Main loads only the folder of the server's mode (`Shared/Mode`); no registration step. A Controller in `Controllers/Common/` loads in both modes (the client Main adds it next to the mode's folder, as the server does for `Services/Common/`).
- In Studio, Play starts the lobby, and Start on a pad teleports into a run in a new test server.
- The Workspace attribute `StudioMode` and the owner's standing rule about it, and the Auto level-up default: [docs/DEV_TOOLS.md](docs/DEV_TOOLS.md). Never remove or change `StudioMode` unless the owner says so.
- Patterns for Services, Controllers, Signals, Properties, Middleware, OwlData: `.claude/skills/owlknit/SKILL.md`.
- Player data: OwlData with `Backend = "ProfileStore"`.
- Saved ids are permanent once the game is live: a mission, upgrade, map or crest id (and any other id written to player data) is never renamed or reused, or players lose what they earned. To rename what players see, change `Title`. Ids are words, not numbers: easier to read, and sparse number keys break the JSON save. A rename that cannot be avoided needs code that maps the old id to the new one when the profile loads.
- Analytics: every event goes through `TrackingService` (`Services/Common/`): the onboarding funnel (joined, started a run, reached 1, 3, 6, 10 and 15 minutes) and the custom events `RunStarted` and `RunEnded` (value = seconds played). Roblox already charts sessions and D1/D7 retention, do not add events for them. Studio runs are not recorded: check the `[TrackingService]` console lines there, and the Creator Dashboard after publishing (charts lag about a day).
- `Services/Common/` is loaded in both modes (`Main.server` adds it next to the mode's folder). `PlayerDataService` there loads and releases each player's profile (store `Config.Data.StoreName`, `PlayerData_dev` until the owner says to go live) and lets the lobby equip a crest.
- Crests and crest boxes (config, rules, `PlayerDataService` methods, saved keys, controllers, the Studio attributes `StudioGrant` and `StudioChests` and `/boxdemo`): [docs/CREST_CODE.md](docs/CREST_CODE.md). A run starts from the equipped crest: to test a weapon or an item at the start, change a row of `Config.Crests` (test value, never commit it).
- Missions: `Config/Missions.luau` (one row per mission: goal, value, reward weapon or item; the goal kinds are in [docs/WEAPON_CODE.md](docs/WEAPON_CODE.md)), rules in `Shared/Missions.luau` (spec `tests/Missions.spec`), `MissionService` (run) finishes them and saves through `PlayerDataService`. `Config.Unlocked.Weapons` is what a new player has. To test one without finishing the real mission, give its row a temporary `Test...` id and a low value: once the row is renamed back the saved test id is ignored (never commit it).
- Gold and permanent upgrades: `Config/Upgrades.luau` (rows and prices) and `Config.Gold`, rules in `Shared/Upgrades.luau` (spec `tests/Upgrades.spec`). `RewardService` saves a run's Gold through `RunDirectorService:OnPayout`, times the map's `GoldMultiplier`; `PlayerDataService` holds the balance and sells levels in the lobby.
- Robux: `Config/Products.luau` (the revive product and the game passes; an id of 0 hides its button). `Services/Common/PurchaseService` handles receipts and keeps revive tokens in the `Config.Products.StoreName` DataStore (rules `Shared/Purchases.luau`, spec `tests/Purchases.spec`); `ServerScriptService/Passes.luau` says who owns a pass. Stays `Purchases_dev` until the owner says to go live.

### Weapons

Weapons (config, hit rules, looks, sounds, evolution): [docs/WEAPON_CODE.md](docs/WEAPON_CODE.md). How each weapon and item behaves in the game: [docs/WEAPON_DESIGN.md](docs/WEAPON_DESIGN.md), [docs/ITEM_DESIGN.md](docs/ITEM_DESIGN.md). The dev `/give` and `/chest` commands: [docs/DEV_TOOLS.md](docs/DEV_TOOLS.md).

Maps (how one is chosen and built, how to add one): [docs/MAP_CODE.md](docs/MAP_CODE.md). Enemy models on a map, how minions and bosses are built and animated: [docs/ENEMY_CODE.md](docs/ENEMY_CODE.md). Studio test attributes and chat commands: [docs/DEV_TOOLS.md](docs/DEV_TOOLS.md).

### VFX and UI

- Before VFX work (a weapon, hit or screen effect) load the `roblox-vfx` skill and read [docs/VFX_CODE.md](docs/VFX_CODE.md).
- Before UI work (a screen, window, HUD piece or prize animation) load the `roblox-ui-packs` skill and read [docs/UI_CODE.md](docs/UI_CODE.md); what each screen shows is in [docs/UI_DESIGN.md](docs/UI_DESIGN.md).

### Uploaded assets

Record every asset uploaded to Roblox in [scripts/ASSETS.md](scripts/ASSETS.md).

Button icons get an ink outline before upload: [docs/UI_CODE.md](docs/UI_CODE.md).

### Luau

- Use `--!strict` only in files that are pure Luau and do not use OwlKnit. OwlKnit ships no type declarations, so strict mode does not work in files that require it.

### Testing

Test through Roblox Studio MCP or a Luau script.

- Pure modules in `Shared` (rules, stats, math) have a Lune spec in `tests/<Name>.spec.luau`, written with `assert`. Run it with `lune run tests/<Name>.spec`. Add or update the spec when such a module's rules change.
- Test with 200 enemies at most, the peak in `Config.Timeline.PeakCount` Performance checks use that count.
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
- Small tasks need no branch: change them directly on `develop`. Commit and push still only when the user asks.
- Switching branches while `rojo serve` runs can leave scripts missing in Studio. Before any `git checkout` Claude asks the user to stop `rojo serve`, and after it asks them to start it again and reconnect Studio. Claude never starts it.
- Claude merges `feature/<name>` into `develop` (`git checkout develop`, then `git merge feature/<name>`, with `rojo serve` stopped) only when the user asks for it, then deletes the branch with `git branch -d feature/<name>`.
- Claude writes the commit messages.
- Before every commit, run `selene src` and `stylua src`.
