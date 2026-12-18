# Crest boxes (Gold) and outside-the-run luck: design

Status: approved (2026-12-18), built; the Studio check is the last step.

## Intent and why

A player has no way to get copies of a crest except to buy the Gun Crest for 500 Gold. The Starter crest is free and has no price, so its copies, and with them merging, cannot grow at all. A **crest box**, opened with Gold, fixes that: it is where Gold goes and where copies come from, and it can roll a higher tier directly, which is the only practical way to reach Rainbow and Secret (100 copies of a tier merge into 1 of the next, so a Secret by merging alone would take 1,000,000 Basic copies).

Decided by the owner on 2026-12-18:

- The box is bought with **Gold only**. Robux does not touch it, and Robux in this game is for game passes only (for now).
- The box rolls the crest **and its tier**, from fixed odds the player can read.
- There is **luck outside a run**: unlock progress made by playing raises the chance of higher tiers. It cannot be bought.
- The result screen is a **black screen with a grid** of what was rolled, each with its tier edge, sorted from the highest tier down, and within a tier the most recently added first.
- Every crest entry remembers **when it was last added** (a number, never shown), so the screen can sort and so can the Crests window later.

## Goals

- A box that turns Gold into crest copies, in one click or ten.
- Odds shown as numbers before the player opens a box, matching what the server really rolls, updating with the player's luck.
- Luck from unlock progress only, shown as a percentage.
- The server decides everything: price, luck, pool, the roll, the copies given. The client sends only "open N".
- Copies from a box merge and equip like any other (nothing new in the Crests window).

## Non-goals

- No Robux, no Gems, no paid random item. A game pass that touched the odds, the luck or the number of rolls would be a paid random item (see "Game passes" below), so none is planned.
- No pity counter, no guaranteed result, no discount for ten.
- No spinning reels or other animation on opening, only the result screen (can be added later).
- No selling or trading crests.
- Sorting the Crests window by this order is later. Only the data is recorded now.

## Anti-goals (a failure even if it technically works)

- The odds on screen differ from what the server rolls.
- A client call opens a box without paying, pays less than the price, or raises its own luck.
- A box that can give nothing, or a crest the player cannot use.
- A purchase that charges Gold and then fails to give the copy (or the other way round).

## How it works

### Pool and odds

- **Pool:** every crest in `Config.Crests` whose weapon the player has unlocked (the rule `Crest.buy` already uses), free crests included. The Starter crest (Whip) is therefore always in it. Every pool crest is equally likely within a tier, and every tier can give any pool crest.
- **Tier odds:** `Config.CrestBox.Odds`, in percent, adding up to 100. Placeholders from GAME_DESIGN: Basic 70, Gold 25, Rainbow 4.5, Secret 0.5.
- **Result:** one copy of the rolled crest at the rolled tier, added with `Crest.give`.
- **Price:** `Config.CrestBox.Price` Gold a box (a proposal, 300). **Counts:** `Config.CrestBox.Counts = { 1, 10 }`, the numbers of boxes a player may open at once; ten cost ten times the price.

### Luck outside a run

Luck `L` is from 0 to 1. It uses the rule of the chest luck in a run (`Loadout.luckyCount`): with chance `L` the tier is drawn **twice** and the higher one stands. So with the base odds `p` of the four tiers in order, and `F` the running total of `p` (`F0 = 0`), the odds the player really has are

`p'[i] = (1 - L) * p[i] + L * (F[i]^2 - F[i-1]^2)`

This is what the window shows and what the server rolls from, from one function (`Shared/CrestBox`). With the placeholder odds:

| Luck | Basic | Gold | Rainbow | Secret |
|---|---|---|---|---|
| 0% | 70% | 25% | 4.5% | 0.5% |
| 50% | 59.5% | 33.1% | 6.6% | 0.75% |
| 100% | 49% | 41.3% | 8.8% | 1% |

Full luck roughly doubles the chance of Rainbow and Secret; the owner accepted this strength for now (2026-12-18).

