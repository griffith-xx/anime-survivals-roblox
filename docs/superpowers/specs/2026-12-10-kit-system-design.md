# Kit system and player data: design

Status: draft for the owner's approval (2026-12-10). First slice of meta progression ("Meta progression" in [GAME_DESIGN.md](../../../GAME_DESIGN.md)).

## Intent

A kit is what a player equips before a run, instead of choosing a character. It decides the weapon the run starts with, may start the run with an item, and adds stat bonuses (GAME_DESIGN.md, Meta progression, "Kits"). The owner wants kits so that each player's runs can play differently, and so that the player has something to return for (GAME_DESIGN.md, Intent). Kits will later be rolled from gacha boxes; that is a separate project.

This slice builds what everything else stands on: saving player data, the kit data, the player's stats, equipping a kit in the lobby, and the run starting from the equipped kit.

Owner's decisions for this slice (2026-12-10):
- Every player starts with one free Basic kit that all players have: **Starter Kit**. It starts the run with the **Katana**, holds the item **Guard** from the start, and gives **+15% Might**.
- The save system is part of this work.
- Approach A below: player data is loaded in the lobby and in the run, and the run reads the equipped kit from it.
- **Stats:** every player has stats (Might, Magnet and the others) that start at 0. A kit adds to a stat from the first second of the run. The items are the same stats: picking the item Might adds to the same Might stat as the kit does. Only 6 item slots exist so that the player decides what to raise.

## Goals

- A player's data (kits owned, kit equipped) is saved and loaded with OwlData and ProfileStore, in the lobby and in the run server.
- A new player owns Starter Kit and has it equipped.
- One stat pool per player in a run: the value of a stat is its base (0 now; permanent upgrades will add to it later, GAME_DESIGN.md) plus the kit's bonus plus every held item that raises it. Weapons read the result as they do today.
- In the lobby a window lists the kits the player owns, shows each one's weapon, starting item and bonuses, and lets the player equip one. The window is built with the stud-ui kit (DEVELOPMENT.md, UI).
- A run starts with the equipped kit's weapon, starting items and stat bonuses, in place of `Config.Loadout.Start` and `StartItems`.
- The server decides everything: what is owned, what is equipped, what a run starts with. The client sends intent only (equip kit X).
- Adding a kit later (gacha box, purchase, mission) is one row in `Config.Kits` and a grant to the profile; no change to the run.

## Non-goals (this slice)

- Gacha boxes, purchases, odds, Robux. Kits other than the free one are not obtainable by play yet.
- Currencies (Gold, Gems), permanent upgrades, weapon unlock by play. `Config.Unlocked.Weapons` stays the placeholder it is.
- Showing the stats anywhere in the HUD.
- Saving the Music and SFX switches. They stay unsaved (see "My calls").
- Rejoining a run, maps, rewards at the end of a run.

## Anti-goals (a failure even if it technically works)

- The client decides what is owned or equipped, or what a run starts with.
- A bad data change wipes or corrupts a real player's save (the owner's real data is read and written by every Studio playtest, DEVELOPMENT.md, Testing).
- A player who cannot load their data is let into a run anyway with default data that then overwrites the save.
- The run clock starts and weapons fire before the player's kit is known, so the first seconds use the wrong weapon.
- A kit bonus and an item that raise the same stat do not add up (the kit's +15% Might is lost once the player holds the item Might, or the reverse).

## Constraints

- OwlKnit 1.1.2. OwlData is `Owl.Util.Data`; nothing loads or releases a profile by itself (`.claude/skills/owlknit/references/owldata.md`). `Owl.Config.Data` is set before `Owl.Start`, and `Owl.Start({ Data = ... })` is ignored.
- `Main.server` loads only the Services folder of the server's mode (`Services/Lobby` or `Services/Run`). A data Service is needed in both modes.
- Every Client-callable method validates its arguments and is rate-limited (DEVELOPMENT.md, Security).
- Pure rules go in `Shared` with a Lune spec; `Shared` modules do not require one another.
- Studio has API access to data stores off (the console says "ProfileStore: Roblox API services unavailable - data will not be saved"). Data then lives for the play session only. To test saving across sessions the owner turns on Game Settings, Security, Enable Studio Access to API Services.

## Approaches

**A. Data loaded in both servers (chosen).** A `PlayerDataService` loads the player's profile in the lobby and in the run. The lobby edits it (equip); the run reads the equipped kit from it. Costs: a profile load at the start of a run (the lobby has to release the lock first, ProfileStore's session lock handles the hand-over, which can add a few seconds), and the run must wait for the data before it starts. Pays off: the end-of-run reward step (later) has to write the profile in the run server anyway, so nothing here is thrown away.

