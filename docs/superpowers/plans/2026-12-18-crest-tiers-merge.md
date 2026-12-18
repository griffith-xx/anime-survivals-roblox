# Crest Copies, Tiers and Merge Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A player owns copies of each crest per tier (Basic, Gold, Rainbow, Secret), merges 100 copies of one tier into 1 copy of the next, equips a (crest, tier), and sees it all in an icon-grid Crests window.

**Architecture:** The rules are pure functions in `Shared/Crest.luau` (Lune spec first). `PlayerDataService` keeps the saved counts, sells and merges on the server and publishes a `Copies` Property; `LoadoutService` scales the crest's bonus by the tier. `CrestController` only draws state and sends intent.

**Tech Stack:** Luau, OwlKnit 1.1.2 (Services and Controllers, OwlData with ProfileStore), `Shared/KitUI`, Lune specs, selene, StyLua, Python (openpyxl) for the sheet.

**Spec:** [docs/superpowers/specs/2026-12-18-crest-tiers-merge-design.md](../specs/2026-12-18-crest-tiers-merge-design.md)

## Global Constraints

- Tiers in order: `Basic`, `Gold`, `Rainbow`, `Secret`. Multipliers `Basic = 1, Gold = 2, Rainbow = 3, Secret = 5` (proposals). `MergeCost = 100` copies of one tier for 1 of the next. Secret is the top tier.
- Merging is one crest only: 100 `Gun` Basic give `Gun` Gold. No random result, no mixing crests.
- A crest is bought with Gold any number of times, 500 each for the Gun Crest, still only once its weapon is unlocked. The free Starter crest has no price.
- The saved key `Crests` stays. `Crests[id]` is `{ [tier]: count }`; an old value `true` reads as `{ Basic = 1 }` and is rewritten only when that crest changes. New key `EquippedTier`. Never wipe or bulk-migrate a save.
- A free crest always counts as at least 1 Basic copy, so equipping never fails.
- The server decides copies, merges and what is equipped; the client sends intent only. Every Client method validates its arguments and the Service keeps its rate limit (Properties count against it, MISTAKE.md 26).
- `Shared/Crest.luau` stays `--!strict` and pure (no Roblox, no OwlKnit). New Lune tests use `assert(cond, "message")`.
- Tabs, a search box, a merge animation and items or weapons that change with tier are out of scope.
- Work on branch `feature/crest-tiers` cut from `develop`. Claude never starts `rojo serve`. Before `git checkout` ask the owner to stop it, afterwards to start it and reconnect Studio. Run `selene src` and `stylua src` before every commit, and commit only when the owner asks.
- Studio changes and any Play need the owner's OK first. A playtest reads and writes the owner's real saved data.

## Review Focus

- An old save (`Crests.Broken = true`, `Equipped = "Broken"`, no `EquippedTier`) must load and equip Starter at Basic. Pinned in Task 1.
- A merge with 99 copies, at Secret, for an unknown tier, an unknown or unowned crest, or done twice in a row with only 100 copies must change nothing. Pinned in Task 1.
- Buying a crest the player owns only at Gold (no Basic) must add a Basic copy and keep the Gold one. Pinned in Task 1.
- `Equip` and `MergeCrest` called with a non-string, a tier the player has no copy of, or a crest not in Config must return false and change nothing. Pinned in Task 2.
- A merge that uses up the equipped copies must move the equipped tier to the new one, and a fast double click on Merge must not merge twice. Pinned in Task 2 and Task 3.

## File Structure

