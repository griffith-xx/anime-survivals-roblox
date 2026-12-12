# Gold and permanent upgrades

First slice of meta progression (GAME_DESIGN.md, Meta progression and Build order step 3).

## Intent

A reason to come back: a run pays Gold, Gold buys permanent stats, the next run is stronger. Pacing target: the first run pays for at least 1 upgrade level.

## Goals

- The server computes Gold at the end of a run and saves it in the player's profile.
- A lobby window sells permanent upgrades for Gold.
- Upgrades apply from the first second of every run.

## Non-goals

Luck (in a run or outside it), Gems, Robux purchases, new kits, gacha, refunds or resetting upgrades, an NPC or station that opens the shop (can be added later; it opens the same window).

## Anti-goals

- A client decides or influences an amount of Gold, a price or a level.
- A player is paid twice for the same seconds or kills.
- The coin effect costs frame rate with a full horde.
- A Studio test writes skipped run time into the player's saved Gold.

## Approaches

1. **HUD tile in the lobby that opens a window (chosen by the owner).** Same pattern as the Kits window, works on mobile.
2. NPC or station in the lobby that opens the same window. Matches "places to go to" in GAME_DESIGN.md but needs a model and a place. Can be added on top of 1.

## Gold (owner: from time survived and kills, collected automatically during the run; numbers are proposals)

- **Kills:** every 10th kill of the party drops a coin worth 1 Gold. It is collected at once, at any distance; nobody walks to it. A destroyed grave is not a kill.
- **Time:** 1 Gold every 6 seconds of the run clock (10 per minute; pauses do not count), with no effect.
- Every player in the run gets the same base amount, dead or alive; only their own `goldBonus` differs.
- A player's Gold of the run is `floor((floor(seconds / 6) + floor(kills / 10)) * (1 + goldBonus))`. It is only a number on the server during the run.
- **Saved only when the run ends** (owner): on a wipe, also after 30:00. Pressing the Lobby button ends the run for that player, so it saves too. A player who disconnects or closes the game gets nothing.
- The server remembers what it has saved for each player and adds only the difference, so a failed Leave teleport cannot pay twice.
- Seconds skipped by `StudioStartAt` pay nothing.

### Coin effect

A gold coin pops up where the enemy died, spinning and lit, is sucked to the player's own character from any distance, circles it a few times as XP orbs do in Minecraft, goes in and vanishes with a sound. Every player sees coins fly to themselves only. It is drawn on the client and only shows the count the server keeps, so a coin that is not drawn loses nothing. The owner gives the coin sound; the SFX switch mutes it.

## Upgrades (numbers are proposals)

| Id (saved, never rename) | Shown as | Per level | At level 5 |
|---|---|---|---|
| `Hp` | HP | +10 max HP | +50 |
| `Might` | Might | +4% damage | +20% |
| `Haste` | Haste | 3% shorter weapon cooldown | 15% |
| `Swift` | Swift | +2% move speed | +10% |
| `Greed` | Gold | +10% Gold earned | +50% |

- Price of levels 1 to 5, the same for every upgrade: 50, 100, 200, 350, 500.
- "Attack speed" and "shorter cooldown" in GAME_DESIGN.md are one stat in the code (Haste), so they are one upgrade.
- `Might`, `Haste` and `Swift` add to the same stats as the kit bonus and the items (additive).
- `Hp` raises max HP: the run starts full at the new max, a revive gives half of it, and the HP bar is a share of it.

## Parts

- `Shared/Config/Upgrades.luau`: the rows and prices above.
- `Shared/Upgrades.luau` (pure, spec `tests/Upgrades.spec`): price of the next level, whether a purchase is allowed, the stat bonus of a set of levels, max HP, the Gold earned from kills and seconds.
- `PlayerDataService`: profile fields `Gold` (0) and `Upgrades` (`{}`), read with a default for profiles saved before. Client Properties `Gold` and `Upgrades`. Client method `Buy(upgradeId)`: lobby only, known id, below level 5, enough Gold; it takes the Gold and adds the level without yielding in between.
- Run server: a small reward service follows the kill count and the run clock, keeps each player's Gold of the run, saves it when the run ends or they leave, and sends each client its Gold of this run and where a coin dropped. `EnemyService` exposes its kills. No dependency cycle between services.
- Run client: draws the coin effect and a Gold counter.
- Run server: `LoadoutService` adds the upgrade bonus to the kit bonus when it makes the loadout. `PartyService` uses a per-player max HP and sends it to the HUD. A character can spawn before the data has loaded, so max HP has to be right by the time the run starts, not only at spawn.
- Lobby: an Upgrades tile at the middle of the right edge (a fourth tile on the left covered the thumbstick of a phone) and a window built with the `stud-ui` skill, showing the Gold balance and one row per upgrade: icon, name, level `n/5`, effect, price button. The button is greyed out when there is not enough Gold and reads `MAX` at level 5.
- Run HUD: a small counter under the clock with the Gold collected in this run. This changes "currency is not shown on the HUD" in GAME_DESIGN.md.
- Studio only: the Workspace attribute `StudioGold` (a number) adds that much Gold on join, to test buying.

## Builder's calls

- Upgrade icons reuse the item icons (HP uses Guard's). The coin icon, the tile icon, the coin model (`Assets/Coin`) and the coin sound are the owner's.
- Layout and colours follow the Kits window.
- Service and method names beyond those above.

## Done when

- `lune run tests/Upgrades.spec` passes; the other specs, `selene src` and `stylua src` are clean.
- In Studio: the run counter matches the kills and the clock, a coin flies to the player on a far kill, nothing is saved before the run ends, and the Gold is there in the lobby afterwards; buying lowers the balance and raises the level; the next run has the new max HP and stats; `Buy` with a bad id, too little Gold, at level 5 or from a run server changes nothing.
- GAME_DESIGN.md and DEVELOPMENT.md describe what was built.
