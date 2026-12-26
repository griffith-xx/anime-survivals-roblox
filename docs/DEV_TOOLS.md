# Dev tools

Chat commands and Studio settings for testing, not for players. Part of [DEVELOPMENT.md](../DEVELOPMENT.md). Weapons and items they hand out: [WEAPON_CODE.md](WEAPON_CODE.md). How crests and crest boxes work: [CREST_CODE.md](CREST_CODE.md).

## Studio settings

Attributes on `Workspace`, read in Studio only. Remove one to play normally.

| Attribute | Value | What it does |
|---|---|---|
| `StudioMode` | `Run` or `Lobby` | Forces every test server, also the one a teleport opens. `Run` starts straight in a run; remove it to test teleports. |
| `StudioMap` | a map id | The map a server forced to `Run` plays (else `Config.Run.Map`). |
| `StudioStartAt` | seconds, e.g. `1680` | Starts the run that far in, skipping the minibosses and set pieces already passed. Map unlocks it passes are not saved. |
| `StudioFullLoadout` | `true` | Gives every weapon and item at its top level, as far as the slots go: tests the late game, Death and the bonus level-up. |
| `StudioUnlock` | a map id | Unlocks that map for the player (also counts for crest luck). Saved. |
| `StudioGold` | a number | Adds that much Gold on join. Saved. |
| `StudioUpgradeLevel` | `0` to `20` (each upgrade stops at its own top) | Sets every permanent upgrade to that level. Saved. |
| `StudioGrant` | a crest id | Adds Basic copies of that crest on every join, to try equipping and merging (Gun and 5 or more copies to merge). The crests window and merging work in the lobby only (`StudioMode` = `Lobby`). Saved. |
| `StudioGrantCopies` | a number, default 1 | How many copies `StudioGrant` adds. |
| `StudioChests` | a number | Adds that many crest chests of every kind on join. Saved. |
| `StudioPasses` | `true` or `false` | `true` gives every game pass (VIP, Second Crest). `false` gives none, even one the account owns (the creator of a pass owns it). A test purchase does not turn a pass on while it is `false`. Without the attribute Roblox is asked. |
| `StudioReviveTokens` | a number | Sets the revive tokens held on join, to try the revive with no product. Written to the `Purchases_dev` DataStore, so it needs API access. |

- **Standing rule:** `StudioMode` stays `Run`. Do not remove or change it, also not after a playtest, until the owner says so. While it is set, teleports from the lobby cannot be tested.
- "Saved" means it writes the player's data when Studio has data store API access on (Game Settings, Security, Enable Studio Access to API Services), so it adds up from Play to Play: remove it after the first Play. With API access off, data lives for one Play session.
- **Auto level-up** is off by default (`Config.PrefOffByDefault`); turn it on with the Settings switch to test.

## Chat commands

**Gated** commands work only for the owner (`Owner`) and the testers (`Testers`) in `src/Server/ServerStorage/Config/Dev.luau`, a server-only file; anyone else gets no reply. They also work in a live game, so those UserIds are the only gate: protect the Roblox account with 2-Step Verification. Pure rules and spec: `Shared/Dev.luau`, `tests/Dev.spec`.

| Command | Where | Gated | What it does |
|---|---|---|---|
| `/give <weapon or item> [level]` | run | yes | Puts it in the caller's loadout; no level means the maximum. The id or the shown name without spaces, case ignored (`/give Purple`, `/give Reach 8`, `/give WindRing`). |
| `/chest` | run | yes | Drops a treasure chest 14 studs in front of the caller, to walk into. |
| `/pickup <Chicken\|Flame\|Hourglass\|Vortex\|Bell>` | run | yes | Puts that pickup 10 studs in front of the caller, case ignored. |
| `/mini [Model]` | run | yes | A miniboss of that model in front of the caller, case ignored; with no name, one of each model of the map's miniboss pool in a row. |
| `/event <rush\|ring>` | run | yes | Starts that set piece now on the caller, case ignored. |
| `/gold <amount>` | lobby, run | yes | Adds that much Gold (a whole number, 1 to 1e9) to the saved Gold. |
| `/resetupgrades` | lobby, run | yes | Sets every permanent upgrade back to level 0, with no Gold back. A run in progress keeps its stats; it counts from the next run. |
| `/unlockall` | lobby, run | owner only | Saves every mission (so every weapon), every item (raising the lifetime counters to its goal), every map and 1 Basic copy of each crest not owned. Crest luck follows. No undo. |
| `/pass <vip\|crest> [player] [off]` | lobby, run | owner only | Gives a game pass to the caller or to a player of the server (by username), saved, so it holds in runs too; `off` takes it back. `off` touches only what `/pass` gave: a bought pass and a gift stay. Not in Roblox's inventory. A run already going keeps its stats and crests. |
| `/chestdemo [1-6] [evo]` | lobby, run | no | Shows the chest screen with made-up results, to judge its look and sounds (`/chestdemo 5 evo`: five results, an evolution first). Client only. |
| `/coindemo [1-30]` | lobby, run | no | Flies that many Gold coins to the player. Client only, no Gold. |
| `/boxdemo [1-50] [luck 0-100]` | lobby | no | Shows the crest box result screen with a made-up roll (default 10 boxes, luck 0), to judge its look and sound. Client only: nothing is charged, rolled by the server or saved, and locked crests can come up too. |

Where the code is:

- `/give`, `/chest`, `/pickup`, `/mini`, `/event`: `Controllers/Run/DevController` reads the chat, `Services/Run/DevService` checks the gate and acts. `/mini` calls `EnemyService:SpawnMini`.
- `/gold`: `Controllers/Common/DevGoldController`, `Services/Common/DevGoldService` (`PlayerDataService:AddGold`).
- `/resetupgrades`: `Controllers/Common/DevUpgradeController`, `Services/Common/DevUpgradeService` (`PlayerDataService:ResetUpgrades`).
- `/unlockall`: `Controllers/Common/DevUnlockController`, `Services/Common/DevUnlockService` (`PlayerDataService:UnlockAll`).
- `/pass`: `Controllers/Common/DevPassController`, `Services/Common/DevPassService` (`PurchaseService:SetPass`, saved as `Granted` in the purchases DataStore).
- `/chestdemo`: `Controllers/Common/ChestDemoController`. `/coindemo`: `Controllers/Common/CoinDemoController`. `/boxdemo`: `Controllers/Lobby/CrestBoxController`, see [CREST_CODE.md](CREST_CODE.md).