- Modify `src/ReplicatedStorage/Shared/Crest.luau`: all rules (copies, give, merge, view, bonusAt, resolveEquipped, validate).
- Modify `tests/Crest.spec.luau`: the spec for them.
- Modify `src/ReplicatedStorage/Shared/Config/init.luau`, `Config/Crests.luau`, `src/Server/ServerScriptService/Main.server.luau`: `Config.CrestTiers` replaces `Config.Tiers` and the rows' `Tier`.
- Modify `src/Server/ServerScriptService/Services/Common/PlayerDataService.luau`, `Services/Run/LoadoutService.luau`: saved data, Properties, buy, merge, equip, loadout.
- Modify `src/Client/StarterPlayerScripts/Controllers/Lobby/CrestController.luau`: the grid window.
- Modify `scripts/make_game_sheets.py`, regenerate `spreadsheets/GameData.xlsx`; modify `GAME_DESIGN.md`, `DEVELOPMENT.md`.

---

### Task 1: Pure rules, config and Lune spec

**Files:**
- Modify: `src/ReplicatedStorage/Shared/Crest.luau`, `src/ReplicatedStorage/Shared/Config/init.luau:171`, `src/ReplicatedStorage/Shared/Config/Crests.luau`, `src/Server/ServerScriptService/Main.server.luau:49-55`
- Test: `tests/Crest.spec.luau`

**Interfaces:**
- Produces (all in `Shared/Crest.luau`; `tiers` is `Config.CrestTiers`):
  - `export type Copies = { [string]: number }`, `export type Owned = { [string]: boolean | Copies }`, `export type TierRules = { Order: { string }, Mult: { [string]: number }, MergeCost: number }`. `Row` loses `Tier`.
  - `Crest.copiesOf(owned: Owned, id: string, tiers: TierRules): Copies`: the stored counts as a fresh table; `true` gives `{ Basic = 1 }`; missing gives `{}`.
  - `Crest.copies(owned, id: string, tier: string, crests, tiers): number`: stored count, but at least 1 for a free crest at the first tier; 0 for an id missing from `crests`.
  - `Crest.owns(owned, id, crests): boolean`: free, or any stored value that is not nil or false, and the id is in `crests`.
  - `Crest.view(owned, crests, tiers): { [string]: Copies }`: every owned crest in `crests` with its counts above 0 (the free floor included); nothing for an id missing from `crests`.
  - `Crest.newProfile(crests, tiers): { Crests: { [string]: Copies }, Equipped: string, EquippedTier: string }`: each free crest `{ Basic = 1 }`, the first free id equipped at the first tier.
  - `Crest.resolveEquipped(owned, equipped: string?, tier: string?, crests, tiers): (string, string)`: the pair when it has a copy; else the same crest at the first tier when it has a copy; else the first free crest at the first tier.
  - `Crest.buy(owned, id: string?, gold: number, crests, weapons: { string }): number?`: same signature; no longer refuses an owned crest. Still nil for no price, a free crest, an unknown id, a locked weapon or too little Gold.
  - `Crest.give(owned, id, tier: string, n: number, tiers): Copies`: the crest's new counts (a fresh table, the input is not changed).
  - `Crest.nextTier(tier: string, tiers): string?`
  - `Crest.merge(owned, id, tier: string, crests, tiers): (Copies?, string?)`: the crest's new counts and the next tier, or nil. It uses the stored count, not the free floor.
  - `Crest.bonusAt(bonus: { [string]: number }?, tier: string, tiers): { [string]: number }`: each stat times `tiers.Mult[tier]`; `{}` for nil.
  - `Crest.validate(crests, rules)`: `rules.tiers` is now a `TierRules`.
- Produces: `Config.CrestTiers` (below); `Config.Tiers` is removed.

- [ ] **Step 0: Branch.** Ask the owner to stop `rojo serve`, run `git checkout -b feature/crest-tiers develop`, ask them to start it again and reconnect Studio.

- [ ] **Step 1: Update the spec's fixtures and write the failing tests** in `tests/Crest.spec.luau`. Remove `Tier = "Basic"` from every row and from `bad()`'s copy, delete the "unknown tier is refused" case, change `rules.tiers` to the `tiers` table below, update `newProfile`, `resolveEquipped` and `buy` cases to the new signatures, and replace the "owned already" buy case with the repeat-buy case. Add:

