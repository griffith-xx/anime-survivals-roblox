# Charm System and Player Data Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A player's data (charms owned, charm equipped) is saved with OwlData and ProfileStore, the lobby has a window to equip a charm, and a run starts with the equipped charm's weapon, starting items and stat bonus. The first charm is **Broken Charm**: free for everyone, Katana, item Guard at level 1, +15% Might.

**Architecture:** A pure `Shared/Charm.luau` (profile defaults, fallback, validation, bonus text) and `Loadout.new/mods` taking a charm bonus are specced with Lune first. A `PlayerDataService` in a new `Services/Common` folder (loaded by `Main.server` in both modes) loads and releases the profile and exposes `Equip`. In a run, `LoadoutService` builds a player's loadout in `OwlOnProfileLoaded`, and `RunDirectorService` counts a player as arrived only once the character and the loadout exist. A Lobby `CharmController` shows the window.

**Tech Stack:** Luau, OwlKnit 1.1.2 (Services, Controllers, OwlData with ProfileStore), the stud-ui kit, Rojo, Lune for specs, selene, StyLua, Roblox Studio MCP for playtests.

**Spec:** [docs/superpowers/specs/2026-12-10-charm-system-design.md](../specs/2026-12-10-charm-system-design.md). Read it with this plan: it holds the rules and the owner's decisions.

## Global Constraints

- Reply to the owner in Thai; code, commands, paths and errors stay as they are (CLAUDE.md).
- The server is authoritative: the client sends intent only (`Equip(charmId)`); every Client-callable method has a TypeChecker and a RateLimiter (DEVELOPMENT.md, Security). A service that has a Property beside a method must accept the empty call: `TypeChecker.args("string?")`, and the method refuses `nil` itself (MISTAKE.md 9).
- `--!strict` only in pure files with no OwlKnit (`Charm.luau` is one; `Loadout.luau` already is). `Shared` modules do not require one another.
- New spec asserts carry a message: `assert(cond, "message")`. Old asserts are left alone.
- Player hooks run before `OwlInit` (MISTAKE.md 3): per-player state is module level; UI is built in `OwlStart`.
- Per-run state does not belong in a per-character hook (MISTAKE.md 4): the loadout is made once per player, not per character.
- Store name is `Config.Data.StoreName = "PlayerData_dev"` until the owner says to go live.
- Stat keys are the ones of `Loadout.neutral()`: `damage` (Might), `cooldown` (Haste), `pickup` (Magnet), `speed` (Swift), `size` (Reach), `armor` (Guard). A charm bonus is in the unit of `Items.PerLevel` (0.15 = +15%), no cap.
- Run `selene src` and `stylua src` before every commit. Commit and push only when the owner asks. Claude never starts `rojo serve`.
- A playtest, and any change made in Studio through MCP, needs the owner's yes first. A playtest reads and writes the owner's real save data. `StudioMode` stays as the owner set it (DEVELOPMENT.md). Studio has data store API access off, so data lives for one Play session only.
- Test values put into `Config` are never committed: restore with `git checkout -- <file>` and confirm with `git diff` (MISTAKE.md 5).

## Review Focus

- The saved `Equipped` id names a charm that is no longer in `Config.Charms`, or one the player does not own: the run uses the free charm and does not error (Task 2 spec).
- The charm's Might bonus and the item Might add up (0.15 + 0.15 = 1.30), in either order of arrival (Task 1 spec).
- A charm row that starts a run with more items than `Config.Loadout.ItemSlots`, an item above its max level, an unknown weapon, item or bonus stat, or no free charm at all stops the server at start (Task 2 spec).
- `Equip` with `nil`, a number, a table, an unknown id, an unowned id, or called in a run server returns false and changes nothing (Task 5 Studio check).
- A player whose data has not loaded yet while the run is already going has no weapons, no level-up offers, no chest upgrades and neutral mods, and gets a loadout the moment the data loads (Task 4 Studio check; the consumers all test for a missing loadout today).

---

### Task 1: Charm bonus in Loadout