**B. Kit id in TeleportData.** The lobby reads the profile and puts the equipped kit id in the teleport options; the run never touches the profile this slice. Simpler and faster to build and no wait in the run. Rejected: it is rebuilt when rewards arrive, and the run would trust a value from the teleport instead of the owner of the data.

**C. Kits without saving.** Rejected by the owner: the save system is part of this work.

## Design

### Stats

Today `Loadout.mods(l, items)` returns one multiplier per stat: 1 plus PerLevel times level for every held item that has that Stat (`damage`, `cooldown`, `pickup`, `speed`, `size`, `armor`). The owner's model is the same thing with one more term, so it grows by one argument and not by a new system:

```
multiplier(stat) = 1 + base(stat) + kit bonus(stat) + sum over held items (PerLevel * level)
```

- `base(stat)` is 0 for every stat in this slice. It is the place where permanent upgrades add later; it is not a field yet.
- `Loadout.mods(l, items)` reads the kit bonus from the loadout (`l.bonus`, a table of stat to number, made when the loadout is made from the kit). A loadout made without a bonus behaves as today.
- The names the owner uses are the item names: Might is the stat `damage`, Guard is `armor`. The code keeps the stat keys; the window and the Config text say Might and Guard.

### Data

`PlayerDataService` (a Service in both modes, see "Left to the builder") calls `Owl.Util.Data.Load(plr, { storeName, schema })` in `OwlOnPlayerAdded` and `_ReleasePlayer` in `OwlOnPlayerRemoving`, and kicks the player when the load fails.

Schema (version 1):

```
{
  Kits = { Broken = true },   -- kit id -> true when owned
  Equipped = "Broken",
}
```

- `storeName` is `Config.Data.StoreName`. A development value is used until the owner says to go live, so a test never touches real saves (proposal: `PlayerData_dev`).
- A new profile gets the free kits from `Config.Kits` (rows with `Free = true`), not a copy in the schema.
- When the equipped id is not owned or no longer exists in `Config.Kits`, the server falls back to the free kit. It never errors in a run.

### Config.Kits

`Shared/Config/Kits.luau`, one table of kit id to a row, validated by `Kit.validate`, called from `Main.server` because `Config` is a Shared module and may not require another (weapon exists, items exist, tier is one of Basic, Gold, Rainbow, Secret, bonus stats are known keys of `Loadout.neutral()`):

```
Broken = {
  Name = "Starter Kit", Tier = "Basic", Free = true,
  Weapon = "Katana",
  Items = { Guard = 1 },          -- held from the start, in item slots, level 1; they level up as usual
  Bonus = { damage = 0.15 },      -- Might +15%, in the unit of Items.PerLevel
}
```

A second row is needed to test equipping (proposal: `Pistol`, "Pistol Kit", Basic, not free, no items, no bonus). Nobody owns it until the Studio-only grant below, and it is the first row a gacha box will roll.

`Config.Loadout.Start` and `StartItems` are removed; the kit replaces them, so there is one source of what a run starts with. (A dev override is the Studio grant plus equip.)

### Server