```lua
local tiers = {
	Order = { "Basic", "Gold", "Rainbow", "Secret" },
	Mult = { Basic = 1, Gold = 2, Rainbow = 3, Secret = 5 },
	MergeCost = 100,
}

assert(Crest.copies({ Pistol = true }, "Pistol", "Basic", crests, tiers) == 1, "an old true is one Basic copy")
assert(Crest.copies({ Pistol = true }, "Pistol", "Gold", crests, tiers) == 0, "and no Gold copy")
assert(Crest.copies({}, "Alpha", "Basic", crests, tiers) == 1, "a free crest is always one Basic copy")
assert(Crest.copies({ Alpha = { Basic = 0 } }, "Alpha", "Basic", crests, tiers) == 1, "the floor holds at 0")
assert(Crest.copies({ Pistol = { Basic = 7 } }, "Pistol", "Basic", crests, tiers) == 7, "stored copies")
assert(Crest.copies({ Gone = { Basic = 3 } }, "Gone", "Basic", crests, tiers) == 0, "an id removed from Config")
assert(Crest.owns({ Pistol = { Gold = 1 } }, "Pistol", crests), "only Gold copies still own the crest")

local p = Crest.newProfile(crests, tiers)
assert(p.Crests.Alpha.Basic == 1 and p.Equipped == "Alpha" and p.EquippedTier == "Basic", "new profile")

local id, tier = Crest.resolveEquipped({ Pistol = { Gold = 1 } }, "Pistol", "Gold", crests, tiers)
assert(id == "Pistol" and tier == "Gold", "an owned pair is kept")
id, tier = Crest.resolveEquipped({ Pistol = { Basic = 2 } }, "Pistol", "Gold", crests, tiers)
assert(id == "Pistol" and tier == "Basic", "no Gold copy: the same crest at Basic")
id, tier = Crest.resolveEquipped({}, "Pistol", "Gold", crests, tiers)
assert(id == "Alpha" and tier == "Basic", "not owned: the first free crest")
id, tier = Crest.resolveEquipped({ Broken = true }, "Broken", nil, crests, tiers)
assert(id == "Broken" and tier == "Basic", "an old save with no EquippedTier")

local given = Crest.give({ Pistol = true }, "Pistol", "Basic", 1, tiers)
assert(given.Basic == 2, "an old true becomes a table and gets the copy")
local before = { Pistol = { Basic = 1 } }
Crest.give(before, "Pistol", "Gold", 1, tiers)
assert(before.Pistol.Gold == nil, "give does not change its input")

local merged, nextTier = Crest.merge({ Pistol = { Basic = 250 } }, "Pistol", "Basic", crests, tiers)
assert(merged and merged.Basic == 150 and merged.Gold == 1 and nextTier == "Gold", "100 Basic make 1 Gold")
assert(Crest.merge({ Pistol = { Basic = 99 } }, "Pistol", "Basic", crests, tiers) == nil, "99 is not enough")
assert(Crest.merge({ Pistol = { Secret = 500 } }, "Pistol", "Secret", crests, tiers) == nil, "Secret is the top")
assert(Crest.merge({ Pistol = { Basic = 100 } }, "Pistol", "Mythic", crests, tiers) == nil, "unknown tier")
assert(Crest.merge({ Gone = { Basic = 100 } }, "Gone", "Basic", crests, tiers) == nil, "unknown crest")
assert(Crest.merge({}, "Pistol", "Basic", crests, tiers) == nil, "not owned")
assert(Crest.merge({ Alpha = { Basic = 100 } }, "Alpha", "Basic", crests, tiers), "a free crest merges real copies")
assert(Crest.merge({ Alpha = { Basic = 1 } }, "Alpha", "Basic", crests, tiers) == nil, "the free floor never counts")
local once = Crest.merge({ Pistol = { Basic = 100 } }, "Pistol", "Basic", crests, tiers) :: any
assert(Crest.merge({ Pistol = once }, "Pistol", "Basic", crests, tiers) == nil, "a second merge has no copies left")

assert(Crest.buy({ WhipCrest = { Gold = 1 } }, "WhipCrest", 999, shop, unlocked) == 699, "a crest owned at Gold is sold again")
assert(Crest.give({ WhipCrest = { Gold = 1 } }, "WhipCrest", "Basic", 1, tiers).Gold == 1, "and keeps its Gold copy")

assert(Crest.bonusAt({ speed = 0.1 }, "Gold", tiers).speed == 0.2, "Gold doubles the bonus")
assert(Crest.bonusAt({ speed = 0.1 }, "Basic", tiers).speed == 0.1, "Basic keeps it")
assert(next(Crest.bonusAt(nil, "Gold", tiers)) == nil, "no bonus stays none")

local view = Crest.view({ Pistol = { Gold = 1, Basic = 0 }, Gone = true }, crests, tiers)
assert(view.Alpha.Basic == 1 and view.Pistol.Gold == 1 and view.Pistol.Basic == nil and view.Gone == nil, "view")

local function badTiers(change: (t: any) -> ()): boolean
	local t = { Order = { "Basic", "Gold" }, Mult = { Basic = 1, Gold = 2 }, MergeCost = 100 }
	change(t)
	return not pcall(Crest.validate, crests, { weapons = rules.weapons, items = rules.items, stats = rules.stats, tiers = t, itemSlots = 6, maxLevel = rules.maxLevel })
end
assert(not badTiers(function() end), "good tiers pass")
assert(badTiers(function(t) t.MergeCost = 1 end), "a merge cost under 2 is refused")
assert(badTiers(function(t) t.Mult.Gold = nil end), "a tier with no multiplier is refused")
assert(badTiers(function(t) t.Mult.Gold = 0 end), "a multiplier of 0 is refused")
```