**Files:**
- Modify: `src/ReplicatedStorage/Shared/Loadout.luau` (type `Loadout`, `Loadout.new`, `Loadout.mods`)
- Test: `tests/Loadout.spec.luau`

**Interfaces:**
- Produces: `Loadout.new(startWeapons: { string }, startItems: { [string]: number }?, bonus: { [string]: number }?): Loadout`; the table gains `bonus: { [string]: number }` (an empty table when none was given). `Loadout.mods(l, items)` returns `1 + l.bonus[stat] + sum(item PerLevel * level)` per stat; a bonus key that is not a stat is ignored.

- [ ] **Step 1: Write the failing tests** at the end of `tests/Loadout.spec.luau` (they use the local `items` table already defined there):
  - `"a charm bonus raises its stat from the start"`: `Loadout.mods(Loadout.new({}, nil, { damage = 0.15 }), items).damage` is 1.15 (within 1e-9) and `.cooldown == 1`.
  - `"the charm bonus and the item Might add up"`: `Loadout.new({}, { Might = 1 }, { damage = 0.15 })` gives `damage` 1.30; after `Loadout.grant(l, "item", "Might", 6, 5)` it gives 1.45.
  - `"a charm item is a normal held item"`: `Loadout.new({ "Katana" }, { Guard = 1 }, { damage = 0.15 })` has `#l.items == 1`, `Loadout.mods(...).armor` is 0.92, and `Loadout.levelOf(l, "item", "Guard") == 1`.
  - `"no bonus behaves as before"`: `Loadout.new({ "Bolt" }).bonus` is an empty table and `Loadout.mods` of it equals `Loadout.neutral()` per key.
  - `"an unknown bonus key is ignored"`: `Loadout.mods(Loadout.new({}, nil, { nonsense = 5 }), items)` has `damage == 1` and no `nonsense` key.

- [ ] **Step 2: Run to verify failure**

Run: `lune run tests/Loadout.spec`
Expected: FAIL (a `bonus` field is nil, or the new asserts fail).

- [ ] **Step 3: Implement** in `Loadout.luau`: add `bonus: { [string]: number }` to `export type Loadout`; `Loadout.new` stores `bonus = bonus or {}` (copy the table); `Loadout.mods` adds `l.bonus[stat]` to a stat only when `mods[stat] ~= nil`, before the items loop. Update the comment above `Loadout.neutral` to name the third term.

- [ ] **Step 4: Run to verify pass**

Run: `lune run tests/Loadout.spec`
Expected: PASS (exit 0, no assert output). Also run `lune run tests/Evolution.spec` (it builds loadouts) and expect PASS.

- [ ] **Step 5: Commit** (when the owner asks), after `selene src` and `stylua src`: `feat: charm bonus term in Loadout.new and Loadout.mods`.

---

### Task 2: Pure charm rules (`Shared/Charm.luau`)

**Files:**
- Create: `src/ReplicatedStorage/Shared/Charm.luau` (`--!strict`, no Roblox, no requires)
- Test: `tests/Charm.spec.luau` (require style as in `tests/Loadout.spec.luau`)

**Interfaces:**
- Produces:
  - `export type Row = { Name: string, Tier: string, Free: boolean?, Weapon: string, Items: { [string]: number }?, Bonus: { [string]: number }? }`
  - `Charm.freeIds(charms: { [string]: Row }): { string }`: ids with `Free = true`, sorted alphabetically.
  - `Charm.newProfile(charms): { Charms: { [string]: boolean }, Equipped: string }`: every free id owned, `Equipped` is the first free id.
  - `Charm.resolveEquipped(owned: { [string]: boolean }, equipped: string?, charms): string`: `equipped` when it exists in `charms` and `owned[equipped]` is true, else the first free id.
  - `Charm.bonusLines(bonus: { [string]: number }?, items: { [string]: { Stat: string, PerLevel: number } }): { string }`: one line per stat, sorted by stat key, `"+15% Might"` (the percent is `math.floor(math.abs(v) * 100 + 0.5)`, the name is the id of the item whose `Stat` matches; a stat no item has is skipped).
  - `Charm.validate(charms, rules: { weapons: { [string]: any }, items: { [string]: any }, stats: { [string]: any }, tiers: { string }, itemSlots: number, maxLevel: (id: string) -> number })`: asserts, with a message naming the charm id, that each row has a `Name`, a `Tier` listed in `rules.tiers`, a `Weapon` in `rules.weapons`, every `Items` id in `rules.items` with a level from 1 to `rules.maxLevel(id)`, no more `Items` than `rules.itemSlots`, every `Bonus` key in `rules.stats` with a number value, and that at least one row is `Free`.

