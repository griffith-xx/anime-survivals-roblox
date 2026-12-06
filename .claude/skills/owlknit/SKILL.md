---
name: owlknit
description: OwlKnit (Owl) framework guide for the Animeblown Roblox project — the Knit-style framework (Services, Controllers, Components, Signals/Properties/Client methods, Middleware, OwlData, OwlScheduler, OwlFlag, Addons) installed from Wally as avadakedavra6/owlknit. Use this skill whenever writing, editing, or reviewing ANY gameplay code in this repo — creating a Service or Controller, wiring server↔client communication, saving player data, adding rate limiting or type checking to remotes, tagging instances with Components, scheduling tasks, feature flags, or writing an Addon — even if the user never says "Owl" or "Knit". Also use when the user asks how something in the framework works.
---

# OwlKnit in Animeblown

OwlKnit is the base framework for this game. The authoritative docs are saved in this skill's `docs/` folder (lowercase kebab-case folders: getting-started, core-concepts, communication, security, components, owl-data, owl-scheduler, owl-flag, owl-addons, examples). The reference files in this skill are distilled cheatsheets of those docs — read the one you need, and fall back to `docs/<folder>/<file>.md` (relative to this skill's base directory) when you need exact wording or an edge case. The installed source is in `Packages/_Index/avadakedavra6_owlknit@1.1.2/owlknit/src/` (check it when docs and behavior disagree — the docs have a few typos).

## Project wiring

- Server code: `src/Server/ServerScriptService` → ServerScriptService. Client: `src/Client/StarterPlayerScripts` → StarterPlayerScripts. Shared: `src/ReplicatedStorage/Shared` → `ReplicatedStorage.Shared`.
- Put Services in `src/Server/ServerScriptService/Services/*.luau`, Controllers in `src/Client/StarterPlayerScripts/Controllers/*.luau`. Match the repo's `.luau` extension and tabs (see `stylua.toml`), not the docs' `.lua`.
- Bootstrap (server `Main.server.luau`): `Owl.AddServices(ServerScriptService.Services)` then `Owl.Start({...}):catch(warn)` (put OwlData settings on `Owl.Config.Data` first, not in the Start table). Client mirrors it with `Owl.AddControllers(...)`. All `CreateService`/`CreateController` calls must happen before `Owl.Start()` (the registration window locks afterwards), which is why modules are loaded via `AddServices`/`AddControllers` first. `Owl.Start` returns a Promise — always `:catch(warn)`.

## The mental model

| Concept | Side | Is |
|---|---|---|
| Service | server | singleton `ModuleScript` made with `Owl.CreateService`; owns game logic and state |
| Controller | client | singleton made with `Owl.CreateController`; owns UI/input/VFX; talks to Services only via their `Client` table |
| Component | either | per-instance logic attached via a CollectionService tag, auto-cleaned |
| Addon | either | extends the framework itself via lifecycle hooks |

Server-to-client communication has exactly three abstractions (Comm under the hood — never create RemoteEvents by hand):

- **Signal** (`Owl.CreateSignal`) — one-off event, no stored state. Server: `Fire/FireAll/FireFilter/FireExcept`. Client: `:Connect`.
- **Property** (`Owl.CreateProperty(initial)`) — persistent state. Server: `Set/SetFor/SetForList/SetFilter/...`. Client: `:Get()` once, `:Observe(fn)` for UI (fires immediately with current value).
- **Client method** (`function Service.Client:Name(plr, ...)`) — request/response RemoteFunction. Client gets a **Promise**; always attach `:catch`.

Details and full tables: `references/core-and-communication.md`.

## Docs vs installed source (verified against 1.1.2)

When docs and `Packages/` disagree, the source wins. Known gaps: `Owl.Start({Data=...})` is ignored (set `Owl.Config.Data.*` before Start); OwlData is `Owl.Util.Data`, flags are `Owl.Util.Flags`, promises `Owl.Util.Promise`, components `Owl.Util.Component`; profiles are not auto-loaded/released (call `Data.Load` / `Data._ReleasePlayer`). Details in `references/owldata.md` and `references/utilities.md`.

## Rules that prevent the common bugs