- [ ] **Step 2: Run it and see it fail.** Run: `lune run tests/Crest.spec`. Expected: FAIL (an assert or "attempt to call a nil value" for `Crest.copies`).

- [ ] **Step 3: Implement the functions above in `Shared/Crest.luau`** with the signatures in Interfaces. `copiesOf` is the one place that reads the legacy `true`; every other function goes through it. `validate` drops the row `Tier` check and checks `tiers`: `Order` is not empty, every tier has a number `Mult` above 0, `MergeCost` is a whole number of 2 or more.

- [ ] **Step 4: Config.** In `Config/init.luau` replace line 171 (`Config.Tiers = ...`) with

```lua
Config.CrestTiers = {
	Order = { "Basic", "Gold", "Rainbow", "Secret" },
	Mult = { Basic = 1, Gold = 2, Rainbow = 3, Secret = 5 }, -- the bonus of a crest is times this (proposals)
	MergeCost = 100, -- copies of one tier for 1 of the next (owner, 2026-12-18)
}
```

In `Config/Crests.luau` delete `Tier = ...` from both live rows, update the header comment (a crest is one row, its tier is `Config.CrestTiers`), and delete `Tier = ...` in the parked rows, adding to Gale's comment that its Gold look is now the Gold tier of a crest. In `Main.server.luau` pass `tiers = Config.CrestTiers`.

- [ ] **Step 5: Run every spec and the linters.** Run: `for f in tests/*.spec.luau; do lune run "${f%.luau}" || break; done`, then `selene src` and `stylua src`. Expected: every spec prints its `... ok` line, selene reports 0 errors, stylua leaves the files formatted.

- [ ] **Step 6: Commit** (only when the owner asks): `git add tests/Crest.spec.luau src/ReplicatedStorage/Shared src/Server/ServerScriptService/Main.server.luau && git commit -m "feat: crest copies, tiers and merge rules"`.

Do not Play between Task 1 and Task 2: the Service still calls the old `Crest` signatures.

---

### Task 2: Server, saved data and loadout