- [ ] **Step 1: Write the failing tests** in `tests/Charm.spec.luau`, with a local `charms` table of three rows (`Broken` free with `Items = { Guard = 1 }` and `Bonus = { damage = 0.15 }`, `Pistol` not free, `Alpha` free with no items):
  - `freeIds` returns `{ "Alpha", "Broken" }`.
  - `newProfile` has `Charms.Alpha` and `Charms.Broken` true, `Charms.Pistol` nil, `Equipped == "Alpha"`.
  - `resolveEquipped`: owned and known returns it (`{ Broken = true, Pistol = true }`, `"Pistol"` gives `"Pistol"`); not owned (`"Pistol"` with only `Broken` owned) gives the first free id; unknown id (`"Gone"`) gives the first free id; `nil` gives the first free id.
  - `bonusLines({ damage = 0.15 }, items)` is `{ "+15% Might" }`; `bonusLines({ cooldown = -0.08 }, items)` is `{ "+8% Haste" }`; `bonusLines(nil, items)` and `bonusLines({ nonsense = 1 }, items)` are empty.
  - `validate` passes for the good table, and `pcall` of it returns false for each of: unknown weapon, unknown item, item level 0, item level above `maxLevel`, 7 items with `itemSlots = 6`, bonus key not in `stats`, tier `"Mythic"`, no free row.

- [ ] **Step 2: Run to verify failure**

Run: `lune run tests/Charm.spec`
Expected: FAIL (module not found).

- [ ] **Step 3: Implement** `Charm.luau` with the signatures above. `freeIds` uses `table.sort`; `bonusLines` iterates the sorted stat keys so the output order is stable.

- [ ] **Step 4: Run to verify pass**

Run: `lune run tests/Charm.spec`
Expected: PASS.

- [ ] **Step 5: Commit** (when the owner asks), after `selene src` and `stylua src`: `feat: pure charm rules with spec`.

---

### Task 3: Config and PlayerDataService

**Files:**
- Create: `src/ReplicatedStorage/Shared/Config/Charms.luau`
- Modify: `src/ReplicatedStorage/Shared/Config/init.luau` (add `Config.Charms`, `Config.Data`, and `Config.Tiers`)
- Modify: `src/Server/ServerScriptService/Main.server.luau`
- Create: `src/Server/ServerScriptService/Services/Common/PlayerDataService.luau`

**Interfaces:**
- Consumes: `Charm.newProfile`, `Charm.resolveEquipped`, `Charm.validate` (Task 2).
- Produces:
  - `Config.Charms = require(script.Charms)`; rows: `Broken = { Name = "Broken Charm", Tier = "Basic", Free = true, Weapon = "Katana", Items = { Guard = 1 }, Bonus = { damage = 0.15 } }` and `Pistol = { Name = "Pistol Charm", Tier = "Basic", Weapon = "Pistol" }` (not free, no items, no bonus; comment that it is a test row and the first thing a gacha box will roll).
  - `Config.Data = { StoreName = "PlayerData_dev" }`, `Config.Tiers = { "Basic", "Gold", "Rainbow", "Secret" }`.
  - `PlayerDataService.Client.Owned` (Property, array of owned charm ids, sorted), `PlayerDataService.Client.Equipped` (Property, string, `""` until loaded), `PlayerDataService.Client:Equip(plr, charmId: string?): boolean`.
  - Profile keys: `Charms` (id to true) and `Equipped` (string), as `Charm.newProfile` returns them.

