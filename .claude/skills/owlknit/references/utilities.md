# Utilities: OwlScheduler & OwlFlag

Source: `docs/owl-scheduler/` (overview), `docs/owl-flag/` (overview, api-reference).

## OwlScheduler — `Owl.Util.Scheduler`

Budgeted, priority-queued, `pcall`-isolated task scheduling. Use instead of loose `task.wait()` loops / unbounded `RunService` connections.

| Method | Queue / hook | Notes |
|---|---|---|
| `:Add(fn, opts)` | Heartbeat, budgeted | general |
| `:Every(interval, fn, opts)` | Heartbeat, budgeted | interval ≥ 0 |
| `:NextFrame(fn, opts)` | Heartbeat, unbudgeted | runs once next frame |
| `:OnRender(fn, opts)` | RenderStepped | **client only** |
| `:Defer(fn, opts)` | Heartbeat, after main | low priority, budgeted |
| `:Until(fn, opts)` | every frame | stops when fn returns `true` |
| `:SetBudget(ms)` / `:GetBudget()` | | default 2 ms/frame (`DefaultBudgetMS`) |
| `:GetStats()` | | `BudgetMs, LastFrameMs, AverageFrameMs, TaskQueueLength, FrameQueueLength, RenderQueueLength, DeferredQueueLength` |

`TaskFn = (dt) -> boolean?` (returning true cancels). `TaskOptions = { Priority = 0 (lower first), Delay, Interval, Repeat, BudgetCost = 0.05 ms }`. `TaskHandle` has `Cancel()`, `Destroy()`, `IsRunning()`. If a task's `BudgetCost` exceeds the remaining frame budget, that queue pauses until the next Heartbeat — set realistic `BudgetCost` for heavy tasks.

```luau
local handle = Owl.Util.Scheduler:Every(2, function(dt) end, { Priority = 1, BudgetCost = 0.1 })
handle:Cancel()
```

## OwlFlag — `Owl.Util.Flags` (server only; the docs say `Owl.Util.Flag`, but 1.1.2 exports `Flags`)

Feature flags with cross-server sync (`MessagingService`), persistence (DataStore `OwlFlags_v1`), polling fallback, whitelist/blacklist, deterministic % rollouts.

Types: `FlagScope = "Public"|"Private"|"Shared"`; `FlagConfig = { Scope?, Enabled?, RolloutPercent?, Whitelist: {number}?, Blacklist: {number}? }`; `FlagState` adds `Name, UpdatedAt, Version` and set-shaped lists.

API: `Bootstrap()` (once, server startup), `CreateFlag(name, config?)` (errors if exists), `SetFlag(name, config)` (upsert, bumps Version), `DeleteFlag(name)`, `IsEnabled(name, player)`, `GetAll()`, `GetBucket(name, userId)` (0–99, for debugging), `Changed:Connect(function(name, state?) end)` (state nil = deleted), `Destroy()`.

`IsEnabled` order: unknown flag → false; blacklisted → false; whitelisted → true; `Enabled == false` → false; `RolloutPercent >= 100` → true / `<= 0` → false; else `stableHash(flagName, userId)` bucket < percent. So whitelist beats the global toggle, blacklist beats whitelist.

Docs require the module as `require(ReplicatedStorage.Owl)` in one example — that path is a typo; use `Owl.Util.Flags` from the real Owl module.

## OwlAction — `Owl.Util.Action` (client only; `nil` on the server)

Priority-based input maps on top of `ContextActionService`. Source: `Packages/_Index/avadakedavra6_owlknit@1.1.2/owlknit/src/Owl/OwlAction.lua`; worked example: `docs/examples/combat-controls-with-owlaction.md`.

- `CreateActionMap({ Name, Actions = { [action] = { inputs... } }, Priority?, CreateTouchButtons?, Extensions? })` — `Name` must be unique (asserts). All options live inside the config table. Priority defaults to `Enum.ContextActionPriority.Default.Value`; touch buttons default to on.
- `map:Bind(action, fn(state, inputObject))` → returns an unbind function. `state` is `"Begin" | "Change" | "End"`. Errors if the action is not in `Actions`. Callbacks run via `task.spawn`.
- Nothing is bound until `map:Enable()`; `map:Disable()` releases every input. An action with no callback is passed through, one with a callback is sunk.
- Also: `map.StateChanged` (signal: action, state, inputObject), `map:GetState(action)` (keyboard and mouse buttons only), `map:IsEnabled()`, `map:Destroy()`, `OwlAction.GetActionMap(name)`, `GetActive()`, `DisableAll()`, `CreateExtension({ Name, Hooks = { Enabling, Enabled, Disabling, Disabled } })`.
- Per CLAUDE.md, build keyboard + mouse first; gamepad/touch inputs come later.