1. **`OwlInit` is for fetching references only** (`self.X = Owl.GetService("X")`). It runs sequentially in dependency order, and only your declared `Dependencies` are guaranteed initialized. Connect events, run loops, and Fire signals in `OwlStart`, where everything is up. Putting logic in `OwlInit` is the usual cause of "why is this nil" at startup.
2. **Declare `Dependencies = {"OtherService"}`** whenever `OwlInit` touches another module; that is what orders init.
3. **Never trust the client.** Client methods get the calling `Player` injected as the first argument (don't pass it from the client). For anything sensitive call `Owl.GetPlrToken(plr)` and bail if nil, validate args with `TypeChecker`, and stack `RateLimiter` before it (cheap rejection first). Use `RateLimiter.strict` on purchases/combat/saves. A global `RateLimiter.perPlayer(30, 1, "Global")` in `Owl.Start` is the baseline so no forgotten remote is an open door. See `references/security.md`.
4. **Prefer Properties + `:SetFor(plr, v)` for per-player state**; `:Set` replicates to everyone. Use Signals for moments, Properties for state, Client methods for actions — not Client methods for polling state.
5. **Use `OwlOn*` hooks, not manual `PlayerAdded`/`CharacterAdded`** (`OwlOnPlayerAdded`, `OwlOnPlayerRemoving`, `OwlOnCharacterAdded`, `OwlOnProfileLoaded`, client `OwlOnLocalPlayerReady`, ...). They already handle players present at startup.
6. **Clean up with a Trove** (`self._trove` in Components; create your own in Services/Controllers and destroy in `OwlDestroy`). Components get `_trove` automatically.
7. **Player data goes through OwlData** (`OwlData.Load` → `OwlProfile`), not raw DataStores. Never write to a released profile. See `references/owldata.md`.
8. **Per-frame work goes through OwlScheduler** (`Owl.Util.Scheduler`) rather than raw `RunService` connections or `task.wait` loops, so it is budgeted and error-isolated. See `references/utilities.md`.
9. Errors in Client-method Promises are silent unless caught; never leave a call without `:catch`.
10. **Never put `--!strict` at the top of a file that uses OwlKnit.** OwlKnit ships without types, so strict mode floods the file with type errors. Leave the mode line off (default nonstrict).

## Service skeleton (copy and adapt)

```luau
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Owl = require(ReplicatedStorage.OwlKnit.Owl)

local ExampleService = Owl.CreateService({
	Name = "ExampleService",
	Dependencies = { "DataService" },
	Client = {
		PointsChanged = Owl.CreateSignal(),
		State = Owl.CreateProperty("Menu"),
	},
})

function ExampleService:OwlInit()
	self.DataService = Owl.GetService("DataService")
end

function ExampleService:OwlStart() end

function ExampleService:OwlOnPlayerAdded(plr: Player) end

-- server-only method, callable from other Services
function ExampleService:Give(plr: Player, amount: number) end

-- exposed to Controllers; plr is injected by Owl
function ExampleService.Client:Request(plr: Player, itemId: string): boolean
	if not Owl.GetPlrToken(plr) then return false end
	return true
end

return ExampleService
```

Controller skeleton is the same minus `Middleware`/`Client`; it fetches `Owl.GetService("ExampleService")` (a client proxy exposing only the `Client` table) in `OwlInit` and uses `:Connect` / `:Observe` / `:Method():andThen():catch()` in `OwlStart`.

## Reference map — read only what the task needs

| Task | File |
|---|---|
| Install, bootstrap/config, folder layout, manual spawn mode, Owl vs Knit, first-feature template | `references/getting-started.md` |
| Services, Controllers, lifecycle, dependencies, automatic hooks, Signals, Properties, Client methods | `references/core-and-communication.md` |
| Middleware cascade, RateLimiter, TypeChecker | `references/security.md` |
| Tagged-instance logic (`Component.new`, extensions) | `references/components.md` |
| Saving/loading player data (OwlData, profiles, observers) | `references/owldata.md` |
| OwlScheduler, OwlFlag (feature flags), OwlAction (client input maps) | `references/utilities.md` |
| Writing an Addon | `references/addons.md` |
| Full working code to copy (dependency chain, coin Service+Controller, rate-limited shop, Component enemies, OwlAction input) | `docs/examples/*.md` |

## Keeping the docs useful

If the user clips more docs into this skill's `docs/` folder, update the matching reference here.