- [ ] **Step 1: Add the config.** Create `Config/Charms.luau` and the two `Config` entries above (their comments say where the numbers come from: owner, 2026-12-10). Do not remove `Config.Loadout.Start` yet (Task 4).

- [ ] **Step 2: Validate at start.** In `Main.server.luau`, after `Config.validate()`, call `Charm.validate(Config.Charms, { weapons = Config.Weapons, items = Config.Items, stats = Loadout.neutral(), tiers = Config.Tiers, itemSlots = Config.Loadout.ItemSlots, maxLevel = Config.maxLevel })`. Also `assert(type(Config.Data.StoreName) == "string" and #Config.Data.StoreName > 0, ...)`. Validation lives here, not in `Config.validate`, because `Config` is a `Shared` module and may not require `Charm` (my call; the spec said `Config.validate`).

- [ ] **Step 3: Load both service folders.** In `Main.server.luau`, set `Owl.Config.Data.Backend = "ProfileStore"` before `Owl.Start` (`Owl.Start({ Data = ... })` is ignored, `.claude/skills/owlknit/references/owldata.md`), and add `Owl.AddServices(script.Parent.Services.Common)` beside the existing `AddServices` for the mode folder.

- [ ] **Step 4: Implement `PlayerDataService`** in `Services/Common/PlayerDataService.luau`:
  - `OwlOnPlayerAdded(plr)`: `Owl.Util.Data.Load(plr, { storeName = Config.Data.StoreName, schema = Charm.newProfile(Config.Charms) })`; on success run `_ready(plr, profile)`, on `:catch` `warn` and `plr:Kick("Could not load your data. Please rejoin.")`. A rejection because the player already left is not a problem (kicking a gone player does nothing).
  - `_ready(plr, profile)`: in Studio only (`RunService:IsStudio()`), if `workspace:GetAttribute("StudioGrant")` is a string that is a key of `Config.Charms`, `profile:Set("Charms." .. id, true)`. Then publish: `Owned:SetFor(plr, sortedIds)` and `Equipped:SetFor(plr, Charm.resolveEquipped(owned, profile:Get("Equipped"), Config.Charms))`. Print `[PlayerDataService] loaded user=<id> equipped=<id>`.
  - `OwlOnPlayerRemoving(plr)`: `Owl.Util.Data._ReleasePlayer(plr)`.
  - `Client:Equip(plr, charmId)`: returns false unless `ReplicatedStorage:GetAttribute("Mode") == "Lobby"`, `type(charmId) == "string"`, a profile is loaded (`Owl.Util.Data.Get(plr)`), `Config.Charms[charmId]` exists and `profile:Get("Charms." .. charmId) == true`; then `profile:Set("Equipped", charmId)`, `Equipped:SetFor(plr, charmId)`, return true. Middleware Inbound: `RateLimiter.perPlayer(4, 1, "PlayerDataService")` and `TypeChecker.args("string?")` (copy the pattern of `LevelUpService.luau:24-26`).

- [ ] **Step 5: Lint**

Run: `selene src` then `stylua src`
Expected: 0 errors (the 5 warnings in `KitUI.luau` are old).

- [ ] **Step 6: Studio check** (ask the owner first; with `StudioMode` as the owner has it). Press Play, read `get_console_output`: no errors or warnings except the known "ProfileStore: Roblox API services unavailable" line, the `[PlayerDataService] loaded user=... equipped=Broken` line appears once, `Owl Server started!` appears. With `StudioGrant = "Pistol"` set on Workspace first (owner OK), the Owned Property read from a Client `execute_luau` (remote under `ReplicatedStorage.OwlKnit.Comm.PlayerDataService.Owl_RP`, DEVELOPMENT.md "Driving a playtest") holds both ids. Remove the attribute afterwards.

- [ ] **Step 7: Commit** (when the owner asks): `feat: Config.Charms and PlayerDataService with ProfileStore`.

