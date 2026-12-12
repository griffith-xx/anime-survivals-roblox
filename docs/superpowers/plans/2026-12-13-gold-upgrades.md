# Gold and Permanent Upgrades Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A run collects Gold (shown with flying coins), saves it when the run ends, and the lobby sells permanent upgrades for it.

**Architecture:** The rules are a pure module (`Shared/Upgrades`) over a data table (`Config/Upgrades`). `PlayerDataService` owns the saved Gold and levels. A new run service, `RewardService`, turns the run clock and kill count into each player's Gold and saves it through a payout hook on `RunDirectorService`, so no service dependency loops back.

**Tech Stack:** Luau, OwlKnit 1.1.2, OwlData (ProfileStore), stud-ui kit (`Shared/KitUI`), Lune specs, Rojo.

**Spec:** `docs/superpowers/specs/2026-12-13-gold-upgrades-design.md`

## Global Constraints

- The server decides every amount of Gold, every price and every level. A client sends only an upgrade id.
- Gold of a run: `floor((floor(seconds / 6) + floor(kills / 10)) * (1 + goldBonus))`. `kills` is the party's; a destroyed grave is not a kill.
- Saved only when the run ends, or for one player when they press the Lobby button. A disconnect saves nothing.
- Prices of levels 1 to 5: `50, 100, 200, 350, 500`. Upgrade ids `Hp`, `Might`, `Haste`, `Swift`, `Greed` are saved: never rename them.
- Per level: `Hp` +10 max HP, `Might` +0.04 damage, `Haste` -0.03 cooldown, `Swift` +0.02 speed, `Greed` +0.10 Gold.
- Player hooks run before `OwlInit` (MISTAKE.md 3). Per-frame work uses `{ Interval = 0 }` (MISTAKE.md 2). Per-run state does not go in a per-character hook (MISTAKE.md 4).
- `--!strict` only in pure files. Run `selene src` and `stylua src` before every commit.
- Branch `feature/gold-upgrades` from `develop`. Ask the user to stop `rojo serve` before any `git checkout`, and to start it again after. Never start it. Never push.
- Ask the user before changing anything in Studio or pressing Play. `StudioMode` stays `Run` unless the owner agrees to change it for the lobby checks, and is set back afterwards.

## Review Focus

- Saved data with an unknown upgrade id, a level above 5 or a non-number: ignored or clamped, never an error (Task 1).
- `Buy` with a number, `nil` or a made-up id: refused, nothing changes (Task 1).
- The player's data loads after the character has spawned: the run still starts with a full bar at the upgraded max HP (Task 3).
- Reset Character or a revive: max HP stays upgraded, revive gives half of it (Task 3).
- Lobby button pressed twice, or a failed teleport followed by a wipe: the same Gold is not added twice (Task 4).

---

### Task 1: Upgrade rules

**Files:**
- Create: `src/ReplicatedStorage/Shared/Config/Upgrades.luau`, `src/ReplicatedStorage/Shared/Upgrades.luau`, `tests/Upgrades.spec.luau`
- Modify: `src/ReplicatedStorage/Shared/Config/init.luau` (next to where `Config.Kits` is required)

**Interfaces:**
- Produces `Config.Upgrades = { Prices: {number}, Rows: { [id]: { Name: string, Stat: string, PerLevel: number, Order: number, Info: string, Icon: string } } }` and `Config.Gold = { SecondsPer = 6, KillsPer = 10 }` (the latter in `init.luau`).
- `Stat` values: `hp`, `damage`, `cooldown`, `speed`, `gold`. `Order` 1 to 5 in the order of Global Constraints. `Name` of `Greed` is `"Gold"`, of `Hp` is `"HP"`. Icons reuse `Config.Items`: Hp → Guard, Might, Haste, Swift → their own, Greed → Magnet. `Config/Upgrades.luau` requires nothing, so the spec can load it.
- Produces `Shared/Upgrades` (`--!strict`):
  - `level(levels: { [string]: any }, id: string, prices: { number }): number`, whole, 0 to `#prices`
  - `price(level: number, prices: { number }): number?`, price of the next level, nil at the top
  - `buy(gold: number, levels, id: any, rows, prices): (number?, number?)`, new Gold and new level, or nil when refused; changes nothing itself
  - `bonus(levels, rows, prices): { [string]: number }`, per `Stat`
  - `add(a: { [string]: number }?, b: { [string]: number }?): { [string]: number }`, a new table with the sums
  - `earned(seconds: number, kills: number, goldBonus: number, gold: { SecondsPer: number, KillsPer: number }): number`

