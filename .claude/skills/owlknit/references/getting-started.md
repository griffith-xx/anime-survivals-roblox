# Getting started: install, bootstrap, structure, Owl vs Knit

Source: `docs/getting-started/` (introduction, installation, first-project, project-structure, owl-vs-knit).

## Philosophy

Service = server truth (inventory, currency, match state, security). Controller = client experience (UI, input, camera, tweens). They never `require` each other: all cross-boundary traffic goes through Signal / Property / Client method, so Middleware, RateLimiter and TypeChecker apply at one enforced surface. Don't `require` a Service from a LocalScript even if it sits in ReplicatedStorage — an exploiter can do the same and skip your validation.

## Bootstrap

Package lives at `ReplicatedStorage.OwlKnit` (Wally `avadakedavra6/owlknit`). The Rojo key must be spelled `OwlKnit`.

```luau
-- src/server/Main.server.luau
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Owl = require(ReplicatedStorage.OwlKnit.Owl)

Owl.AddServices(script.Parent.Services) -- recursively requires every ModuleScript
Owl.Start({
	Verbose = true,
	GlobalMiddleware = { Inbound = { Owl.Util.RateLimiter.perPlayer(30, 1, "Global") } },
}):andThen(function() print("Owl Server started!") end):catch(warn)
```
Client: same with `Owl.AddControllers(script.Parent.Controllers)` and `Owl.Start()` (no `GlobalMiddleware` on the client).

`Owl.Start()` returns a Promise; it rejects if any `OwlInit` throws or a phase exceeds its timeout, so always `:catch(warn)`.

## Config (`Owl.Config`)

| Key | Default | Notes |
|---|---|---|
| `Verbose` | false | `[Owl][INFO]` logs |
| `InitTimeout` / `StartTimeout` | 30 / 30 | seconds per phase |
| `GlobalMiddleware` | `{}` | applied to every remote |
| `Data.Backend` / `Data.AutoSave` / `Data.SaveInterval` | ProfileStore / true / 60 | OwlData |

`Owl.Config` is `table.freeze`d after Start, so edit it before. The Installation page says inline `Owl.Start({Data=...})` is equivalent to editing `Owl.Config`; **in 1.1.2 it is not** (Start only copies `Verbose`, `InitTimeout`, `StartTimeout`, `GlobalMiddleware`). Set `Owl.Config.Data.*` directly before Start (see owldata.md).

## Structure

Owl does not enforce layout. The docs' shape, adapted to this repo's Rojo mapping:
```
ReplicatedStorage/OwlKnit/        framework + Libs + Middleware
src/server/Main.server.luau       bootstrap
src/server/Services/*.luau        one Service per file
src/client/Main.client.luau       bootstrap
src/client/Controllers/*.luau
```
Components live next to the Service that owns them (e.g. `Services/Components/EnemyComponent.luau`); no hard rule. Load order is derived from each module's `Dependencies`, not file order.

## Manual spawn mode (verified in source)

If `Players.CharacterAutoLoads = false`, Owl warns at start and expects you to call `Owl.SpawnPlr(plr)` (server, after `Owl.Start`) to load the character and replicate StarterGui/StarterPack. Only then does the `OwlOnSpawnReady(plr, char)` service hook fire; with `CharacterAutoLoads` on, defining it just logs a warning.

## Owl vs Knit (what is new)

Sequential topological `OwlInit` (Knit inits in parallel, which allows race conditions), config frozen after Start, `GlobalMiddleware`, typed Server/Client/Shared Components, Component Extensions, `OwlOnSpawnReady`, centralized logger, shared hash names, lightweight player token (`Owl.GetPlrToken`), cached lifecycle listeners, metrics. Migration path: bring up `Owl.Start()` with existing Services untouched, then adopt `Dependencies`, `GlobalMiddleware` and typed Components one Service at a time.

## First-feature template (CoinService / CoinController from the docs)

Service: `Client = { CoinsChanged = Owl.CreateSignal(), TotalCoins = Owl.CreateProperty(0) }`; `OwlOnPlayerAdded` seeds `_data[plr.UserId]` and `TotalCoins:SetFor(plr, 0)`; `AddCoins` updates data, calls `SetFor`, then `CoinsChanged:Fire(plr, amount, new)`; `Client:GetMyCoins(plr)` checks `Owl.GetPlrToken`. Controller: `OwlInit` fetches the service; `OwlStart` does `TotalCoins:Observe`, `CoinsChanged:Connect`, `GetMyCoins():andThen():catch(warn)`. Clear `_data` in `OwlOnPlayerRemoving`.