**Files:**
- Modify: `src/Server/ServerScriptService/Services/Common/PlayerDataService.luau` (header comment `:18-23`, Properties `:34-44`, `ownedIds` `:63-73`, `_publish` `:104-115`, schema and `StudioGrant` `:117-130`, `BuyCrest`/`Equip` `:270-311`), `src/Server/ServerScriptService/Services/Run/LoadoutService.luau:51-57`

**Interfaces:**
- Consumes: everything in Task 1's Interfaces.
- Produces (Client side of `PlayerDataService`):
  - Properties `Copies` (`{ [crestId]: { [tier]: count } }`, from `Crest.view`) in place of `Owned`, and `EquippedTier` (string, `""` until loaded). `Equipped` stays.
  - `BuyCrest(plr, crestId: string?): boolean` (unchanged signature, now repeatable).
  - `Equip(plr, crestId: string?, tier: string?): boolean`.
  - `MergeCrest(plr, crestId: string?, tier: string?): boolean`.

- [ ] **Step 1: Properties and middleware.** Replace `Owned` with `Copies = Owl.CreateProperty({})`, add `EquippedTier = Owl.CreateProperty("")`, change the Inbound check to `TypeChecker.args("string?", "string?")`, and change the comment about the Property count to 9 (limit stays 12). Update the header comment: `Crests` is id to tier to count, plus `EquippedTier`. Delete `ownedIds`.

- [ ] **Step 2: Publish and schema.** `_publish` sets `Copies` from `Crest.view(profile:Get("Crests") or {}, Config.Crests, Config.CrestTiers)` and `Equipped` and `EquippedTier` from `Crest.resolveEquipped(...)`; its print line includes the tier. The schema comes from `Crest.newProfile(Config.Crests, Config.CrestTiers)`.

- [ ] **Step 3: Studio grant.** `StudioGrant` keeps its crest id and now also reads the number attribute `StudioGrantCopies` (default 1, whole number, at least 1): `profile:Set("Crests." .. grant, Crest.give(owned, grant, Config.CrestTiers.Order[1], copies, Config.CrestTiers))`.

- [ ] **Step 4: `BuyCrest`.** After `Crest.buy` returns the Gold left, set `Gold` and `Crests.<id>` to `Crest.give(owned, id, Basic, 1, tiers)`, then publish `Gold` and `Copies`. Nothing yields between reading and writing (keep that comment).

- [ ] **Step 5: `Equip` and `MergeCrest`.** Both are lobby only, return false when `crestId` or `tier` is not a string, the profile is missing, or the crest is not in `Config.Crests`. `Equip` also needs `Crest.copies(...) >= 1` for the pair, then sets `Equipped` and `EquippedTier` and publishes both. `MergeCrest` calls `Crest.merge`; on nil it returns false and changes nothing. Otherwise, in one step with no yield: set `Crests.<id>` to the new counts, and if the pair equipped before the merge is `(crestId, tier)` and `Crest.copies` of that pair is now 0, set `EquippedTier` to the next tier. Publish `Copies`, `Equipped`, `EquippedTier`.

- [ ] **Step 6: `LoadoutService`.** In `OwlOnProfileLoaded` take `local id, tier = Crest.resolveEquipped(profile:Get("Crests") or {}, profile:Get("Equipped"), profile:Get("EquippedTier"), Config.Crests, Config.CrestTiers)` and give `Loadout.new` the bonus `Crest.bonusAt(crest.Bonus, tier, Config.CrestTiers)` in place of `crest.Bonus`. Add the tier to the print line. Check that `Upgrades.add` accepts the table `bonusAt` returns.

- [ ] **Step 7: Lint.** Run: `selene src` and `stylua src`. Expected: 0 errors.

