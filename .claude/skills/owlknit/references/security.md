# Security: Middleware, RateLimiter, TypeChecker

Source: `docs/security/` (middleware, rate-limiter, type-checker).

## Middleware

Every incoming request cascades through middleware before reaching the Service method:

```
Global (Owl.Start / Owl.Config.GlobalMiddleware)
 → Service (CreateService Middleware.Inbound)
 → Remote (CreateSignal/CreateProperty inbound)
 → Service method
```

A middleware is `(plr: Player, args: {any}) -> (boolean, ...any)`. `true` passes on; `false, "reason"` rejects. The first rejection stops everything after it. `Outbound` has the same signature and cascade, for logging/transforming/validating values on the way out.

```luau
Owl.Start({
	GlobalMiddleware = { Inbound = { Owl.Util.RateLimiter.perPlayer(30, 1, "Global") } },
}):catch(warn)
-- or before Start: Owl.Config.GlobalMiddleware = { Inbound = {...}, Outbound = {} }

local S = Owl.CreateService({
	Name = "SecureService",
	Middleware = { Inbound = { function(plr, args)
		if plr:GetAttribute("IsBanned") then return false, "Player is banned." end
		return true
	end } },
	Client = {},
})
```

Global = uniform baseline; per-Service = checks relevant to that Service only (stacked on top of global).

## RateLimiter (`Owl.Util.RateLimiter`)

Sliding window: counts calls in the last `window` seconds, rejects at `maxCalls`.

| Shortcut | Meaning | Penalties |
|---|---|---|
| `perPlayer(max, window, label)` | individual limit | off |
| `global(max, window, label)` | shared across all players | off |
| `strict(max, window, label)` | per-player + low-threshold penalties | on |

`strict(3, 1, label)` → kick after 5 violations, 60s ban after 10. Use for purchases, saves, combat.

Opt-in penalties on the others via a 4th arg:
```luau
Owl.Util.RateLimiter.perPlayer(10, 1, "CombatService", {
	enabled = true, warnThreshold = 3, kickThreshold = 8, banThreshold = 15,
	banDuration = 60, kickMessage = "...", banMessage = "...",
})
```
Violations are cumulative across windows (resetting the window does not reset the count). Full constructor: `RateLimiter.new({ maxCalls, window = 1, global = false, warnCooldown = 5, label, penalty = {...} })`.

## TypeChecker (`Owl.Util.TypeChecker`)

Schema syntax:

| Syntax | Example | Meaning |
|---|---|---|
| simple | `"string"` | non-nil string |
| optional | `"number?"` | number or nil |
| union | `"string\|number"` | either |
| optional union | `"Part\|Model?"` | Part, Model or nil |
| Roblox instance | `"BasePart"` | `IsA` |
| Roblox type | `"Vector3"` | `typeof ==` |
| table | `{ x = "number", y = "number?" }` | typed fields |
| array | `{ __array = "string" }` | every value matches |
| nested | `{ pos = { x = "number" } }` | any depth |
| literal | `true`, `42`, `"hello"` | strict equality |
| any | `"any"` | anything |

- `TypeChecker.args(s1, s2, ...)` — Inbound middleware, one schema per argument (after `plr`).
- `TypeChecker.returns(...)` — Outbound; catches server bugs (unexpected nil) before they reach the client.
- `TypeChecker.validate(value, schema)` → `ok, err` for internal data.
- `TypeChecker.compile(schema)` → reusable checker; compile once at module load for hot paths.

## Stack order

```luau
Middleware = { Inbound = {
	RateLimiter.strict(3, 1, "ShopService"), -- cheap rejection first
	TypeChecker.args("string", "number"),
} }
```
Rate-limit before type-checking — no reason to validate a request that is about to be dropped.