- [ ] **Step 1: Make the branch** (ask the user to stop `rojo serve` first)

Run: `git checkout -b feature/gold-upgrades develop`

- [ ] **Step 2: Write `tests/Upgrades.spec.luau`**

```lua
local Upgrades = require("../src/ReplicatedStorage/Shared/Upgrades")
local cfg = require("../src/ReplicatedStorage/Shared/Config/Upgrades")

local rows, prices = cfg.Rows, cfg.Prices
local gold = { SecondsPer = 6, KillsPer = 10 }
local function near(a, b)
	return math.abs(a - b) < 1e-9
end

assert(Upgrades.price(0, prices) == 50 and Upgrades.price(4, prices) == 500, "price of the next level")
assert(Upgrades.price(5, prices) == nil, "no price at the top")

assert(Upgrades.level({}, "Might", prices) == 0, "not bought is 0")
assert(Upgrades.level({ Might = 9 }, "Might", prices) == 5, "clamped to the top")
assert(Upgrades.level({ Might = -2 }, "Might", prices) == 0, "clamped to 0")
assert(Upgrades.level({ Might = "3" }, "Might", prices) == 0, "not a number is 0")

local left, level = Upgrades.buy(50, {}, "Might", rows, prices)
assert(left == 0 and level == 1, "exactly enough buys")
assert(Upgrades.buy(49, {}, "Might", rows, prices) == nil, "too little Gold")
assert(Upgrades.buy(9999, { Might = 5 }, "Might", rows, prices) == nil, "already at the top")
for _, id in { "Nope", "Prices", 1, true } do
	assert(Upgrades.buy(9999, {}, id, rows, prices) == nil, "unknown id " .. tostring(id))
end
assert(Upgrades.buy(9999, {}, nil, rows, prices) == nil, "no id")

local b = Upgrades.bonus({ Hp = 5, Might = 2, Haste = 5, Swift = 1, Greed = 3, Old = 4 }, rows, prices)
assert(b.hp == 50 and near(b.damage, 0.08) and near(b.cooldown, -0.15), "bonus per stat")
assert(near(b.speed, 0.02) and near(b.gold, 0.3), "bonus per stat, unknown id skipped")

local sum = Upgrades.add({ damage = 0.15 }, { damage = 0.08, hp = 10 })
assert(near(sum.damage, 0.23) and sum.hp == 10, "kit and upgrade bonus add up")
assert(next(Upgrades.add(nil, nil)) == nil, "nothing adds to nothing")

assert(Upgrades.earned(0, 0, 0, gold) == 0, "nothing")
assert(Upgrades.earned(59, 9, 0, gold) == 9, "whole steps only")
assert(Upgrades.earned(60, 100, 0, gold) == 20, "time and kills")
assert(Upgrades.earned(600, 600, 0.5, gold) == 240, "Gold bonus")
assert(Upgrades.earned(60, 0, 0.3, gold) == 13, "Gold bonus without rounding loss")

print("Upgrades ok")
```

- [ ] **Step 3: Run it and see it fail**

Run: `lune run tests/Upgrades.spec`
Expected: an error that `Shared/Upgrades` cannot be found.

- [ ] **Step 4: Write the config and the module** to the interfaces above. `earned` adds `1e-6` before the last `floor`.

- [ ] **Step 5: Check**

Run: `lune run tests/Upgrades.spec` then `selene src` and `stylua src`
Expected: `Upgrades ok`, no lint errors.

- [ ] **Step 6: Commit** (include the spec and this plan)

```bash
git add src/ReplicatedStorage/Shared tests/Upgrades.spec.luau docs/superpowers
git commit -m "feat: rules for Gold and permanent upgrades"
```

---

### Task 2: Saved Gold and levels

**Files:**
- Modify: `src/Server/ServerScriptService/Services/Common/PlayerDataService.luau`

**Interfaces:**
- Consumes: `Config.Upgrades`, `Upgrades.buy`.
- Produces: Client Properties `Gold` (number, starts 0) and `Upgrades` (`{ [id]: level }`, starts `{}`); `PlayerDataService.Client:Buy(plr, upgradeId: string?): boolean`; `PlayerDataService:UpgradeLevels(plr): { [string]: number }` (empty until loaded); `PlayerDataService:AddGold(plr, amount: number): boolean` (false when the data is not loaded).