- [ ] **Step 8: Studio check (ask the owner first; Play reads their real data).** With Workspace attributes `StudioGrant = Gun`, `StudioGrantCopies = 100`, `StudioGold = 60000`: Play, read the Output. Expected: no error or warning at startup (no rate-limit line), `[PlayerDataService] loaded ... equipped=Broken tier=Basic`. Then from a Client `execute_luau` script call the remotes under `ReplicatedStorage.OwlKnit.Comm.PlayerDataService` (`Owl_RF`, named by `OwlShared.HashName`): `MergeCrest("Gun", "Basic")` is true and `Copies.Gun` is `{ Gold = 1 }` (Basic 100 minus 100 is 0, which `Crest.view` leaves out), a second call is false, `MergeCrest("Gun", "Secret")` and `MergeCrest(5, "Basic")` are false, `Equip("Gun", "Rainbow")` is false, `Equip("Gun", "Gold")` is true. Then equip Gun Gold, start a run and read the `Stats` panel or `LoadoutService` print: move speed +20%.

- [ ] **Step 9: Commit** (only when the owner asks): `git commit -m "feat: save crest copies, buy again, merge and equip by tier"`.

---

### Task 3: The Crests window as an icon grid

**Files:**
- Modify: `src/Client/StarterPlayerScripts/Controllers/Lobby/CrestController.luau` (rewrite `rebuild`, `shownIds` and `details`; keep `round`, `place`, `text`, the colours, the tile at the end and the `BannerWindow` frame)

**Interfaces:**
- Consumes: Properties `Copies`, `Equipped`, `EquippedTier`, `Gold`, `Missions` of `PlayerDataService` (`:Observe`); methods `BuyCrest(id)`, `Equip(id, tier)`, `MergeCrest(id, tier)`; `Crest.bonusAt`, `Crest.bonusLines`, `Crest.nextTier`; `Config.CrestTiers`, `Config.Crests`, `K.list`, `K.icon`, `K.label`, `K.button`.
- Produces: nothing other code uses.

