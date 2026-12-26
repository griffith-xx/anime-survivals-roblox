# Daily reward, paid revive, VIP and Second Crest passes

## Intent

A reason to come back tomorrow, and a first way to earn Robux that never touches anything random.

## Goals

- A player who opens the lobby on a new day gets a reward.
- A player who dies can pay to stand up again.
- A player can buy a permanent VIP pass, and a Second Crest pass.
- Money paid is never lost: a purchase always ends in something the player can use.

## Non-goals

- No Gems, no Gold sold for Robux, no 2x Gold, no crest chest sold for Robux.
- No streak that resets, no daily quests.

## Anti-goals

- A player pays and gets nothing.
- A free player loses something they have today.
- A purchase window that comes back again and again in one run.

## Approaches

| | Sells | Trade-off |
|---|---|---|
| A (chosen by the owner) | Revive and VIP pass (the Second Crest pass was added later) | Nothing random is touched, small work; income has a ceiling |
| B | A, plus Gold packs or 2x Gold | Gold buys random chests, so they would probably become paid random items and need the policy work |
| C | B, plus crest chests for Robux | Probably the most income; the most work, and needs a free chest for restricted countries |

B and C can be added later without undoing A.

## Daily reward

| Day | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|
| Reward | 1 Common Chest | 100 Gold | 150 Gold | 200 Gold | 250 Gold | 300 Gold | 1 Rare Chest |

- One claim a day. A day is a UTC day, decided by the server.
- The calendar loops. A missed day does not reset it: the next claim gives the next reward.
- Saved: the day of the last claim and the number of claims (`Daily.Day`, `Daily.Claims`).
- Claimed in the lobby only. A window opens once when a player joins the lobby with a claim waiting, and a lobby tile opens it again. It shows the seven days, which are taken, and today's.
- The rewards are not multiplied by any Gold bonus.
- Rules in a pure module (`Shared/Daily`) with a Lune spec; rows in `Config/Daily`.

## Paid revive

A Developer Product (`3752210896`). Price proposal: 25 Robux (the owner sets it on the Creator Dashboard).

- At most one paid revive a player a run. Free revives (the Revival upgrade, Phoenix Feather, a teammate breaking the grave) work as now, and happen first or besides.
- Not offered from 15:00 on: Death is meant to end the run.
- **With teammates alive:** the dead player sees a Revive button while they are a grave. The run does not pause.
- **When everyone is dead (every solo death):** the run pauses and waits 10 seconds with Revive and Give up. While Roblox's purchase window is open it waits longer, at most 60 seconds. Then the run ends as now. If more than one player can revive, the first one to do so keeps the run going.
- A revived player stands up where they died with half HP, nearby enemies are pushed away and they cannot be hurt for 3 seconds.
- **A purchase gives a saved revive token; using Revive spends it.** The receipt handler only adds the token, records the purchase id so it is never granted twice, and answers that the purchase is granted only once the save has it. So a purchase that arrives late (the run ended, the player left, a teammate revived them first) is kept: the button then says `Revive (free, 1 left)`.
- The receipt handler runs in the lobby and in a run (`Services/Common`), because Roblox may deliver a receipt on any server.

## VIP pass

A Game Pass (`2132877708`), on sale for 249 Robux (the owner's price, 2026-12-26).

- +1 Reroll, +1 Skip and +1 Banish every run, on top of the bought upgrades.
- A `VIP` tag over the head. Owner and Tester tags win over it.
- Added 2026-12-26 (owner, the pass gave too little): +20% Gold, +10% XP and +25% Magnet in a run and `[VIP]` in the chat. (It first had a gold ring under the character too: the owner removed it the same day; an [aura](2026-12-26-vip-aura-design.md) took its place.) Gold buys crest boxes, so the Gold bonus is left out for a player whose region restricts paid random items (`PolicyService`), and when Roblox cannot say. Proposals: all the numbers.
- The server checks ownership; a purchase made during a session applies at once.

## Second Crest pass

A Game Pass (`2132963798`, named `Double Crest` on Roblox), on sale for 599 Robux (the owner's price, 2026-12-26). Added by the owner on 2026-12-25 ("hold 2 crests"), as a pass of its own and not part of VIP.

- A second crest slot. Since 2026-12-26 (owner) the two crests are equal: both give their weapons, items, bonus and spirit. Before that the second gave its bonus and spirit only.
- The same copy (crest and tier) cannot be in both slots. Another tier of the same crest can.
- Picked in the lobby's Crests window (`SLOT 2`, `REMOVE 2`); the badge at the bottom left shows it beside the first.
- Saved: `Equipped2`, `Equipped2Tier`. They stay saved without the pass and count only with it.
- This is power sold for Robux (the owner's choice): a paying player has one more bonus and one more attacking spirit.

## Buying

- The revive button shows the price. The passes are bought from a `Passes` tile in the lobby. Prices are read from Roblox.
- A product or pass id of 0 hides its button, so the game works before the ids exist.
- The owner creates the product and the two passes on the Creator Dashboard and gives the ids (`Config/Products.luau`). The game must be published to test a real purchase.

## Analytics

One new custom event, `ReviveOffered`, to see how many offers turn into purchases. Roblox already charts purchases.

## Left to the builder

- Receipts: OwlData cannot say whether a save succeeded, so tokens and their purchase ids are in a DataStore of their own (`Config.Products.StoreName`, `Purchases_dev` until the game goes live), written with `UpdateAsync` before the receipt is answered. The last 100 purchase ids of a player are kept.
- Window layout (the `roblox-ui-packs` skill and `docs/UI_CODE.md`), button places, icons.

## Not verified

- Every price and reward amount is a proposal; nobody has played with them.
- The revive, the passes and the second crest have not been run in Studio, and no real purchase has been made.
- The live Roblox policy has not been re-read.