- [ ] **Step 1: Add the fields.** `schema.Gold = 0` and `schema.Upgrades = {}`; read them with `or 0` and `or {}` for older saves; publish both in `_publish`. Write `Upgrades` by cloning the table, changing it and setting the whole of `"Upgrades"`, so a save without the field works.
- [ ] **Step 2: Add `Buy`.** Lobby only (the same `Mode` check as `Equip`). No yield between reading Gold and writing both values. The existing `TypeChecker.args("string?")` and rate limiter cover it.
- [ ] **Step 3: Add `UpgradeLevels` and `AddGold`.** `AddGold` also updates the `Gold` Property.
- [ ] **Step 4: Add the Studio attributes**, next to `StudioGrant`: `StudioGold` (number, added on load) and `StudioUpgradeLevel` (number, sets every upgrade to that level, clamped by `Upgrades.level`). Both only when `RunService:IsStudio()`.
- [ ] **Step 5: Check and commit.** `selene src`, `stylua src`.

```bash
git commit -am "feat: save Gold and upgrade levels; buy in the lobby"
```

---

### Task 3: Upgrades apply in a run

**Files:**
- Modify: `Services/Run/LoadoutService.luau`, `Services/Run/PartyService.luau`, `Client/StarterPlayerScripts/Controllers/Run/HudController.luau`

**Interfaces:**
- Consumes: `Upgrades.bonus`, `Upgrades.add`, the profile field `Upgrades`.
- Produces: `LoadoutService:MaxHp(plr): number` (`Config.Player.MaxHp` until loaded); Client Property `PartyService.MaxHp` (starts `Config.Player.MaxHp`).

- [ ] **Step 1: LoadoutService.** In `OwlOnProfileLoaded`, pass `Upgrades.add(kit.Bonus, upgradeBonus)` to `Loadout.new` (`Loadout.mods` already ignores `hp` and `gold`). Keep `maxHp[plr] = Config.Player.MaxHp + (upgradeBonus.hp or 0)` in a module-level table, cleared on removing.
- [ ] **Step 2: PartyService.** Keep `self._max[plr]`. At the top of `_tick`, before the `IsActive` return, sync each tracked player: when `LoadoutService:MaxHp(plr)` differs, add the difference to the HP of a living player, then update `_max`, `_shown`, `Hp` and `MaxHp`. `_revive` uses `self._max[plr] * Config.Party.ReviveHp`. Clear `_max` in `OwlOnPlayerRemoving`.
- [ ] **Step 3: HUD.** The bar is `hp / maxHp`, with both values observed, so either may arrive first.
- [ ] **Step 4: Studio check** (ask first). Set `StudioUpgradeLevel = 5`, press Play in a run.
  Expected: `MaxHp` is 150 and the bar is full; Reset Character keeps the HP and max; walk speed is 1.10 times the default.
- [ ] **Step 5: Check and commit.** Remove the attribute, run `selene src` and `stylua src`.

```bash
git commit -am "feat: permanent upgrades apply in a run"
```

---

### Task 4: Gold of a run

**Files:**
- Create: `Services/Run/RewardService.luau`
- Modify: `Services/Run/EnemyService.luau` (`_strike`, `OwlInit`), `Services/Run/RunDirectorService.luau`

**Interfaces:**
- `EnemyService:Kills(): number` and `EnemyService:TakeCoinSpots(): { number }` (x, z pairs, emptied by the call). In `_strike`, a spot is recorded for each counted kill whose running number is a multiple of `Config.Gold.KillsPer`.
- `RunDirectorService:PlayedSeconds(): number`, `Elapsed()` minus what `StudioStartAt` skipped. `RunDirectorService:OnPayout(hook: (Player) -> ())`; hooks live in a module-level list. `EndRun` calls them for every player, `Client.Leave` for the caller before the teleport, each in `pcall` with a `warn`.
- `RewardService` (Dependencies `RunDirectorService`, `EnemyService`, `PlayerDataService`): Client Property `Gold` (this run, per player, starts 0); Client Signal `Coins` (flat x, z pairs).