- [ ] **Step 1: Layout.** Inside `window.Body` keep the `YOUR CRESTS` heading and Gold pill. Left (x 0.02 to 0.62, y 0.1 to 0.99) a scrolling grid: a `UIGridLayout` of 4 columns of square cells (the Backpack's `UIAspectRatioConstraint` on the layout) whose canvas follows `AbsoluteContentSize` as the old list does. Right (x 0.64 to 0.98) the selected tile's card in `PANEL` with `EDGE`.

- [ ] **Step 2: Tiles.** One `TextButton` per (crest, tier). A tile exists when the player has copies of that tier, and also for the first tier when the crest has a `Price` (a dimmed tile with the price and a coin instead of `xN`, the weapon-locked crests too, with `LOCKED`). Order: the crests as `shownIds` orders them, then tiers in `Config.CrestTiers.Order`. A tile is a dark box (`Color3.fromRGB(0, 20, 34)`), the crest icon (`crest.Icon or weapon icon`) at about 80%, a rounded `UIStroke` of thickness 3 in the tier colour (`TIER_COLOR`; Rainbow uses a `UIGradient` of seven `ColorSequenceKeypoint`s on the stroke), `x{count}` top right (role `small`), and a gold `EQUIPPED` strip at the bottom of the equipped (crest, tier). The selected tile needs a visibly different edge (your call, check it in a capture).

- [ ] **Step 3: Card.** The icon, the name, the tier word in its colour, `details(crest, tier)` (weapon, starts with, bonus through `Crest.bonusLines(Crest.bonusAt(...), Config.Items)`), `Copies: n`, and the buttons: `EQUIP` or `EQUIPPED` (only with at least 1 copy), `{Price} Gold` on a first-tier tile of a crest for sale with its weapon unlocked (`off` kind when Gold is short), `MERGE {n} / {MergeCost}` to the next tier (`off` until `n >= MergeCost`, absent at the top tier). A locked crest shows `To unlock: ...` as the old card did. Selection is kept by `id .. ":" .. tier`; first selection is the equipped pair; when the selected tile disappears after a merge, select the same crest at the next tier.

- [ ] **Step 4: Wiring.** `Observe` on `Copies`, `Equipped`, `EquippedTier`, `Gold` and `Missions` store the value and call `rebuild`. Buttons call `:catch(warn)` like the old ones. The client sends only the ids and the tier.

- [ ] **Step 5: Lint.** Run: `selene src` and `stylua src`. Expected: 0 errors. Check each Roblox constructor's argument types by reading (`ColorSequence.new`, `UDim2`, MISTAKE.md 33).

- [ ] **Step 6: Studio check (ask the owner first).** Attributes `StudioGrant = Gun`, `StudioGrantCopies = 250`, `StudioGold = 60000`. Play and open the Crests tile. Expected, with a `screen_capture` of the window: Starter (Basic, `x1`, equipped), Gun Basic `x250` with a white edge, and nothing overlapping or cut off (MISTAKE.md 29). Select Gun Basic: Merge shows `250 / 100` and is on. Press it twice quickly: Gun Basic `x150`, Gun Gold `x1` (a second quick press cannot take more than the copies allow). Press it again: `x50`. Equip Gun Gold: its tile gets the `EQUIPPED` strip and the card says move speed +20%. Press Buy on Gun Basic: `x51`, Gold down 500. Read the Output: no error or warning. Close and reopen the window: the same state.

- [ ] **Step 7: Commit** (only when the owner asks): `git commit -m "feat: Crests window as a tier grid with merge"`.

---

### Task 4: Sheet and docs

**Files:**
- Modify: `scripts/make_game_sheets.py:155-179`, regenerate `spreadsheets/GameData.xlsx`; `GAME_DESIGN.md` (Meta progression, Crests bullets and the Unlocking text about crest tiers), `DEVELOPMENT.md` (the Crests bullet and the `StudioGrant` bullet)

- [ ] **Step 1: Sheet.** `crests()` no longer reads `Tier` (the rows have none): drop that column from the header and the row. Add a sheet `Crest tiers` with a row per tier: tier, bonus multiplier, copies needed to merge into it from the tier below. Read them from `Config/init.luau` with a regex on `Mult = { ... }` and `MergeCost = ...`, as the script already reads other Config files.

- [ ] **Step 2: Run it.** Run: `python scripts/make_game_sheets.py`. Expected: prints `saved ...GameData.xlsx`, and the Crests sheet has no Tier column and Crest tiers has 4 rows.

- [ ] **Step 3: Docs.** In `GAME_DESIGN.md` describe: a crest has copies per tier, 100 copies of one tier merge into 1 of the next (same crest, bonus times 1, 2, 3, 5), crests can be bought again with Gold, the Starter crest cannot be merged until boxes exist, the window is a tier grid; the Gale line no longer says "Gold tier" as a row property. In `DEVELOPMENT.md` update the Crests bullet (`Config.CrestTiers`, `Crest.merge`, saved shape) and add `StudioGrantCopies` to the `StudioGrant` bullet. Mark the design doc `Status: approved` and built.

- [ ] **Step 4: Final check.** Run: `for f in tests/*.spec.luau; do lune run "${f%.luau}" || break; done`, `selene src`, `stylua src`. Expected: all pass, no changes from stylua.

- [ ] **Step 5: Commit** (only when the owner asks): `git commit -m "docs: crest tiers and merge, sheet"`.

---

## Self-review notes

- Spec coverage: copies and tiers (Tasks 1, 2), merge (1, 2, 3), buy again (1, 2, 3), equip by tier and tier-scaled bonus (1, 2), old saves (1), grid window and card (3), `StudioGrantCopies` (2), sheet and docs (4). Non-goals are in Global Constraints.
- Names used across tasks: `Crest.copiesOf`, `copies`, `owns`, `view`, `newProfile`, `resolveEquipped`, `buy`, `give`, `nextTier`, `merge`, `bonusAt`; Properties `Copies`, `EquippedTier`; methods `BuyCrest`, `Equip`, `MergeCrest`; `Config.CrestTiers`.
