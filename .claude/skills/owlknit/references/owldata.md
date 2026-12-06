# OwlData (player persistence)

Source: `docs/owl-data/` (overview, architecture, profiles-and-sessions). Server only; hard-errors if reached from a client.

## Config

Access the module as `Owl.Util.Data` (server only; the docs call it `OwlData`).

**Verified against the installed 1.1.2 source — the docs are wrong here:** `Owl.Start({ Data = ... })` is silently ignored (`Owl.Start` only reads `Verbose`, `InitTimeout`, `StartTimeout`, `GlobalMiddleware`). Set the config on `Owl.Config.Data` *before* `Owl.Start()`:
```luau
Owl.Config.Data.Backend = "ProfileStore"
Owl.Config.Data.AutoSave = true
Owl.Config.Data.SaveInterval = 30 -- default is 60
```
Backends: `"ProfileStore"` (default choice; native session locking) or `"DataStore2"` (simulated lock via `storeName .. "_Locks"` store, 60s expiry). If the chosen adapter's library is missing, OwlData falls back to the other automatically — the Service-facing API is identical. On server close it runs `:SaveAll()` synchronously.

## Loading

Nothing loads or releases profiles on its own in 1.1.2 (despite the docs' "automatic" wording): call `Data.Load` yourself, typically from one Service's `OwlOnPlayerAdded` (kick on `:catch`), and call `Data._ReleasePlayer(plr)` in `OwlOnPlayerRemoving` (private-looking name, but it is the only release path; `BindToClose` handles shutdown saves). Re-check with `grep` in `Packages/.../Owl/OwlData/init.lua` if the package version changes.

```luau
OwlData.Load(plr, { storeName = "PlayerData_v1", schema = DEFAULT_SCHEMA, migrations = {...}? })
	:andThen(function(profile) end):catch(warn)
OwlData.Get(plr) -- OwlProfile? (nil if not loaded yet / player gone)
OwlData.Await(plr, timeout?) -- Promise, resolves when active
```
If the player leaves mid-load, the lock is released and the promise rejects cleanly. `migrations` is keyed by version number for upgrading old data shapes. Bump `storeName` suffix only for deliberate wipes.

Easiest pattern — the hook (runs in `task.spawn`):
```luau
function QuestService:OwlOnProfileLoaded(plr: Player, profile)
	local quests = profile:Get("Quests.InProgress")
end
```

## OwlProfile API (dot-notation keys like `"Stats.Level"`)

| Method | Notes |
|---|---|
| `Get(key)` | safe nested read |
| `GetAll()` | shallow copy |
| `Set(key, value)` | creates intermediate tables; notifies observers |
| `Update(key, fn(old) -> new)` | atomic read-modify-write |
| `Increment(key, n=1)` / `Decrement(key, n=1)` | throws if not a number |
| `Append(key, value)` | push to array |
| `Remove(key, value)` | remove all matches, re-index |
| `Observe(key, fn(new, old))` | returns `disconnect`; runs once deferred with current value; `"*"` observes all keys with `(key, new, old)` |
| `IsLoaded()` / `IsReleased()` | released profile access logs a security warning |

Prefer `Update`/`Increment` over get-then-set. Use `Observe` to mirror data into `leaderstats` or a Property for the client.

## Safety guarantees

Session locking prevents two servers holding a writable copy (anti-dupe). If the server loses lock ownership (network outage), the adapter cuts access and kicks the player rather than risk a bad write. Never cache `profile.Data` past release.