---

### Task 4: A run starts from the equipped charm

**Files:**
- Modify: `src/Server/ServerScriptService/Services/Run/LoadoutService.luau`
- Modify: `src/Server/ServerScriptService/Services/Run/RunDirectorService.luau` (`Dependencies`, `_tryStart`)
- Modify: `src/ReplicatedStorage/Shared/Config/init.luau` (remove `Config.Loadout.Start` and `StartItems`, and the `Config.Loadout.Start` loop in `Config.validate`)

**Interfaces:**
- Consumes: `Charm.resolveEquipped`, `Loadout.new(..., bonus)`, profile keys `Charms` and `Equipped` (Tasks 1 to 3).
- Produces: `LoadoutService:Get(plr)` is nil until the player's profile has loaded, then the loadout built from the resolved charm; it no longer depends on the character. `LoadoutService:Mods(plr)` unchanged (neutral while nil).

- [ ] **Step 1: LoadoutService.** Replace `OwlOnCharacterAdded` with `OwlOnProfileLoaded(plr, profile)`: if `loadouts[plr] == nil`, resolve the charm id with `Charm.resolveEquipped(profile:Get("Charms"), profile:Get("Equipped"), Config.Charms)`, build `Loadout.new({ row.Weapon }, row.Items, row.Bonus)` (not the fields shared with `Config`: `Loadout.new` already copies the items and the bonus) and call `self:_send(plr)`. The hook can run before the player's character exists and after the player has left: skip when `plr.Parent == nil`. Keep `OwlOnPlayerRemoving` as is. Print `[LoadoutService] loadout user=<id> charm=<id>`.

- [ ] **Step 2: RunDirectorService.** Add `"LoadoutService"` to a new `Dependencies` list of the service. In `_tryStart`, a player counts in `arrived` only when `plr.Character` exists and `self.LoadoutService:Get(plr)` is not nil (set `self.LoadoutService = Owl.GetService("LoadoutService")` in `OwlInit`). A player whose data failed is kicked and never arrives, so the existing `Config.Run.WaitSeconds` handling covers them.

- [ ] **Step 3: Remove the old start.** Delete `Start` and `StartItems` from `Config.Loadout` and the loop over `Config.Loadout.Start` in `Config.validate`. Grep `src` for `Loadout.Start` and `StartItems`: expect no hits.

- [ ] **Step 4: Lint**

Run: `selene src` then `stylua src`
Expected: 0 errors.

- [ ] **Step 5: Studio check** (ask the owner first; `StudioMode` = `Run`). Play and read the console: `[LoadoutService] loadout ... charm=Broken` appears before `[RunDirectorService] run started`; no error. From a Client `execute_luau`, read `LoadoutService`'s `Weapons` and `Items` Properties: `{ "Katana", 1 }` and `{ "Guard", 1 }`. On screen the HUD shows the Katana and the Guard icon; a Katana hit shows a damage number 15% above the number from the same hit with `Config.Charms.Broken.Bonus` emptied (restore with `git checkout -- src/ReplicatedStorage/Shared/Config/Charms.luau`). Take the item Might on a level-up (or give it with `Config.Charms.Broken.Items = { Guard = 1, Might = 1 }` as a test value): damage is 30% above base, not 15%. Late data: not testable in one Play; state it as unchecked.

- [ ] **Step 6: Commit** (when the owner asks): `feat: a run starts from the equipped charm`.

---

### Task 5: CharmController and the window

**Files:**
- Create: `src/Client/StarterPlayerScripts/Controllers/Lobby/CharmController.luau`

**Interfaces:**
- Consumes: `PlayerDataService` Properties `Owned`, `Equipped` and method `Equip` (Task 3), `Charm.bonusLines`, `Config.Charms`, `Config.Weapons`, `Config.Items`, the kit (`K.screen`, `K.window`, `K.list`, `K.row`, `K.tile`) through `GameStyle.use()` as `SettingsWindow.luau` does.
- Load the `stud-ui` skill first (DEVELOPMENT.md, UI) and read how `SettingsWindow.luau` builds its tile and window.

