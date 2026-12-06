# Components

Source: `docs/components/` (introduction, creating-a-component, extensions, api-reference).

A Component binds logic to **tagged Roblox instances** (CollectionService). Services are singletons; Components are one instance per tagged object, each with its own state. Tag added → created; tag removed or instance destroyed → `Destroy()` then `_trove:Destroy()`. Never call `Component.new()` per instance or clean up manually.

```luau
local Component = require(Owl.OwlComponent)   -- docs also show Owl.Util.Component

local EnemyComponent = Component.new({
	Tag = "Enemy",                -- required
	Type = "Server",              -- required: "Server" | "Client" | "Shared"
	Ancestors = { workspace },    -- optional whitelist; empty = anywhere
	Extensions = { LogExtension },-- optional
})

function EnemyComponent:Construct()  -- once, on tag; read Attributes, init state (self.Instance available)
function EnemyComponent:Start()      -- right after; connect events; add to self._trove
function EnemyComponent:Destroy()    -- extra cleanup; _trove destroyed automatically after
```

Start monitoring with `EnemyComponent:Watch()` (from a Service's `OwlStart`; `Owl.Start()` also does it automatically when `Type` matches the current context). `Watch()` from the wrong side for a `Server`/`Client` type is a no-op + warning.

## Accessing

| Call | Result |
|---|---|
| `:Get(instance)` | Component or nil (nil if not tagged or `Construct` not finished) |
| `:GetAll()` | all active Components of this type |
| `:WaitFor(instance, timeout?)` | Promise resolving when ready — use right after tagging instead of looping `:Get` |
| `Component.GetAllOfType(class)` | all active of a class, across Services |
| `:Stop()` | stop monitoring, destroy all active |
| `.Added` | Signal `(instance, comp)`, fires after `Start()` |
| `.Removed` | Signal `(instance)` |

## Extensions

Cross-cutting behavior (logging, analytics, debug) without touching the Component class. Hooks in order: `Constructing`, `Constructed`, `Starting`, `Started`, `Stopping` (before Destroy), `Stopped` (after Destroy). Each receives `comp`. An extension that throws is caught and warned; others still run.

```luau
local LogExtension = Component.CreateExtension({
	Name = "Logger",
	Hooks = { Constructed = function(comp) print(comp.Instance.Name, "constructed") end },
})
```

Pitfalls: read Attributes in `Construct`, connect in `Start`; don't hold references to the Component after `Removed`.
