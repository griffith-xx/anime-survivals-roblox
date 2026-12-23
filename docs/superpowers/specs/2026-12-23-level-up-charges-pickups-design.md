# Level-up charges and two new pickups (design, phase 1 of run depth)

Status: built, passed by the owner in Studio. Numbers and names are proposals.

## Intent

Give the player control over the build (reroll, skip, banish) and more moments worth walking for (two pickups), for the Vampire Survivors feel. The charges are bought with Gold, so Gold has a longer use.

Phase 1 of 4. Later phases, each with its own design: (2) five new evolutions, each with new behaviour, (3) enemy ring events, (4) breakables and a swarm rush.

**Not in this phase:** breakables, new enemy behaviour, evolutions, end-of-run damage table.

## Approaches

Where the charges come from:

1. **Permanent upgrades bought with Gold (chosen by the owner).** A new use for Gold. A new player has none at first.
2. Two free of each every run. Simpler, everyone has them, no new use for Gold.

## Level-up charges

- Three new rows in `Config.Upgrades`: `Reroll`, `Skip`, `Banish` (saved ids, permanent once live). Five levels each on the shared price ladder, one charge a run per level. All three to the top cost 3,600 Gold.
- Charges are counted on the server, per player, for the whole run. A respawn or a revive does not give them back.
- **Reroll:** three new offers. The weapon-or-item coin is flipped again. The offers just shown are left out while the pool has others.
- **Skip:** the level-up passes and the player gets nothing. The rotation moves on.
- **Banish:** removes one offered weapon or item that the player does not hold yet, for the rest of that run and for that player only. Another candidate of the same kind takes its card; with none left the card goes. Chests are not affected.
- Reroll and banish start the 10 seconds again. Five of each bound how long a choice can go on.
- With nothing left to offer after a banish, the level-up behaves as "nothing left to upgrade" does today.
- The four bonus cards have no buttons. Auto level-up and the time-out pick never spend a charge.

### Screen

Under the three cards, three buttons with the count left: `Reroll 2`, `Skip 1`, `Banish 3`. A button for an upgrade never bought is not shown; at 0 left it is grey. Pressing Banish marks the cards that can be banished, and the next card pressed is banished; pressing Banish again cancels.

### Code

- `Shared/OfferRoll`: takes a set of ids to leave out (spec updated).
- `LevelUpService`: `Reroll`, `Skip` and `Banish(index)` Client methods, with the same "only the chooser, only while open" checks as `Choose`, under the Service's rate limit. Arguments are numbers or nothing, because the Service's type checker is `"number?"` (MISTAKE.md 9). `Offered` also sends the charges left.
- `LoadoutService`: keeps the bought counts from `Upgrades.bonus`, as it does for `hp`. `Loadout.mods` already ignores them.
- `Config/init.luau`: the Stat check accepts `reroll`, `skip`, `banish`.
- `Shared/LevelUpWindow` and `LevelUpController`: the buttons. `UpgradeController`: three card colours.

## Pickups

Two rows in `Config/Pickups.luau`, one branch each in `PickupService:_apply`.

| Id | Title | Effect | Weight |
|---|---|---|---|
| `Vortex` | Vortex | Every XP gem on the ground flies to the taker, with the taker's Insight, into the party's bar. | 2 |
| `Bell` | Purge Bell | Every normal enemy dies at once, with its gems and kill count. Minibosses, Death and teammates' graves are not touched. | 1 |

- The Title is not "Magnet", which is already an item.
- Vortex: `GemField.collect` with an unlimited radius.
- Bell: a new `EnemyService` method that strikes only normal enemy kinds, because `HitCircle` would also hit minibosses and graves.
- Adding two kinds makes Chicken, Flame and Hourglass rarer (Chicken 3 of 6 today, 3 of 9 after).

## Needed from the owner

All in: icons, sounds and the two models (`Assets/Pickups/Vortex`, `Assets/Pickups/Bell`).

## Checks

- Specs: `OfferRoll` (left-out ids, banish fallback), `Upgrades` (the three rows).
- Studio: buy a level, use each button, take each pickup (`/pickup Vortex`, `/pickup Bell`), a level-up in a two-player test, and the frame rate when the Bell kills 100 enemies.

## Docs to update when built

`GAME_DESIGN.md` (run loop, upgrades), `docs/UI_DESIGN.md` (it says there is no reroll button), `docs/PICKUP_DESIGN.md`, `docs/PICKUP_CODE.md`.

## Left to the builder

Button look and layout (matching the lobby windows), the effects of the two pickups, the stand-in assets.