- [ ] **Step 1: EnemyService and RunDirectorService** as above.
- [ ] **Step 2: RewardService.** Every 0.2 s: set each player's `Gold` to `Upgrades.earned(PlayedSeconds, Kills, goldBonus, Config.Gold)` when it changed, and `FireAll` the coin spots when there are any. The payout hook computes the total again, adds `total - paid[UserId]` through `AddGold`, and records `paid` only when `AddGold` returns true. There is no payout on `PlayerRemoving`.
- [ ] **Step 3: Studio check** (ask first). Play a run until the party dies.
  Expected: the server log shows one Gold amount per player that matches the formula; `PlayerDataService`'s `Gold` rises by it once, and not before the run ends. Calling `Leave` twice from a Client script adds nothing the second time.
- [ ] **Step 4: Check and commit.** `selene src`, `stylua src`.

```bash
git add src && git commit -m "feat: a run collects Gold and saves it when it ends"
```

---

### Task 5: Coins and counter

**Files:**
- Create: `Controllers/Run/CoinController.luau`
- Modify: `Controllers/Run/HudController.luau`, `Shared/Config/init.luau`

**Interfaces:**
- Consumes: `RewardService.Coins`, `RewardService.Gold`, `RunDirectorService.Paused`.
- Produces: `Config.CoinFx = { Max = 30, Seconds = 0.6, Color = Color3.fromRGB(255, 200, 40) }`, `Config.Sound.Coin = ""`.

- [ ] **Step 1: CoinController.** For each spot, a small anchored gold disc (parts, no collision or query) pops up from the ground and flies to the local character's root in `Seconds`; it is drawn at progress 1 and destroyed on the next frame (MISTAKE.md 14). At most `Max` at once; extra spots are skipped. Coins stand still while the run is paused. When `Config.Sound.Coin` is not empty, play it on arrival from a `Sound` in `SoundService`, so the SFX switch mutes it.
- [ ] **Step 2: HUD counter** `Gold 12` under the run clock, in the clock's style, created after the end overlay so it stays readable on the end screen.
- [ ] **Step 3: Studio check** (ask first). Expected: a coin flies from a far kill to the player; the counter matches the server; with 150 enemies the frame rate with and without coins is the same within noise (MISTAKE.md 5).
- [ ] **Step 4: Check and commit.**

```bash
git add src && git commit -m "feat: coins fly to the player and a run Gold counter"
```

**Owner's sound:** when the file arrives, upload it with `scripts/upload_asset.py`, record it in `scripts/ASSETS.md`, and set `Config.Sound.Coin`. The plan does not wait for it.

---

### Task 6: Upgrades window

**Files:**
- Create: `Controllers/Lobby/UpgradeController.luau`

**Interfaces:**
- Consumes: `PlayerDataService.Gold`, `.Upgrades`, `:Buy(id)`; `Config.Upgrades`; `Upgrades.level`, `Upgrades.price`.

- [ ] **Step 1: Load the `stud-ui` skill**, then build the controller on the pattern of `KitController.luau`: `K.tile(hud, "Upgrades", { slot = 4, ... })` under Maps with the Might icon, and a `K.window` with a `K.list`.
- [ ] **Step 2: Rows.** First a row `Gold: N`. Then one row per upgrade in `Order`: icon, name, detail `Lv n/5` and the effect per level, and an action button with the price. `kind = "off"` when Gold is short; at level 5 the button reads `MAX`. Rebuild when either Property changes.
- [ ] **Step 3: Studio check** (ask first, including for `StudioMode = "Lobby"`). With `StudioGold = 200`: buy Might twice.
  Expected: Gold 200 → 150 → 50, level 2, the next button greyed. The tile is on screen on a phone size in the Device Simulator. Restore `StudioMode = "Run"`.
- [ ] **Step 4: Check and commit.**

```bash
git add src && git commit -m "feat: upgrades window in the lobby"
```

---

### Task 7: Final checks and docs

**Files:**
- Modify: `GAME_DESIGN.md`, `DEVELOPMENT.md`

- [ ] **Step 1: Run every spec.**

Run: `for f in tests/*.spec.luau; do lune run "${f%.luau}" || echo "FAIL $f"; done`
Expected: no `FAIL` line.

- [ ] **Step 2: Read a clean Play** (ask first) in both modes. Expected: no new warning at start (MISTAKE.md 9).
- [ ] **Step 3: Docs.** GAME_DESIGN.md: Gold, the five upgrades, the counter on the HUD (it replaces "currency is not shown"), luck and Gems still not built. DEVELOPMENT.md: `StudioGold`, `StudioUpgradeLevel`, `Config/Upgrades`.
- [ ] **Step 4: Commit.**

```bash
git commit -am "docs: Gold and permanent upgrades"
```