- `PlayerDataService.Client`: a Property per player for the owned kit ids and the equipped id (set with `SetFor`), and a method `Equip(plr, kitId)`.
- `Equip` accepts a string only (TypeChecker), is rate-limited, works only in the lobby mode, checks that the id exists in `Config.Kits` and is owned, then `profile:Set("Equipped", id)`. It returns true or false.
- There is no `PlayerDataService:GetKit` (builder's call): `LoadoutService` resolves the equipped kit itself in `OwlOnProfileLoaded` with `Kit.resolveEquipped` and makes the loadout with `Loadout.new({ kit.Weapon }, kit.Items, kit.Bonus)`. It is read once, when the loadout is made; a run does not change it. A free kit (`Free = true`) counts as owned even when the saved data lacks it (`Kit.owns`), so a free kit added later reaches existing players.
- The run waits for the profile: a player's loadout is made when their data has loaded (not before), and `RunDirectorService` counts a player as arrived only when the character and the loadout both exist, so `Running` starts when the first arrival's data is loaded. It still waits for the party members named in the join data, up to `Config.Run.WaitSeconds`, as before. A player whose load fails is kicked; the run then starts without them. Everything that reads a player's loadout (HUD, level-up, chest, weapons) copes with a player who has none yet; the builder checked every use.
- A Studio-only grant (a Workspace attribute `StudioGrant` naming a kit id, read in Studio only, as `StudioMode`) adds that kit to the profile so equipping can be tested.

### Client

- `KitController` (Lobby) builds a Kits tile on the HUD and a window with the stud-ui kit: one row per kit in `Config.Kits` that the player owns (name, tier colour, weapon icon and name, starting items, bonuses as "+15% Might"), the equipped one marked, a button to equip. It reads the Property and calls `Equip`; the result changes nothing by itself, the Property update does.
- Kit art: weapon and item icons already exist. Tier colours come from the kit palette. No new uploaded art is needed.

### Run

The run changes in two places: the loadout is made from the kit (above), and `Loadout.mods` includes the kit bonus. Weapons, level-up offers, chests and the HUD are untouched. An item the kit starts with is a normal held item: it can be upgraded, counts against the 6 item slots and is a normal candidate for chest upgrades.

### Testing

- Pure first, with specs: `Loadout.spec` gains cases for `Loadout.new` with items and a bonus, and for `Loadout.mods` adding the kit bonus and an item that raise the same stat (the anti-goal above). A pure module `Shared/Kit.luau` (`resolveEquipped(owned, equipped, kits)` with the fallback, the free kits of a new profile) with `tests/Kit.spec`.
- Studio, in the lobby: the window shows Starter Kit, `StudioGrant` adds the second, equip works, and a rejected id (not owned, unknown, wrong type) returns false.
- Studio, in a run: the run starts with the Katana and Guard held, a swing does 15% more damage than without the kit, picking the item Might adds on top (numbers from the damage numbers on screen), and the run does not start before data is loaded.
- Saving across sessions needs Studio API access turned on, or a live test server.
- Not testable here until the owner removes `StudioMode`: the teleport from lobby to run with the lock hand-over.

## My calls (the owner can change any)

- Kit ids are short (`Broken`, `Pistol`); the shown name is `Name`.
- The kit bonus is stored in the unit of `Items.PerLevel` (0.15 = +15%), added as the formula above, with no cap.
- The second kit for testing is the Pistol kit, with no items and no bonus.
- `Config.Loadout.Start` and `StartItems` are removed.
- The Music and SFX switches are not saved this slice.
- `PlayerData_dev` as the store name until go-live.

## Left to the builder

- Where the Service lives so both modes load it (a third folder loaded by `Main.server` in both modes, or a thin file in each mode folder).
- The exact way the run waits for data and how long a failed load keeps a player out.
- Layout of the window, within the kit.
- `migrations` for the schema; version 1 has none.
