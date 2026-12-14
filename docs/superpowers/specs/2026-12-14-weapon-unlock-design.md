# Weapon unlock through missions (design)

Date: 2026-12-14. Status: approved by the owner and built on 2026-12-14; plan in `docs/superpowers/plans/2026-12-14-weapon-unlock.md`.

## Intent

All six base weapons are offered to everyone from the first run (`Config.Unlocked.Weapons`, a stand-in). GAME_DESIGN.md says weapons are unlocked by playing, and a locked weapon never appears in a run. This gives a reason to come back, and it is what kit boxes and luck outside a run need later.

## Goals

- A new player starts with Katana, Lance and Lightning.
- Pistol, Blue and Red are each unlocked by a mission finished in a single run.
- A locked weapon is never offered on a level-up.
- The unlock is saved the moment the goal is reached.
- A Weapons window in the lobby shows each weapon, and for a locked one what to do.
- Missions live in one table, so a later mission can give another kind of reward.

## Non-goals

- Rewards other than a weapon (Gold, kits). The table allows them; nothing builds them now.
- Counters kept across runs, progress bars, a mid-run mission tracker.
- Kit boxes, gacha, luck.

## Anti-goals

- The client decides that a mission is finished, or which weapons are offered.
- An unlock lost because the player left the run.
- A Studio test jump (`StudioStartAt`) writing an unlock the player did not play for.

## Approaches considered

1. The goal as a field on each weapon's config file. Least code; the reward can only be that weapon.
2. **A missions table, `Config/Missions.luau`, each row with a goal and a reward (chosen by the owner).** A little more structure; the reward can be anything later.
3. Checking only when the run ends. Slightly less code; a player who disconnects loses the unlock.

## Missions

| Id | Goal | Value | Reward |
|---|---|---|---|
| `UnlockPistol` | `survive`: seconds of the run that were played | 300 | Pistol |
| `UnlockBlue` | `level`: the party's level | 10 | Blue |
| `UnlockRed` | `kills`: the party's kills in the run | 1000 | Red |

The values are proposals, tuned after playtests. An id is saved in player data, so it is never renamed.

## Design

**Data.** `Config/Missions.luau`: `id -> { Goal, Value, Reward = { Weapon } }`. `Config.Unlocked.Weapons` becomes the starting set `{ "Katana", "Lance", "Lightning" }`. `Config.validate` checks that each goal is known, each value is above 0, each reward weapon exists and is not a starting one, and that every free kit's weapon is a starting one.

**Rules.** `Shared/Missions.luau` (pure, spec `tests/Missions.spec`): `met(missions, stats)` returns the ids whose goal the stats reach; `weapons(start, done, missions)` returns the starting weapons plus the rewards of the finished missions; `describe(mission)` returns the text shown to the player ("Survive 5:00", "Reach party level 10", "Defeat 1000 enemies in one run").

**Saving.** The profile gets `Missions = {}` (set of finished ids). Unlocked weapons are worked out from it, not saved, so a changed reward applies to old saves. `PlayerDataService` gets `UnlockedWeapons(plr)`, `CompleteMission(plr, id): boolean` (false when already done or the data is not loaded) and a Client property `Missions` (sorted ids). Its rate limit comment counts six Properties.

**Checking.** A new `Services/Run/MissionService` looks twice a second, once the run has started, and once more on payout. The stats are `RunDirectorService:PlayedSeconds()`, a new `XpService:Level()` and `EnemyService:Kills()`. Every player in the run gets the mission, alive or dead, like Gold. A new one fires the Client signal `Completed(missionId)`.

**Offering.** `LevelUpService` takes the chooser's own `UnlockedWeapons` as the weapon pool. A weapon already held is still upgraded even if locked (`OfferRoll.candidates` does this already), so a kit's starting weapon keeps working. Chests and evolutions only touch held weapons and do not change. Purple needs Blue and Red, so it is locked until both are unlocked.

**Showing.** `Controllers/Run/MissionController` shows a toast on `Completed` ("Unlocked Blue!"). `Controllers/Lobby/WeaponController` adds a Weapons tile (on the right edge under Upgrades, because a fourth tile on the left covers a phone's thumbstick) and a window with one row per base weapon: icon, name, then "Unlocked" or "Locked: <mission text>".

## Effect on existing data

The dev store has no `Missions`, so everyone, the owner included, sees Pistol, Blue and Red locked until they finish the missions. `/give` and `StudioFullLoadout` still give any weapon.

## The builder's calls, open to change

- A weapon unlocked in the middle of a run can be offered in that same run.
- A kit whose weapon is locked (Pistol Kit, obtainable only by `StudioGrant`) can still be equipped.
- No sound on unlock.

## Checks

- `lune run tests/Missions.spec`; `tests/OfferRoll.spec` still passes.
- Studio Play: on new data a weapon round never offers Pistol, Blue or Red; with a mission value lowered for the test (never committed) the toast shows and the console logs the unlock; the pool of the next level-up has the weapon; the lobby window shows it unlocked after a new Play (needs Studio API access on, and `StudioMode` set to `Lobby` for that check only, with the owner's OK).
- Docs: GAME_DESIGN.md (Weapons, the status line) and DEVELOPMENT.md (missions, how to test them).