**Where luck comes from.** `Config.CrestLuck` has one row per source: a count the server can read from the player's data, the luck one step of it gives, and the most steps that count. The sum is capped at 100%. Sources (steps and amounts are proposals):

| Source | Counted from | Steps | Each | Reachable now |
|---|---|---|---|---|
| Maps unlocked beyond the first | `Maps` | 3 | +15% | yes |
| Items unlocked beyond the starting ones | `Stats` and `Config.ItemUnlocks` (`ItemUnlocks.items`) | 4 | +5% | yes |
| Weapons unlocked beyond the starting ones | `Missions` (`UnlockedWeapons`) | 5 | +7% | no: those weapons are locked for everyone for now |

All three together give exactly 100%. Luck is never a purchase and no Gold or Robux changes it. The server computes it when it is asked (it is cheap) and publishes it as the `Luck` Property so the window can show `Luck +N%`.

### Opening a box

1. The player presses Open x1 or Open x10 in the box window (lobby only).
2. The client calls `PlayerDataService:OpenBox(count)`. The server checks: `count` is one of `Config.CrestBox.Counts` (a whole number, checked by the TypeChecker and again in the method), the player is in the lobby, the profile is loaded and the Gold is at least `Price * count`.
3. It rolls `count` times with `math.random` using the pure rules, with no yield between the roll, the charge and the copies, so nothing can be half done.
4. It takes the Gold, adds the copies, counts the Gold in `Stats.goldSpent` (`AddStat`, so the Fortune item's goal moves as with every other purchase), stamps the order (below), and publishes `Copies`, `Gold` and the other changed Properties.
5. It returns the list of results, one `{ id, tier }` per box, to that client only. A refusal returns `nil` and changes nothing.

### Order of adding

The saved data gets two keys beside `Crests`: `CrestSeq`, a counter (0 for a save that has none), and `CrestAdded`, a map from `"<id>:<tier>"` to the value `CrestSeq` had when a copy of that crest and tier was last added. Every way of getting a copy raises the counter and stamps its entry: a box, a purchase (`BuyCrest`), a merge (the new tier's entry) and the Studio grant. Nothing reads it back as a number to the player. `Crests` keeps its shape, so no old save changes and no existing code reading it is touched.

### The box window

(Changed 2026-12-18, owner: the Box tile is gone. The player owns chests of four kinds, shown as cards in the Backpack; pressing one opens a menu (Chances, Use 1x, 5x, 10x and Use All xN); Chances opens this window for that kind and Use opens the chest at once. The window also shows how many are owned; **Open x1** and **Open x10** use owned chests, not Gold. Chests are bought at the lobby's Shop (the green stall; `ShopController`), not in this window. Each kind has its own odds and price in `Config.CrestBox.Chests`.) A window of the same family (`Shared/BannerWindow`, the look of the Crests window). It shows `Luck +N%`, the table of tier odds with the tier's edge colour and the percentage, one line saying that each tier picks one of the N crests in the pool at random, the price, and the buttons **Open x1** and **Open x10**. A button is dim when the Gold is short, and the server decides anyway. Percentages are rounded to two decimals; the line "Probabilities are rounded" shows when it matters.

### The result screen

A full black screen (no window frame) with a short title and a grid of what the box gave:

- One tile for each different crest and tier rolled, `xN` in its top right corner when it came up more than once (the count of this opening, not the total), the same tile as the Crests window: icon, tier edge with the turning gradient and the glow (`Shared/CrestEdge`).
- Sorted **by tier, highest first** (Secret, Rainbow, Gold, Basic) and within a tier **by `CrestAdded`, the latest first**. A tile that was already in the player's collection and one that is new sort the same way; the order is from the stamp and shows no id.
- It scrolls when the grid is taller than the screen. A Close button, and the Confirm action used by the chest screen, close it.

## Server and client pieces

| Piece | Where | What |
|---|---|---|
| Rules | `Shared/CrestBox.luau` (new, `--!strict`) | `pool`, `odds(base, luck)`, `luck(rows, counts)`, `roll(odds, pool, random)`, `sort(results, added, tierOrder)` |
| Config | `Config/CrestBox.luau`, `Config/CrestLuck.luau` (new, wired in `Config/init`) | odds, price, counts; luck sources |
| Spec | `tests/CrestBox.spec.luau` (new) | see Tests |
| Service | `PlayerDataService` | `OpenBox`, the `Luck` Property, `CrestSeq` and `CrestAdded` stamping in `give` paths, schema keys |
| Window | `Controllers/Lobby/CrestBoxController.luau` (new) | the tile, the window, the result screen; shows state and sends intent |

`PlayerDataService`'s rate limit is 12 a second and each Property a client reads costs one request (MISTAKE 26): it has 9 Properties, `Luck` makes 10, and the limit goes up to 16 with the method. The Gold cost and the gives happen in `PlayerDataService` because it owns the profile.

## Approaches considered

**Where the code lives.** (A) the rules in a pure Shared module and `OpenBox` in `PlayerDataService`, which already buys, equips and merges crests and holds the profile: chosen. (B) a separate `CrestBoxService`: cleaner on paper, but the profile is owned by `PlayerDataService`, so every charge and give would cross between two Services for no gain.

**The window.** (A) a button inside the Crests window: no new tile, but that window is already full. (B) a window of its own with its own tile: chosen; it has room for the luck, the odds table, the price and the buttons.

**Luck.** The same "draw twice, keep the higher" as the chest luck in a run, so there is one idea of luck in the game and the shown odds can be exact. A weight multiplier on the higher tiers was not chosen: it gives about the same strength but is a second rule to explain.

## Game passes (a warning for later)

A pass is a Robux purchase. A pass that adds luck to the box, adds boxes, lets the player reroll or changes the odds is a *probability adjustment* and makes the box a Paid Random Item (see [the policy summary](<../../Clarifying Requirements for Paid Random Items.md>)): odds in numbers, `PolicyService` for restricted regions, the Content Maturity questionnaire. Passes that give more Gold in a run or look different do not. Check the live policy before any pass touches the box.

## Tests

- `tests/CrestBox.spec` (written first, with `assert(cond, "message")`): the odds add up to 1 for luck 0, 0.5 and 1; luck 0 returns the base odds; luck 1 gives the table above; the pool holds only crests with an unlocked weapon and always the free one; a fixed random sequence rolls the expected tier and crest; ten rolls give ten results; `luck` adds the steps, caps at 1 and ignores a count above its steps; `sort` puts the higher tier first and, in one tier, the larger stamp first, and a missing stamp sorts last.
- `tests/RealConfig.spec`: the real `Config.CrestBox` odds add up to 100 and its counts are whole numbers.
- Studio (with the owner's OK, it writes real data): open one and ten with enough Gold, with too little Gold (nothing changes), and with a count that is not allowed (nothing changes); the Gold and copies change by exactly the price and the results; the grid order; the odds on screen with luck from a map unlock (`StudioUnlock`); look at the window and the result screen in a capture.

## Docs to update when it is built

GAME_DESIGN (Meta progression: Gacha and Luck outside a run, build order and status line), DEVELOPMENT (the box, the luck sources, the new save keys), `scripts/make_game_sheets.py` and `spreadsheets/GameData.xlsx` (a sheet for the odds, the price and the luck sources).

## Left to the builder and to tuning

The price, the odds, the steps and amounts of luck (all proposals above), the look of the Box tile's icon (it needs one uploaded with `scripts/upload_asset.py` and recorded in `scripts/ASSETS.md`), the title text of the result screen, how many tiles fit a row, and whether Open x10 needs a confirmation.

## Open questions

- Should a crest that a box gives for the first time be marked `NEW` on the result screen? Not decided; the stamp makes it possible later.
- The price per box against the Gun Crest's 500 Gold a copy: with a pool of two crests a box costs more per Gun copy than buying it, which is wanted for now, but it changes as crests are added.
