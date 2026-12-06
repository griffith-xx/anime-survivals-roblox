# Addons

Source: `docs/owl-addons/` (overview, hooks-and-api). Addons extend the **framework** (analytics, debug overlays, auto-wrapping every Service's Client methods), not a single game feature. Works on server and client.

## Shape

A plain table with `Name` and `Hooks`; registered with `Owl.RegisterAddon(addon)` (must happen before `Owl.Start()`). ModuleScripts placed in `OwlKnit/Owl/Addons/` are auto-loaded by `Owl.Start()` (create the folder if missing) — note that folder lives inside the Wally package, so prefer registering from your own code (`Owl.RegisterAddon` before Start) to avoid edits being lost on package reinstall.

```luau
local EconomyAddon = {
	Name = "EconomyAddon", Version = "1.0.0", Author = "...", Description = "",
	OwlVersion = ">=1.1.2",
	Dependencies = {}, OptionalDependencies = { "AnalyticsAddon" }, -- ordering only if present
	Priority = 5, -- ascending: lowest fires first (opposite of many Roblox priority conventions)
	Hooks = {},
}
function EconomyAddon.Hooks.Init(self, owl) self.Trove = owl.Trove; self.Logger = owl.Logger end
function EconomyAddon.Hooks.OnFrameworkStarted(self) end
Owl.RegisterAddon(EconomyAddon)
return EconomyAddon
```

## Hooks (each individually `pcall`'d — one failing addon doesn't stop others)

| Hook | Args | Fires |
|---|---|---|
| `Init` | `(self, owl: AddonAPI)` | once per addon, dependency order, before any `OwlInit` |
| `OnServiceRegistered` | `(self, service)` | per `Owl.CreateService` |
| `OnControllerRegistered` | `(self, controller)` | per `Owl.CreateController` |
| `OnFrameworkStarting` | `(self)` | before the `OwlInit` phase |
| `OnFrameworkStarted` | `(self)` | after every `OwlStart` completes |
| `OnFrameworkDestroying` | `(self)` | on `Owl.Destroy()` |

(The docs' example misspells `OnServiceRegisted`; the real hook name is `OnServiceRegistered`.)

`Dependencies`/`OptionalDependencies` set **Init order** (topological sort); `Priority` sets **firing order of every hook after Init**.

## AddonAPI (`owl` in Init)

A scoped view of `Owl`: `owl.Trove` (addon-private Trove — clean up here), `owl.Logger` (prefixed `Addon.<Name>`; `.info(fmt, ...)`), plus everything on `Owl` (`CreateService`, `GetService`, `GetAddon`, `Reflection`, `Metrics`, `Config`, `Util`). `owl.GetProvider` is typed but **not implemented** — don't call it.

## Lookup & diagnostics

`Owl.GetAddon(name)`, `Owl.Reflection.GetAddons()` (names), `Owl.Reflection.GetAddonInfo(name)` → `{ Name, Version, Started, InitError? }`. Check `InitError` first when an addon didn't come up.
