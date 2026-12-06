# Core concepts & communication

Source: `docs/core-concepts/` (services, controller, lifecycle, dependencies, automatic-hooks), `docs/communication/` (properties, signals, client-methods).

## Contents
- Service / Controller options
- Lifecycle
- Dependencies
- Automatic hooks
- Signals, Properties, Client methods

## Service (server only)

`Owl.CreateService(config)` — loaded from ServerScriptService via `Owl.AddServices(folder)`.

| Key | Type | Req | Notes |
|---|---|---|---|
| `Name` | string | yes | unique; used by `Owl.GetService(Name)` and logs |
| `Dependencies` | {string} | no | Services that must finish `OwlInit` first |
| `Middleware` | {Inbound, Outbound} | no | filters for this Service's remotes only |
| `Client` | table | no | Signals, Properties, Client methods exposed to Controllers |

- `function S:Method(...)` = server method, reachable only from other Services (fetch with `Owl.GetService` in `OwlInit`, cache on `self`).
- `function S.Client:Method(plr, ...)` (or a function inside the `Client` table, signature `(self, plr, ...)`) = RemoteFunction for Controllers. Owl injects the caller as `plr`; it cannot be spoofed via arguments. Add `Owl.GetPlrToken(plr)` for sensitive lookups.
- Private state (e.g. `self._playerData`) is invisible to Controllers by design.
- Docs show both `Owl.GetService` and `Owl:GetService` in places; the package defines `Owl.GetService(name)` (dot) — use the dot form. A Service also has a `self:GetService(name)` method (colon, verified in Studio); `self.GetService(name)` with a dot passes the wrong arguments and errors (`invalid argument #2 to 'format'`). Always prefer `Owl.GetService`.

## Controller (client only)

`Owl.CreateController({ Name, Dependencies })` — loaded from StarterPlayerScripts via `Owl.AddControllers(folder)`. No `Middleware` or `Client` option.

`Owl.GetService("X")` on the client returns a **proxy** exposing only X's `Client` members. Cache it in `OwlInit`. Three uses:

| Call | For | Fires |
|---|---|---|
| `Signal:Connect(fn)` | one-off reactions (sound, animation) | each event after connecting |
| `Property:Observe(fn)` | persistent UI | immediately with current value, then each change |
| `Service:Method(...)` | on-demand fetch/action | once; returns Promise |

Use `Observe` rather than `Connect` to sync a label to state, otherwise it stays blank until the next change.

## Lifecycle

```
Owl.Start()
 ├─ Phase 1 OwlInit()  sequential, dependency order — references/setup only, NO event connections
 ├─ Phase 2 OwlStart() parallel — all modules already Init'd; connections, loops, first Fire/SetFor
 └─ OwlDestroy()       cleanup (mostly Component-style teardown); destroy your Trove here
```

Sequential Init prevents a module reaching into another that hasn't set itself up (a race Knit doesn't guard). Start is parallel because nothing is left to wait for. Startup timeouts exist as `Owl.Config.InitTimeout` / `StartTimeout`.

## Dependencies

`Dependencies = {"DataService"}` lists modules (Services with Services, Controllers with Controllers, graphs independent) that must finish `OwlInit` first. Each string must match another module's `Name` exactly. Owl topologically sorts the graph before starting anything.

- Guarantee is only dependency → dependent. Unrelated modules have no relative order.
- It affects `OwlInit` order only, never `OwlStart` (always parallel). If `OwlInit` calls `Owl.GetService("X")`, `X` **must** be in `Dependencies` — it often works without, until a load-order change makes a nil reference appear intermittently.
- Failures throw before anything initializes: `Dependency "X" required by "Y" was not found.` and `Dependency cycle detected involving: "A"`. A cycle usually means two Services do each other's job; extract the shared logic into a third Service.

## Automatic hooks (define by exact name; no registration)

Server (Services):

| Method | Args | Fires |
|---|---|---|
| `OwlOnPlayerAdded` | `(plr)` | join, or already in game at service start |
| `OwlOnPlayerRemoving` | `(plr)` | leave |
| `OwlOnCharacterAdded` | `(plr, char)` | spawn/respawn |
| `OwlOnCharacterRemoving` | `(plr, char)` | about to be removed |
| `OwlOnSpawnReady` | `(plr, char)` | only with `CharacterAutoLoads = false` (see `Owl.SpawnPlr`) |
| `OwlOnProfileLoaded` | `(plr, profile)` | OwlData profile ready (own thread) |

Client (Controllers):

| Method | Args | Fires |
|---|---|---|
| `OwlOnCharacterAdded` | `(char)` | LocalPlayer spawns |
| `OwlOnCharacterRemoving` | `(char)` | LocalPlayer's char about to be removed |
| `OwlOnLocalPlayerReady` | `(plr)` | PlayerGui loaded — put UI setup here |
| `OwlOnPlayerCharacterReady` | `(plr, char)` | Humanoid + HumanoidRootPart present |
| `OwlOnPlayerLeft` | `(plr)` | another player left |

Hooks run during the `OwlStart` phase. No extra `for _, plr in Players:GetPlayers()` loop needed.

## Signals

`Owl.CreateSignal({ unreliable = false, inbound = {}, outbound = {} })`

- `unreliable = true` → UnreliableRemoteEvent; only for high-frequency, droppable data. Keep false for anything that must arrive.
- Server: `:Fire(plr, ...)`, `:FireAll(...)`, `:FireFilter(fn, ...)`, `:FireExcept(plr, ...)`.
- Client: `Service.Signal:Connect(fn)` — no replay of past events.

## Properties

`Owl.CreateProperty(initial, { inbound, outbound })`

| Server | Meaning |
|---|---|
| `:Set(v)` | global value for everyone |
| `:SetTop(v)` | global without overwriting per-player overrides |
| `:Get()` | read global |
| `:SetFor(plr, v)` | one player |
| `:SetForList({plrs}, v)` | list of players |
| `:SetFilter(fn, v)` | all players matching `fn(plr)` |
| `:GetFor(plr)` | player's override or global |
| `:ClearFor(plr)` | drop override → falls back to global |
| `:ClearFilter(fn)` | drop overrides for matching players |

Client: `:Get()` snapshot, `:Observe(fn)` (immediate + on change). Bandwidth: per-player data via `SetFor`, only truly global state via `Set`.

## Client methods

```luau
function MyService.Client:RequestTrade(plr: Player, targetName: string): boolean
	if not Owl.GetPlrToken(plr) then return false end
	return processTradeRequest(plr, targetName)
end
```
Client: `self.MyService:RequestTrade("Name"):andThen(function(ok) ... end):catch(warn)`. No blocking `InvokeServer`. Always `:catch`. For rarely-changing values prefer a Property over repeated round-trips. Validate args with `TypeChecker` middleware (see security.md).