- [ ] **Step 1: Build the controller.** `Owl.CreateController({ Name = "CharmController" })`; `OwlInit` gets the service with `Owl.GetService("PlayerDataService")`; everything else is built in `OwlStart`. A "Charms" tile on its own HUD screen (below the Settings tile, `slot = 2`, an existing icon such as the weapon icon of the Katana; no new upload) opens a window with one row per id in `Owned`, in the order of the Property: charm `Name` with the tier colour from the kit palette, the weapon (`Name` and `Icon` from `Config.Weapons`), the starting items with their level, and the `Charm.bonusLines` text. The equipped row is marked and has no button; every other row has an "Equip" button that calls `Equip(id)` once and changes nothing by itself. The window rebuilds its rows when `Owned` or `Equipped` changes (`:Observe`), and shows a one-line "loading" row while `Equipped` is `""`.

- [ ] **Step 2: Lint**

Run: `selene src` then `stylua src`
Expected: 0 errors.

- [ ] **Step 3: Studio check** (ask the owner first; needs `StudioMode` = `Lobby`; set `StudioGrant = "Pistol"` on Workspace). Play, open the tile, `screen_capture`: Broken Charm shows Katana, Guard 1, "+15% Might", marked equipped; Pistol Charm shows the Pistol and an Equip button. Click Equip with real mouse input: the marks swap. From a Client `execute_luau`, fire the `Equip` remote with `nil`, `5`, `{}`, `"Nope"` and a not-owned id (remove `StudioGrant` and restart for that one): each returns false (or is dropped by the TypeChecker, with its warning) and the window is unchanged. Then set `StudioMode` back to what the owner had and remove `StudioGrant`.

- [ ] **Step 4: Commit** (when the owner asks): `feat: charm window in the lobby`.

---

### Task 6: Docs

**Files:**
- Modify: `GAME_DESIGN.md`, `DEVELOPMENT.md`

- [ ] **Step 1: GAME_DESIGN.md.** In "Meta progression", under Charms, add the owner's decision (2026-12-10): the first charm is Broken Charm, free, Basic, Katana, Guard at level 1, +15% Might; the stat model (stats start at 0, a charm bonus and the same item add to one stat, 6 item slots so the player chooses what to raise). Update the "Status" line: charms and saving are built, currencies, permanent upgrades and the gacha are not. Link the design doc.

- [ ] **Step 2: DEVELOPMENT.md.** Add: the `Services/Common` folder (loaded in both modes), the `PlayerData_dev` store name and how to go live, that a run starts from `Config.Charms` (a weapon test is a row in `Config/Charms.luau`, not `Config.Loadout.Start`), the `StudioGrant` Workspace attribute (Studio only), and the Studio limit that data lives for one Play session unless Game Settings, Security, Enable Studio Access to API Services is on. Change the `Config.validate` sentence that names `Loadout.Start`, and mention that `Main.server` also runs `Charm.validate`.

- [ ] **Step 3: Check** that `git diff` holds only intended changes and no `Config` test value; run every spec: `lune run tests/Loadout.spec`, `tests/Charm.spec`, `tests/Evolution.spec`. Expected: all PASS.

- [ ] **Step 4: Commit** (when the owner asks): `docs: charms and player data`.

---

## Self-review notes

- Spec coverage: Stats (Task 1), Data and Config.Charms (Tasks 2, 3), Server (Tasks 3, 4), `StudioGrant` (Task 3), Client (Task 5), Run (Task 4), Testing (each task), docs (Task 6). The spec's `PlayerDataService:GetCharm(plr)` is dropped: `LoadoutService` resolves the charm in its own `OwlOnProfileLoaded` from the same `Charm.resolveEquipped`, which needs no ordering between the two services (my call).
- Not verifiable here: a failed data load (the player is kicked), the lock hand-over on the lobby-to-run teleport (needs `StudioMode` removed and the place saved), saving across sessions (needs Studio API access), and a late-joining player in a running run.
