# UI design

Every screen and window players see, for the owner and anyone designing. Part of [GAME_DESIGN.md](../GAME_DESIGN.md). How a window is built in code: [UI_CODE.md](UI_CODE.md).

## HUD (in a run)

The run screen shows an HP bar, an XP bar and the weapons the player holds. The time until the next boss is not shown.

- **HP and XP bars:** they use the lobby windows' navy frame. HP is a rounded red bar with an `HP` badge and `92 / 100` inside it. XP is one bar for the whole party, light blue, across the full width at the bottom, with the level as a gold `Lv 6` pill on its left.
- **Run clock:** minutes and seconds counting up from 00:00, top middle. It stands still while a chest or a level-up pauses the run, which only happens when one player is alive.
- **Slots:** held items are a small icon row above the weapons. A weapon or item sits in a thick pixel-style frame with `+level` in the corner (HUD, level-up cards, end screen; not the chest screen). Every frame is white-grey whatever the level; only an evolved weapon has a rainbow band, and it turns slowly round the frame (owner, 2026-12-18).
- **Gold:** the Gold collected in the run is in the bottom right corner above the XP bar, the number and then the coin.
- **Crest badge (owner, 2026-12-18; lobby and run):** a small badge at the bottom left shows the crest the player holds: its icon in an edge of its tier's colour (the Crests window's), its name and its tier. In a run it sits above the item row. Position is a proposal.
- **Teammates:** in the top right corner, in place of Roblox's player list (hidden in a run, not in the lobby): each other player's username, a row of their weapons and a row of their items, in small slot frames. A solo run shows nothing there. On a short screen (a phone) it is smaller and sits left of the Stats button. Their HP and whether they are down are not shown.

**Level-up screen:** three navy cards under the slanted "LEVEL UP!" banner of the lobby windows. Each card has a pill with its kind (weapon blue, item green), its icon floating gently over slowly turning light rays, its name, what it does, and either a gold `NEW!` or a row of pips (one per level) with `Lv 2 → 3`. A bar runs down to the random pick with the seconds under it. No rarity tiers, reroll button or recipe panel. With nothing left to upgrade it shows four bonus cards instead (Gold, Chicken, Gold Forever, Chicken Forever; [GAME_DESIGN.md](../GAME_DESIGN.md#run-loop)), each with a gold `BONUS` pill and no level row; the cards are a little smaller to fit four.

**Chest screen:** a window of slot reels, one per result, that spin and stop one after the other on the weapon or item that was upgraded, with its name, `Lv 2 → 3` and a row of pips under it. An evolution is the first reel and lights violet.
- Title by number of results: `NICE!` for 1 to 2, `RARE!` for 3 to 4, `LEGENDARY!` for 5 to 6 (no evolution title). Violet, pink and gold in that order colour the title, the glowing edge, the light rays and the bursts.
- The board is the lobby windows' navy with no slanted banner (that banner is only for windows opened in the lobby), and closes round the columns so 1 or 2 results do not float in a wide board.
- When a reel stops the icon pops, a ring and sparks burst out of it and its edge lights up.
- Space or the button skips the spinning, then continues. The screen closes by itself after 10 seconds.
- Sounds: the lid opening, a loop while the reels turn, a stop and a chime for each reel (stronger for the evolved result), and one sound at the end for NICE, RARE or LEGENDARY. They follow the SFX switch.

**End of a run:** a dark panel in the middle of the screen shows `YOU WIN!` or `RUN OVER`, the time survived, the party's kills and level, the player's Gold counting up from 0, the weapons and items held with their levels, what a mission unlocked in this run (only when something was), and the countdown back to the lobby. It shows no next goal. A player who leaves with the Exit button does not see it.

**Stats panel:** a `Stats` button on the right edge of the run screen opens a panel next to it, without pausing. It shows the player's own Max HP, move speed, damage, cooldown, attack size, pickup range, damage taken, XP, Gold and Luck bonuses, with the crest's, the upgrades' and the items' added up. Each row has a name, a value and a chip: green when something has raised it, grey when nothing has. It is also up by itself while the player chooses a level-up. It is not in the lobby yet.

**Backpack (lobby only, owner, 2026-12-18):** a `Backpack` tile on the left edge of the lobby (the top left of a block of six tiles, 2 across and 3 down: Backpack, Index, Upgrades, Unlocks, Crests, Settings; owner, 2026-12-18) opens a window with a grid of the crest chests the player owns: one tile for each kind they have (Common, Rare, Epic, Legendary), dark with an edge and glow in the kind's colour, the icon and `xN` in the corner. Pointing at a tile shows its name and what it does; pressing it opens a small menu beside it with `Chances` (the odds, in the Chances window), `Use 1x`, `Use 5x`, `Use 10x` (dim while fewer are owned) and `Use All xN` (open every chest of that kind the player owns). Chests are bought at the Shop (below), so a new player's grid is empty until they buy one. The Backpack is meant to hold other things later (the reference has category tabs; not built).

**Shop (lobby only, owner, 2026-12-18):** the green-roofed stall on the west of the lobby is the chest shop: a Common and an Epic chest stand on its counter and the sign says SHOP. Walking up to it (within 10 studs of the spot in front of the counter) opens a window with one card for each kind of crest chest: the tile with how many the player owns, its name, the price in Gold, and `BUY x1` and `BUY x10` (dim when the Gold is short). The window closes when the player walks away and opens again on the next approach. The server sells only to a player near the stall.

**Index (lobby only):** an `Index` tile on the left edge of the lobby (top right of that block) opens a window with three tabs (WEAPONS, ITEMS, CRESTS), each with its count and a grid of four rows of six: the weapons and items the player has unlocked, which is what a level-up can offer them, and the crests whose starting weapons they have all unlocked, which is what a crest box can give them (owner, 2026-12-22). Pointing at one (a tap on a phone) shows a card with its name and what it does. It does not say how to unlock one; that is the Unlocks window, which also lists the crests whose weapons must be unlocked (unlocking them gives 1 Basic copy). Design: [backpack design](superpowers/specs/2026-12-15-backpack-design.md).

The lobby screens are not designed yet.
