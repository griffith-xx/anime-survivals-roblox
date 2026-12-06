---
title: "Paid Random Items: summary for AnimeSurvivals"
sources:
  - "https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622"
  - "https://create.roblox.com/docs/th-th/production/monetization/paid-random-items"
  - "https://create.roblox.com/docs/production/monetization/virtual-items"
  - "https://about.roblox.com/community-standards#roblox-economy-paid-random-items"
policy_published: 2026-05-26
summary_written: 2026-12-06
tags:
  - "policy"
---

# Paid Random Items: summary for AnimeSurvivals

Our own summary of Roblox's Paid Random Items policy. It replaces the saved copies of the DevForum announcement (2026-05-26) and the Creator Hub page, which were removed from this folder.

Policy changes over time, and this summary is from December 2026. Before the monetization stage, re-read the live Creator Hub page and Community Standards linked above.

## What counts as a Paid Random Item

An item that gives a random outcome and is bought with Robux, either directly or indirectly through an in-game currency that can be bought with Robux. Examples of paying: spinning a wheel with Robux, or buying gems or spin tickets with Robux that are then used on the wheel.

Four types:

- **Capsule:** spin a wheel, hatch an egg, open a box or chest for loot.
- **Enhancement:** an upgrade with a random chance of working, or a random duration.
- **Combination:** fuse two items for a random, possibly better result.
- **Probability adjustment:** luck boosts, pity systems, rate-up items, enhanced resource drops.

If a random item is bundled into a paid pack or one purchase, the whole bundle counts.

Not covered: a random reward that players can only earn and open through gameplay or earned currency, and that cannot be bought directly or indirectly (for example a chest earned in play and opened with earned currency).

## What the policy requires

1. **Show odds before purchase.** Every possible outcome gets a numeric percentage, shown before the player pays. All outcomes add up to 100%. This applies to direct purchases and to purchases through an in-game currency bought with Robux.
2. **Many outcomes:** if there are too many to show, a clickable popup is allowed, but it must have a visible word such as "Info" or "Details". A bare (i) icon is not enough. If many items share one rate, state it once at the top of the list ("Odds for each item below: X%"). Odds per tier alone are not enough when a tier holds many separate items: each final outcome needs its odds shown (in the list or the popup).
3. **Rounding:** long decimals may be rounded to four places below the first non-zero digit, with the line "Probabilities are rounded; total of displayed individual probabilities may not equal 100%."
4. **Odds modifiers:** luck boosts, pity systems and rate-up items must be described with numbers. Displayed odds must update live while one is active.
5. **Outcomes that run out:** if a player can only get an outcome once, the displayed odds of the remaining outcomes must be updated to match what is still possible for that player.
6. **No empty outcome:** every outcome must give the player some benefit. Nobody can pay and get nothing. Outcomes can vary in value.
7. **Nested boxes:** the odds of every final outcome must be visible, so players can work out their real chance.
8. **Restricted players:** call `PolicyService:GetPolicyInfoForPlayerAsync` and honor `ArePaidRandomItemsRestricted`. Roblox sets the region list centrally (now Australia, Belgium, the Netherlands, the United Kingdom and Brazil) and it can change; the code only follows the flag. A restricted player cannot use the random generator at all, directly or through a currency bought with Robux.
9. **Trading:** if players can trade paid random items, honor `IsPaidItemTradingAllowed`. This is a separate check from the restriction above. Restricted players must not be able to trade outcomes of paid random items.
10. **Declare it:** the Content Maturity questionnaire must say the game has Paid Random Items.
11. **Test it:** Studio's Player Emulator (Test menu) can switch the policy flags on and off, so the alternative path can be tested without being in a regulated region.

Allowed ways to serve a restricted player instead:

- a free, earned way to get the random item (for example a free box from gameplay);
- a fixed, disclosed sequence of results with no randomness (for example the first spin always gives 5 gems, the second 10, the third 20);
- a guaranteed direct purchase priced from the expected value (a 5% item sold for 10 Robux per roll can be sold for 200 Robux);
- hiding the item, or replacing it with a shop that sells directly;
- blocking the purchase with a message such as "Sorry, this item is not available in your region";
- moving the player away from the parts of the game that have paid random items, or keeping them out of the game.

Hiding or replacing the item is better than a Buy button that errors. Keeping restricted players out of the whole game is allowed but goes beyond what is required.

If a game breaks the rules, the creator gets a moderation message and can appeal. A repeat or serious violation can mean the game is removed and the account suspended.

## What this means for our design

Our design (see [GAME_DESIGN.md](../GAME_DESIGN.md)): charm boxes give a random charm of any tier (Basic, Gold, Rainbow, Secret), and Robux only buys boxes faster. That makes charm boxes a Paid Random Item. My reading of the consequences:

- **Odds screen:** the box screen must show the odds before the player opens or buys. If a tier holds many charms, show the odds of each charm (in the list or a popup), or one line saying every charm in that tier has the same odds.
- **Per-player pools:** a charm can only be rolled after its starting weapon is unlocked, so each player's pool differs. The odds screen must be built from that player's pool, add up to 100%, and match what the server really rolls from. If a tier has no rollable charm yet, the odds and the roll must handle it the same way (for example, that tier shows 0%, or its share moves to other tiers, and the screen says so).
- **Luck outside a run:** the owner wants luck from play progress (unlocked maps and weapons) to raise the chance of higher tiers. That is an odds modifier, so its effect must be shown as numbers and the displayed odds must update with the player's luck. It must stay unbuyable, so Robux never improves the odds.
- **Duplicates:** a duplicate charm must still give a benefit (the design already leans toward leveling up the charm). It cannot be an empty result.
- **Pity systems:** if we add one, its effect must be shown as numbers and the displayed odds must update. The simplest path is not to add one in version 1.
- **Restricted players:** the design decision is a free box that is earned only through play and cannot be bought. Gems can be bought with Robux, so a box that accepts Gems is a Paid Random Item; the free box must be a separate path that does not accept Gems.
- **Boss treasure chests:** they are earned only through play and cannot be bought, so they are not covered. They must stay that way: if a chest ever becomes purchasable, it joins the policy.
- **Trading:** we have no player trading, so `IsPaidItemTradingAllowed` is not needed. Adding trading later brings that check with it.
- **Server side:** the roll must happen on the server, which checks the policy flag and charges the currency before it picks the result. The client only asks to open a box.
- **Questionnaire:** declare Paid Random Items in the Content Maturity questionnaire before publishing.

## Decisions still open

- How the free earned box is earned, and whether it uses the same odds as the paid box (the owner wants Robux never to improve the odds, so they should match).
- What the odds screen shows for a tier with no charm the player can roll yet (0%, or the share moves to other tiers).
- Whether to add any pity system at all.
