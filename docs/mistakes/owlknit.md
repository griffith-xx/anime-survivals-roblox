# Mistakes: OwlKnit and Services

Entry numbers are the same as in [MISTAKE_INDEX.md](../../MISTAKE_INDEX.md). Add a new entry here and in the index.

## 2. `Scheduler:OnRender(fn)` ran once

- **What happened:** Plan text said to run per-frame work with `Owl.Util.Scheduler:OnRender`. Without options the task is cancelled after its first run.
- **Fix:** Every per-frame call passes `{ Interval = 0 }`.
- **How to avoid:** Task functions in OwlScheduler are one-shot unless they have an `Interval`. `Every(n, fn)` and `Until(fn)` set one for you; `Add`, `NextFrame`, `OnRender` and `Defer` do not. Read `drainQueue` in `OwlScheduler.lua` when in doubt.

## 3. OwlKnit player and character hooks run before `OwlInit`

- **What happened:** `HudController:OwlOnLocalPlayerReady` read `self.PartyService`, set in `OwlInit`, and failed with "attempt to index nil". The server hooks (`OwlOnCharacterAdded`) are wired the same way.
- **Fix:** The HUD is built in `OwlStart`, which runs after every module has been initialised.
- **How to avoid:** In a hook, do not use anything `OwlInit` sets. Build UI and connect events in `OwlStart`, or create the state at module level. A render callback that reads the field later is safe.

## 4. A respawn reset a player's HP and revived the dead

- **What happened:** `OwlOnCharacterAdded` fires on every respawn and set HP to max and `alive = true`. Esc > Reset Character healed a player or brought back a downed one. A reviewer found it by reading; a live Studio run confirmed it (dead with `WalkSpeed` 0, then after Reset the bar was full and `WalkSpeed` 16).
- **Fix:** HP is per run, not per character. It is set only the first time. A respawned downed player gets `WalkSpeed` 0 again. `Humanoid.Died` counts as HP 0.
- **How to avoid:** Per-run state does not belong in a per-character hook. For every death or damage rule, test Reset Character and falling off the map.

## 9. A service-level TypeChecker also rejected the client's property read

- **What happened:** Every Play logged `Inbound validation failed ... Expected number, got nil`, and a client never received the starting value of `LevelUpService.Choosing`. The M4 check passed because later changes of the property still arrived.
- **Why:** OwlKnit applies `Middleware.Inbound` of a service to every remote of that service. A client reads a Property by firing its remote with no arguments, so `TypeChecker.args("number")` dropped it.
- **Fix:** `TypeChecker.args("number?")`, and `Choose` refuses `nil` itself.
- **How to avoid:** In a service that has a Property or Signal beside a Client method, the type schema must also accept the empty call. Read the console of a clean Play: any warning at startup is a finding.

## 11. OwlKnit does not start when a player is already in the server

- **What happened:** The first L2 Studio Play had no pads and no HUD. The server log showed `OwlServer:195: attempt to call a nil value`.
- **Why:** `setupPlrTokens` in OwlKnit 1.1.2 calls `owl._GetPlrToken`, which the package never defines. The line runs only for players who are in the server when `Owl.Start` is called. L2 made a Studio server wait for the first player before starting, so it always ran. The plan had checked that the player hooks handle such players, not the rest of `Start`.
- **Fix:** `Main.server.luau` sets `Owl._GetPlrToken = Owl.GetPlrToken` before `Owl.Start`.
- **How to avoid:** Anything that delays `Owl.Start` changes what the framework meets. Press Play and read the server console right after such a change, before building the next task on it.

## 26. A new Property hit the Service's rate limit

- **What happened:** A lobby Play logged `hit rate limit on "PlayerDataService" - 4/4 in 1.0s`. The Service went from 3 Properties to 5 and its limit stayed at 4 requests a second.
- **Why:** A client reads every Property by sending its remote once, and a Service's `Middleware.Inbound` applies to those reads too (see 9). The read over the limit is dropped, so that value can stay at its default.
- **Fix:** `RateLimiter.perPlayer(12, 1)`.
- **How to avoid:** When a Property is added to a Service with a rate limit, count its Properties against the limit and read the console of a clean Play.

## 27. A Studio test attribute applied one Play late

- **What happened:** `StudioUpgradeLevel` was written to the profile in `Data.Load(...):andThen`, but `LoadoutService` had already made the loadout from the old levels. The first Play ran without the upgrades.
- **Why:** OwlData calls the `OwlOnProfileLoaded` hooks before the load promise resolves.
- **Fix:** The override runs on the `Data.ProfileLoaded` signal, which fires before the hooks.
- **How to avoid:** To change a profile before Services read it, use `Data.ProfileLoaded`, not the promise. Check a new test attribute on its first Play, with a value that differs from the saved one.

## 34. A method was hidden by a table field of the same name

- **What happened:** In a Play, Arcane Missiles and Spirit Owl drew nothing and the console repeated `attempt to call a table value` from `WeaponFxController`.
- **Why:** `OwlInit` sets `self._missiles = {}` (the missiles in flight) and the controller also had a method `WeaponFxController:_missiles(...)`. An instance field wins over the class method, so `self:_missiles(...)` called the table. The same was true for `_owls`. No spec or lint can see it, and it was never run before the owner's Play.
- **Fix:** The methods are now `_launchMissiles` and `_callOwls`.
- **How to avoid:** Before adding a method to a Controller, search it for `self._<name> =`. A field that holds a list takes the plural name, so a method takes a verb (`_launchMissiles`). Run every new look once and read the console, as in 33.

## 35. A new config key was read as another weapon's flag

- **What happened:** After the Prism Beam rework, `/give PrismBeam` played the sound but drew no beam. The client got `{ dx, dz, length }`, the swing of Red's bolt, and `_prism` stopped on `for i = 1, swing[4]` (nil).
- **Why:** The new key `Fan = 25` (degrees between beams) has the same name as the flag `Fan = true` of Kunai Fan. In `WeaponService._fire` the `elseif def.Fan` branch comes before `elseif def.Beam`, so Prism Beam was fired as a kunai volley and its beam never started. Specs only read the config text and the pure `Beam` module, so none could see the branch taken.
- **Fix:** The key is `Spread`.
- **How to avoid:** `_fire` picks a behaviour by the first config key it finds. Before adding a key to a weapon, search `def.<Key>` in `WeaponService` and pick a name no branch uses. After a rework, give the weapon once and read the console.

## 36. A property the docs call writable stopped a whole controller

- **What happened:** The first lobby Play logged `The current thread cannot set 'DevEnableMouseLockOption' (lacking capability RobloxScript)` and neither the dash nor the double jump worked.
- **Why:** `Player.DevEnableMouseLock` is documented with write security `None`, but a game script cannot set it. The line stood at the top of `MovementController:OwlStart`, so the error skipped everything after it. selene and the specs cannot see it.
- **Fix:** The line is gone. The dash has since moved from Shift to Q, so shift lock needs no handling.
- **How to avoid:** Run every new controller once and read the console. Do not trust a property's documented security without that run.
