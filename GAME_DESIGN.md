# Game Design: AnimeSurvivals

## Overview

A short-run, survivors-like Roblox game with an anime look. The player walks, the character attacks on its own, enemies come in growing waves, the player collects XP and picks upgrades on level-up. Runs last 25 minutes. Between runs, a meta layer (crests, permanent upgrades, gacha) gives players a reason to come back.

Solo play and co-op (up to 3 players: a host and up to 2 others, friends or strangers) use the same mode. A solo run is a party of 1.

Status: in development. Built: the run loop, the lobby with party pads and the teleport to a run, co-op (shared level-ups, graves and revive), four maps, level-ups, treasure chests, weapon evolution, pickups, the weapons and items below, saving of player data, crests (a free one and one bought with Gold, with copies in four tiers that merge, equipped in the lobby), crest boxes opened with Gold with luck outside a run, Gold, permanent upgrades, and weapon and item unlocks. Not built: Gems and crest boxes bought with Robux.

## Intent

The owner wants the Vampire Survivors feeling: easy to pick up (walk, collect, choose), with depth from build choices, and a reason to return tomorrow through meta progression. Short runs suit mobile and quick sessions.

## Goals

- One-thumb control. Movement is the only input during a run.
- Up to 100 enemies on screen without lag, server-authoritative.
- Each level-up is a real choice that changes how the run plays.
- Solo or co-op with the same rules.
- Meta progression that makes the next run feel stronger and gives each crest a different play style.

## Non-goals

- No manual aiming, no dodge/dash button, no combo input.
- No open-world, no PvP.
- No more than 3 players per run.

## Anti-goals (a failure even if it technically works)

- Enemies are Humanoid Models and the game lags past about 50 enemies.
- The client decides damage, rewards or currency.
- Co-op needs a rewrite because the first version assumed solo.
- Gacha or paid items that break Roblox policy (odds not shown).

## Look

Roblox's default camera: players walk freely inside the arena, and no custom camera system is planned. Art style is stud voxel (blocky, studded bricks), like Steal a Brainrot, with an anime theme. The player uses the Roblox avatar; there are no custom playable character models (cheaper than modelling them). Enemies, crests and names are original and only inspired by anime; real anime IP (names, items, likenesses) risks a takedown.

Input goes through named actions (OwlAction), per [DEVELOPMENT.md](DEVELOPMENT.md).

Over every player's head is the username in small white letters (Roblox's own name is hidden), and over it a tag for the owner (red, "Owner") or a tester (purple, "Tester"), seen by everyone in the lobby and in a run. A flat deep-blue ring on the ground under the player's own character tells them which one is theirs; nobody else's character has it.

## HUD (in a run)

The run screen shows an HP bar, an XP bar and the weapons the player holds. The time until the next boss is not shown.

- **HP and XP bars:** they use the lobby windows' navy frame. HP is a rounded red bar with an `HP` badge and `92 / 100` inside it. XP is one bar for the whole party, light blue, across the full width at the bottom, with the level as a gold `Lv 6` pill on its left.
- **Run clock:** minutes and seconds counting up from 00:00, top middle. It stands still while a chest or a level-up pauses the run, which only happens when one player is alive.
- **Slots:** held items are a small icon row above the weapons. A weapon or item sits in a thick pixel-style frame with `+level` in the corner (HUD, level-up cards, end screen; not the chest screen). Every frame is white-grey whatever the level; only an evolved weapon has a rainbow band, and it turns slowly round the frame (owner, 2026-12-18).
- **Gold:** the Gold collected in the run is in the top right corner, the number and then the coin.
- **Crest badge (owner, 2026-12-18; lobby and run):** a small badge at the bottom left shows the crest the player holds: its icon in an edge of its tier's colour (the Crests window's), its name and its tier. In a run it sits above the item row. Position is a proposal.
- **Teammates:** their status is not shown on the HUD for now.

**Level-up screen:** three navy cards under the slanted "LEVEL UP!" banner of the lobby windows. Each card has a pill with its kind (weapon blue, item green), its icon floating gently over slowly turning light rays, its name, what it does, and either a gold `NEW!` or a row of pips (one per level) with `Lv 2 → 3`. A bar runs down to the random pick with the seconds under it. No rarity tiers, reroll button or recipe panel.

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

**Index (lobby only):** an `Index` tile on the left edge of the lobby (top right of that block) opens the window the Backpack used to be: the weapons the player has unlocked and every item, which is what a level-up can offer them. Pointing at one (a tap on a phone) shows a card with its name and what it does. It does not say how to unlock a weapon; that is the Unlocks window. Design: [backpack design](docs/superpowers/specs/2026-12-15-backpack-design.md).

The lobby screens are not designed yet.

## Music

One OST track loops during a run, and each map has its own track. It starts when the run starts, keeps playing while a level-up or chest pauses the game, and stops when the run is won or lost. The lobby has its own track that loops. A Settings window, in the lobby and in a run, has a Music switch and an SFX switch that mutes every sound except the music; the switches set in the lobby carry into the run but are not saved after the player leaves the game.

## Hit feedback

- **Enemy hit:** a hit enemy flashes white, also on the hit that kills it. At most 25 enemies start a flash in one frame, so a blast on a whole horde flashes only some of them. A damage number floats up from it. Every player sees the flashes; a player sees only their own numbers. No per-weapon colours, no setting to hide numbers.
- **Critical hit:** a chance, from the SpiritMask item, that a hit does double damage (proposal). Its number is yellow-orange, bigger and ends in `!`. The server marks a critical hit by sending its damage with a minus sign.
- **Player hurt:** the player flashes white, throws small red voxel cubes and shows a red number with the HP lost. HP gained (NoodleBowl, Vitality, a revive) shows as a green `+` number. Both add up what changed in half a second. Everyone in the party sees the flash and cubes; a player sees only their own numbers (proposal). Contact damage is continuous, so the effect repeats every 0.5 s while it goes on (proposal). Blood has to be declared in Roblox's Maturity & Compliance questionnaire before publishing.
- **Sounds:** only the player who causes or suffers it hears it (proposal), each at a slightly random pitch.
  - Hurt: not loud.
  - Katana: a hit sound, once per cut however many enemies it hits, and no swing sound.
  - Pistol: its own hit sound, at most once every 0.8 s and quieter than the others, because it fires every 0.4 s.
  - Blue: its own sound once per pulse.
  - XP pickups are heard only by the one who picks them up.

## Cutscenes

Cutscenes exist only for opening a chest and for the gacha roll. Space skips them. There are no cutscenes for boss arrivals or map starts.

## Input

The only inputs are WASD for movement and Space. Space is used only to skip a cutscene. A chest opens when a player walks into it. There is no attack, aim, dash or skill button. On mobile, a thumbstick and an on-screen button for the Space action are a proposal. The actions are named (for example Move and Confirm) so other devices can be added later.

## Weapons

Numbers per weapon, item and crest (damage, cooldown, range, per level, unlock) are in [spreadsheets/GameData.xlsx](spreadsheets/GameData.xlsx); all of them are proposals. This section is how each one behaves.

**General rules**
- Weapons fire automatically; there are many types, in the style of Vampire Survivors.
- A player holds up to 6 weapons and up to 6 items at once, in separate slots. Items are passive and are offered on level-up in the 3-item rounds.
- A weapon or item the player has not unlocked never appears in a run, including level-up offers (one already held is still upgraded).
- A crest can only be rolled from a crest box after its starting weapon has been unlocked, so the set of crests a player can roll depends on the weapons they have unlocked.

**Unlocking weapons**
- A new player has Whip, Katana, Lightning, Pistol, Kunai Fan and Blast Tag, and for now the six mage weapons below (owner, 2026-12-20, until their unlock rules are designed), and the free Starter crest, so the first run can start at once.
- Blue, Red, Seal, Wind Ring and Ember Steps are locked for everyone for now: the unlock rules are to be designed. Their missions show as `????` in the Unlocks window, cannot be finished, and a saved finish is ignored. The code stays for tests and the dev `/give` still works. Purple cannot be reached either, since it needs Blue and Red.
- When a mission is finished (a goal reached in a single run) it is saved for every player in the run, alive or dead. The goals are the run's survived time, the party's level or the party's kills. Missions do not unlock anything by clearing a map yet.
- The lobby's Unlocks window is a checklist: "Unlocked: N of M" on top, then one line per mission with a tick box, what to do and the icon of what it gives.
- Unlocking weapons is meant to give luck outside a run (see Meta progression); that is not built.
- Design: [weapon unlock design](docs/superpowers/specs/2026-12-14-weapon-unlock-design.md).

**Weapons**
- **Whip** (the Starter crest's weapon): swings a wind lash across a 90 degree wedge in front of the player, hurting everything in it and blowing every non-boss back. Like the Katana it swings at the nearest enemy and only when one is in reach. The look is a light wind made in code: thin streaks blowing across the wedge (owner, 2026-12-22).
- **Katana:** swings toward the nearest enemy, hits every enemy in an arc, and swings left and right in turn. Between swings the blade stays out, floating up and down where the last swing ended and following the player; each swing is drawn as a rising diagonal, a falling one or a level one, while the area it hits stays the same. Each level makes it longer and wider. Design: [katana weapon design](docs/superpowers/specs/2026-12-08-katana-weapon-design.md).
- **Lightning:** like the Lightning Ring of Vampire Survivors. A bolt strikes a random enemy in range and, at level 1, hurts only that enemy. Each level after widens a circle around the strike that hurts everything in it, and every second level adds a strike.
- **Pistol:** shoots the nearest enemy; the shot also hurts the enemies around it. Its own hit sound plays at most once every 0.8 s.
- **Kunai Fan** (reworked, owner, 2026-12-20): throws a fan of kunai at once, spread 14 degrees apart and centred on the way the character faces, each hitting the whole lane it flies along (lanes overlap near the player, so a close enemy can be hit by several). CloneScroll adds kunai. Numbers are proposals.
- **Blast Tag:** puts a talisman on the spot where the nearest enemy stands; a moment later it blasts a circle.
- **Blue:** like the King Bible of Vampire Survivors. Glowing blue orbs turn around the player for a second; the whole circle around the player (not the orbs) is hit and pushed back 4 times, a quarter of a second apart, so enemies are held off. A boss is hurt but not pushed. Each level makes the circle bigger, the hits stronger and the cooldown shorter. Design: [pulse weapon design](docs/superpowers/specs/2026-12-09-pulse-weapon-design.md).
- **Red:** like the Knife of Vampire Survivors. A bolt flies out the way the character faces, whether or not an enemy is in the lane, and hits everything in the lane. A hit enemy is carried along the shot to the end of the lane; a boss is hurt but not carried. It looks like Blue's orb, smaller and red. Each level makes the lane longer, the hit stronger and the cooldown shorter.
- **Purple** (the first evolved weapon): Blue and Red, both at top level, merge into it on opening a boss chest. No levels. At each cooldown, whether or not an enemy is near, Blue's and Red's orbs come together above the head, merge into one growing Purple orb and blast a circle as wide as the camera view for very heavy damage. The blast has its own sound (a player hears only their own) and the whole screen flashes purple for everyone. It is not the weapon meant to beat the 25:00 boss.
- **Cannon** (the second evolved weapon, owner, 2026-12-18): a Pistol at top level, while the player holds a Clone Scroll at any level, turns into it on opening a boss chest; the Clone Scroll stays. No levels. Every 0.6 seconds (a first version fired about 7 times a second and was too strong, owner, 2026-12-18) it shoots the nearest enemy in reach with a volley of big bullets side by side; each bullet hits everything in its lane, and Clone Scroll adds a bullet a level (up to 4). Like the Pistol it fires only with an enemy in reach, and an enemy in two lanes is hit twice. Numbers are proposals. Design: [pistol evolution design](docs/superpowers/specs/2026-12-18-pistol-evolution-design.md).
- **Dragon Slash** (the third evolved weapon, owner, 2026-12-18): a Whip at top level, while the player holds a Vitality at any level, turns into it on opening a boss chest; the Vitality stays. No levels. Like the Whip it fires only when an enemy is in reach, but it cuts the whole circle round the player with a purple wind vortex (a swirl, spiral arms, a slash once round and a shock ring at the edge; owner, 2026-12-22), hurting everything in it and blowing every non-boss out; a boss is hurt but not pushed. Numbers are proposals.
- **Seal:** lays a talisman circle under the player that burns what stands in it for a few seconds.
- **Wind Ring** (reworked twice, owner, 2026-12-22: one ring was dull, then the fan was too like Kunai Fan; passed by the owner in Studio): like the Cross of Vampire Survivors. Throws one wind ring at the nearest enemy; it slows to a stop a short way out and turns. At level 1 it then flies back along the same line, past the spot it was thrown from and far beyond. Levels 3 and 5 add a turn: it swings to and fro through that spot, stopping as far out on either side, before it flies off. It cuts every enemy once on each pass and never comes back to the player. Each level throws it further. It is always one ring: Clone Scroll does nothing for it. It has a wind spiral turning round it. Numbers are proposals. Design: [wind ring cross](docs/superpowers/specs/2026-12-22-wind-ring-cross-design.md).
- **Ember Steps:** leaves patches of fire where the player walks; standing on two does not hurt more.
- Seal, Wind Ring and Ember Steps freeze while the run is paused and have no evolutions yet.
- **Mage weapons** (owner, 2026-12-20; open to every player for now, the unlock rules come later; numbers are proposals; design: [mage weapons and items](docs/superpowers/specs/2026-12-20-mage-weapons-items-design.md)). They are in the common pool of every map; the theme is the Mage map's.
  - **Arcane Missiles:** fires violet missiles at several different enemies at once (the nearest ones); Clone Scroll adds missiles.
  - **Frost Nova** (reworked, owner, 2026-12-22: the half slow was not felt and the weapon was dull): a ring of frost round the player hurts everything in it and freezes it in an ice block for 1.2 seconds: a frozen enemy does not walk, hurt on contact or shoot. When the freeze ends the ice shatters: everything within 4 studs of each frozen enemy still alive takes the same damage again, once. Bosses, minibosses and Death are hurt but never frozen. Arcane Focus lengthens the freeze. Its damage is low on purpose: it is a crowd control weapon (owner, 2026-12-22). Design: [frost nova shatter](docs/superpowers/specs/2026-12-22-frost-nova-shatter-design.md).
  - **Void Orb:** drops an orb on the nearest enemy that sucks everything within its circle into the middle for 2 seconds, faster than enemies walk and in a spiral, holding them there (they barely walk while caught), then bursts for twice the damage. Its damage is low on purpose: it is a crowd control weapon (owner, 2026-12-22). Bosses are hurt, not dragged. (Reworked, owner, 2026-12-22: the old orb tugged every half second and enemies walked out between tugs, so it did not look like it pulled.)
  - **Meteor Staff:** marks the thickest crowd in reach; a moment later a meteor blasts a big circle there. At the top level it drops 2 meteors, and each Clone Scroll level adds one (5 with both at the top; owner, 2026-12-22); each goes to another crowd when there is one, and they land 0.2 seconds apart.
  - **Spirit Owl:** owls circle the player and dive at the farthest enemies in reach (shooters and stragglers); one more owl at levels 3 and 5. Clone Scroll adds none.
  - **Prism Beam** (reworked, owner, 2026-12-22: the beam aimed by walking was dull and weak): the prism over the player fires a white beam at the nearest enemy in reach, cutting everything in its line, and the beam breaks there like light in a prism into rainbow rays at the enemies nearest to it, each cutting everything in its own line for a smaller share of the damage. 3 rays, one more at levels 3 and 5, and Clone Scroll adds rays; rays left over when few enemies are near fan out ahead. One hit a use, every 1.8 seconds. It fires only with an enemy in reach. Design: [prism beam refraction](docs/superpowers/specs/2026-12-22-prism-beam-refraction-design.md).
- The Reach item enlarges the area of most of them.

**Items**
- 13 items, one stat each, up to level 5, except Reach (level 8, +10% a level) and Clone Scroll (level 3). With 6 item slots, a player has to choose which to leave out.
- Might (damage dealt), Haste (weapon cooldown), Magnet (pickup range), Swift (move speed), Guard (damage taken, from contact and projectiles), Reach (attack size: a swing with an arc gets longer and wider, a shot with a splash hurts a bigger circle around its target, Blue's circle grows).
- **Insight:** more XP, only on the gems its holder collects, since the XP bar is the party's.
- **Fortune:** more Gold, only on the Gold earned from the moment it is held; it adds to the permanent Gold upgrade.
- **Clover:** more chest luck (see the chest rule under Run loop).
- **Noodle Bowl:** heals a share of max HP every second.
- **Clone Scroll:** +1 projectile, which only matters to weapons that fire several (Kunai Fan, Red, Meteor Staff).
- **Spirit Mask:** a chance of a critical hit.
- **Vitality:** +20 max HP a level, a flat amount, not a share; a living player's HP rises by the same amount when they take it.
- **Mage items** (owner, 2026-12-20; open to every player for now; numbers are proposals):
  - **Ward Charm:** a ward takes the first hit: no damage for 1.5 seconds, then it recharges (25 seconds minus 4 a level).
  - **Frost Amulet:** each hit of the player's weapons has a 10% chance a level to slow the enemy (30% for 2 seconds). Bosses are not slowed.
  - **Phoenix Feather** (level 3 at most): once a run, a deadly hit stands the player back up with 40% max HP (+10% a level), unhurtable for 3 seconds, the horde within 10 studs pushed out. No grave.
  - **Arcane Focus:** what lasts, lasts 15% longer a level: Seal, Ember Steps, Void Orb and every slow (not Prism Beam since its rework, which lasts no time).
  - **Soul Vial:** each kill by the player's weapons heals 0.2% max HP a level, at most 3% max HP in any second.
  - **Blink Cloak:** a hit that reaches the player is dodged with 6% chance a level (30% at most), one roll every half second of damage.
- **Unlocked from the start:** Guard, Haste, Might, Magnet, Swift, Noodle Bowl, Clone Scroll, Spirit Mask and Vitality, and for now the six mage items above. A level-up offers only unlocked items, and the Index shows how many are unlocked out of the total.
- **Unlocked by a goal counted across all of the player's runs** (the Unlocks window shows the progress): Clover by opening 10 chests, Insight by collecting 2000 XP gems, Fortune by spending 500 Gold, Reach by the party defeating 3000 enemies (every player in a run gets the run's kills added, alive or dead).
- Design: [item unlock design](docs/superpowers/specs/2026-12-15-item-unlock-design.md).

## Run loop

Calls marked (proposal) are not yet confirmed by the owner and can change. Numbers are in `Config`.

**Timeline**
- A run lasts 25 minutes. A boss spawns every 5 minutes (5:00, 10:00, 15:00, 20:00, and Death at 25:00).
- Difficulty rises steadily through the whole run, and each boss is a peak. The exact curve (spawn rate, enemy stats, enemy types over time) is tuned after playtests.
- **Target (owner, 2026-12-22):** a new player with the Starter crest and no permanent upgrades dies at about 10:00 on Forest; upgrades and better crests carry a player further. To get there the run starts with fewer enemies (25), touching enemies hurt more, and enemy Hp grows faster later in the run (4.25 times at 10:00, 12 times at 20:00; bosses keep the old straight line, 3 times at 20:00). Every enemy but Death walks 8 studs a second at the start and a little faster over the run, 10.5 at 25:00 (the player walks 16). All proposals. The numbers per minute are in the Balance sheets of the game data spreadsheet.
- **Miniboss:** every 2 minutes a big enemy (a random model of the map's pool, its chasers and its shooter if it has one, drawn about 3 times a chaser's size; a shooter model shoots like a shooter, same arrows and rate; owner, 2026-12-20) comes in from the edge and walks at the party like a chaser. Killing it drops a treasure chest, so an evolution can come out of it too. It is never pushed or held back, like a boss. At 10:00 and 20:00 it comes together with the boss. Numbers are proposals.
- **Death (the 25:00 boss):** a very hard enemy meant to kill the player and force the run to end. It appears when the clock reaches 25:00 and the run does not end then; it goes on until the whole party is dead. It runs faster than a player, has an enormous Hp that does not grow with run time, and kills a player in seconds on contact. It is never pushed, drops no chest, and is the same on every map. It can only be beaten with evolved weapons, but nothing balances that fight yet.
- Surviving until Death spawns (25:00) counts as a win and the end screen says so; the Gem reward for a win is a proposal. The run ends when every player is dead. Rewards are paid by the server.

**XP and level-up**
- The character attacks automatically with its weapons. Defeated enemies drop XP gems; collecting enough XP levels the party up.
- At most 400 gems lie on the ground (the rule of Vampire Survivors). Past that, the XP of every new drop grows one consolidated gem instead of making a new one. A gem is blue up to 2 XP, green up to 9 and red from 10, with no top, so the consolidated gem changes colour as it grows; it lies where the first overflow dropped and a new one starts after it is collected.
- On level-up the game randomly shows either 3 weapon offers or 3 item offers, and the player picks 1. Offers can be a new weapon or item or an upgrade to one already owned. The weapon-or-item chance is left to tuning.
- **Auto level-up:** a Settings switch, off by default, in the lobby and in a run (it carries from the lobby into the run and is not saved after the player leaves). With it on, the server picks one of the 3 offers at random for that player as soon as it is their turn, with no screen and no pause for anyone; the rotation, the offers and the dead-player skip are unchanged. Turning it on while their own choice is open picks for them at once. It is the same pick as when the 10 seconds run out.

**Chests and evolution**
- Killing a boss or miniboss drops a treasure chest. Any player can open it by walking into it. It randomly upgrades 1 to 6 things the opener already owns. While the chest screen is open only the opener stops (they stand still and cannot be hurt, as for a level-up choice) and the others play on, seeing only the lid open and a yellow-orange `Opening chest...` over the opener's head (owner, 2026-12-20; built, checked with 2 test players in Studio and passed by the owner; the chest screen on a second client was not recorded). With one player alive the whole run pauses as before. The party's other players do not see the chest screen then.
- The count is drawn from fixed odds: 1 thing 50%, 2 25%, 3 12%, 4 7%, 5 4%, 6 2%. Each thing gains one level and none is picked twice in one chest; with fewer upgradable things than the count, all of them gain a level.
- The opener's luck is the chance that the count is drawn a second time and the higher one stands. Only the Clover item gives it for now (+50% at level 5).
- Weapons evolve only when a chest is opened. Two kinds of recipe: two named weapons, both at their top level, merge into one new weapon (both are removed and the new one takes a slot); or one weapon at its top level plus a named item at any level turns the weapon into its evolved form (the item stays). Today three exist: Blue + Red → Purple, Pistol + Clone Scroll → Cannon, and Whip + Vitality → Dragon Slash.
- When a recipe is ready for the opener, one of the chest's results is always the evolution, so a chest that rolled N results gives 1 evolution and N-1 upgrades. The chest panel shows it as a purple first line, for example `Blue + Red → Purple`.
- A weapon an evolution used up is never offered again on a level-up, as if the player still held it at its top level, but its slot is free.
- Design: [weapon evolution design](docs/superpowers/specs/2026-12-10-weapon-evolution-design.md).

**Pickups** (built, not yet judged in Studio): things on the ground that a player walks into for an effect at once; nothing is held. One lies down at a random spot of the map every 3 to 4 minutes of run time, and a killed enemy has a very small chance to drop one where it died. Three kinds, drawn by weight:
- **Chicken:** heals the taker.
- **Flame:** the taker breathes fire in a long, wide lane in front of them for 10 seconds, like the Nduja Fritta Tanto of Vampire Survivors.
- **Hourglass:** every enemy, bosses and Death too, stands still and hurts no one for 10 seconds, like its Orologion; arrows already flying still land.
- A second Flame or Hourglass while one runs sets the time back, it does not add. A level-up or chest pause holds the timers. The numbers are proposals; the models and icons are the owner's. More kinds may follow (a kill-all, a gem vacuum). Design: [pickups design](docs/superpowers/specs/2026-12-18-pickups-design.md).

## Pacing targets (proposal)

Starting numbers, not final. Tune them after playtests, once we know how much Gold and how many Gems a run gives.

| When | What the player should have |
|---|---|
| After the first run | Enough Gold for at least 1 permanent upgrade, and 1 free crest box (teaches the system) |
| Day 1 (about 5-8 runs) | Map 2 unlocked, several permanent upgrade levels, 2-3 boxes opened |
| Week 1 | Maps 3-4 unlocked, probably a Gold crest |
| Month 1 | Permanent upgrades nearly full, a Rainbow crest if lucky |
| Long term (months) | Secret crest as the last goal, very rare, free players can get it too |

Starting box odds (placeholder): Basic 70%, Gold 25%, Rainbow 4.5%, Secret 0.5%. These must be shown to players before they open or buy a box.

## Enemies

- Each map has its own set of enemies (see Maps).
- There are two kinds of enemy behavior. Most enemies are **chasers**: they walk toward the player and deal damage on contact. A smaller share are **shooters**: they shoot arrows from a distance.
- A **shooter** keeps walking toward the nearest player like a chaser and stands only while it attacks. It starts an attack only when a player is within the distance its arrow flies (70 studs, a proposal), so the arrow never falls short. When it attacks it locks the direction to the player at that moment, shows a red "!" over its head (client only) while it draws, and shoots its arrow along the locked line. A player who has left that line is not hit. Design: [shooter aimed shot design](docs/superpowers/specs/2026-12-17-shooter-aimed-shot-design.md).
- Enemies of the same kind differ only in stats (HP, speed, damage) and look.
- Bosses are chasers that are big, have a lot of HP and hit hard. They have no special moves, no projectiles and no minions. A boss spawns every 5 minutes; defeating one drops a treasure chest. The 25:00 boss (Death) is the exception: it is nearly unkillable and force-ends the run (see Run loop).

Shooter projectiles are extra data the server must update and replicate, so the number of live enemy projectiles needs a limit. The exact limit and the shooter share per map are left to the builder and to tuning.

## Co-op: shared XP and level-ups

- The party has one shared XP bar, shown at the bottom of the screen. XP gems picked up by any player fill that same bar, so players do not compete for gems.
- When the bar fills, the party levels up and one player at a time chooses the upgrade, in a rotation: level 1 goes to player 1, level 2 to player 2, and so on in a loop. A dead player (a grave) is skipped and the choice goes to a living player. A solo run works the same way with a party of 1.
- **With 2 or more living players only the chooser stops** (owner, 2026-12-20; the whole party used to freeze, and a friend who tested it found the wait annoying; built, the owner tested it in Studio and it passed on 2026-12-20; the edge cases and frame rate with a big pile were not recorded). The chooser stands still and takes no contact or arrow damage while choosing; their weapons keep firing. The others, the enemies and the run clock go on, and every other player sees a yellow-orange `Choosing...` over the chooser's head (above the username tag) instead of a line of text on the screen (owner, 2026-12-20). When the chooser has chosen, the enemies within 8 studs that are not bosses are pushed 8 studs out (18 was too far), and the chooser stays unhurtable for 2 more seconds (both numbers are proposals, `Config.LevelUp`). If XP fills during a choice the next level-up waits its turn in the rotation. A chest screen and a level-up choice never overlap: whichever comes second waits (a chest stays on the ground, level-ups queue). While the chooser stands, enemies may crowd round them, which takes some pressure off the others.
- **With one living player (a solo run, or the others are graves) the game still pauses for everyone**: enemies, projectiles, damage, XP pickup and the run clock stand still, and every character stands still, nobody can walk. The pause is done on the server, because the server runs the enemies.
- The choice has a time limit of 10 seconds. When it runs out, the server picks one of the 3 offers at random for that player. If the chosen player leaves the game during the pause, the choice goes to the next living player in the rotation (proposal, not yet confirmed by the owner).

## Co-op: death and revive

- The camera is free, with no lock on the corpse. The dead player cannot move.
- A dead player becomes a grave where they died. The grave is a target: every weapon of the living hits it like an enemy (it never moves, hurts no one, drops no XP and counts as no kill), and the damage it still needs is written above it.
- When the grave has taken enough damage (grows with run time like enemy HP; a proposal) it breaks and the dead player comes back with half HP, at the position of the grave. There is no timer, so a dead player waits until a teammate does the damage. A teammate may die far from the others, since players walk freely inside the arena.
- Enemies near a corpse get stronger (more HP and damage), as if they eat the body.
- A player can die and revive any number of times in a party.
- A solo run (party of 1) ends when the player dies. A party run ends the moment every player is dead at the same time.

## Meta progression

- **Currencies:** Gold (every run) and Gems (harder rewards, e.g. winning a run). Names and sources are a proposal. Gems are not built.
- **Earning Gold (built):** 1 Gold every 6 seconds of the run clock and 1 for every 10th kill of the party (proposals). A kill that pays throws a gold coin that flies to the player, however far the enemy was; nothing has to be picked up. Every player in the run gets the same base amount, dead or alive.
  - Each map has a Gold multiplier (never less than its enemy power, so a harder map pays more). It multiplies together with the Gold upgrade and the Fortune item. The map picker shows it as a coin and `x1.5`, no words.
  - Gold is saved every 60 seconds during the run, when the run ends, and for one player when they press the Exit button; a player who disconnects keeps what was saved.
  - Design: [Gold and upgrades design](docs/superpowers/specs/2026-12-13-gold-upgrades-design.md).
- **Permanent upgrades (built):** bought with Gold in the lobby's Upgrades window. They only add base stats (HP, damage, shorter cooldown and attack speed as one stat, move speed, more Gold earned, luck) and never unlock new abilities. Five exist (HP, Might, Haste, Swift, Gold), 5 levels each; prices and per-level numbers are proposals. The window is a dark window with a glowing edge and a slanted blue banner, one card per upgrade with its total bonus, a sentence, a coloured bar of one part per level and a button with the coin and the price of the next level. The Backpack, Unlocks, Crests and Maps windows use the same frame, banner and X.
- **Luck:** the game has two kinds.
  - **Luck in a run (built):** better chest counts (see Run loop). It comes from the Clover item. A Gold upgrade for it is a proposal and is not built.
  - **Luck outside a run (built, owner, 2026-12-18):** raises the chance of higher tiers in crest boxes. It comes only from unlock progress made by playing, never from Gold or Robux: each map unlocked beyond the always-open ones (3 steps of +15%), each item unlocked beyond the starting ones (4 steps of +5%) and each weapon unlocked beyond the starting ones (5 steps of +7%), at most 100% (`Config/CrestLuck.luau`; the steps and amounts are proposals). It uses the rule of the chest luck in a run: with that chance the tier is drawn twice and the higher one stands, so full luck roughly doubles the chance of Rainbow and Secret.
  - The policy requires the effect of luck outside a run to be shown in numbers before a box is opened, and the displayed odds to update to match the player's luck (see docs/Clarifying Requirements for Paid Random Items.md). Because luck cannot be bought, Robux still never improves the odds.
- **Crests:** instead of characters, the player unlocks crests and equips exactly 1 before a run, like choosing a character. A crest sets the starting weapon, the items held from the start and 1-2 clear stat bonuses that apply for that run, with no special rules. Higher tiers give bigger bonuses, for example +50% attack speed; a Basic crest may give no bonus and only carry its starting weapon. Whether a bonus can come with a drawback (for example faster but less HP) is not decided. The words players read, the code and the saved data key are all `Crest` (the old `Kits` key is no longer read).
  - Crests come in tiers: Basic, Gold, Rainbow and Secret, and are unlocked by purchase or gacha. They are where the game earns Robux, through crest boxes (see Gacha).
  - **Copies and merge (built, owner, 2026-12-18):** a player owns copies of a crest per tier, not one. 100 copies of a crest at one tier merge into 1 copy of the same crest at the next tier (Basic to Gold to Rainbow to Secret, Secret is the top); the merge is a button, the result is not random, and different crests do not mix. A crest is one row of `Config.Crests` (its Basic version): a higher tier multiplies its stat bonus by 2 (Gold), 3 (Rainbow) or 5 (Secret), the weapon and the items held from the start stay the same (the multipliers and the 100 are proposals, in `Config.CrestTiers`). The player equips one crest at one tier. With 100 copies needed, merging is a sink for spare copies rather than a shortcut (proposal: with the placeholder box odds, rolling boxes would give higher tiers far faster; tune `MergeCost` when boxes exist).
  - The Crests window is a grid of tiles (icon, an edge in the colour of the tier, the number of copies in the corner), with a card at the side for the selected tile: weapon, items, bonus at that tier, and the buttons Equip, Buy and Merge. Design: [crest tiers and merge design](docs/superpowers/specs/2026-12-18-crest-tiers-merge-design.md).
  - A crest's bonus adds to the same stats an item raises (Might, Magnet and the others start at 0), so a crest's +5% Might and the Might item add up. Item slots are limited to 6, so the player decides what to raise.
  - The player's data is saved (copies of each crest per tier, the crest and tier equipped) and read by the lobby and by the run.
  - Design: [crest system design](docs/superpowers/specs/2026-12-10-kit-system-design.md) (it still says kit, as history).
- **Starter crest (free, owned by every player):** Basic. Starts the run with the Whip, no item, and gives +5% damage (Might). Every player always has at least 1 Basic copy of it, so equipping never fails. It has no price, so its copies cannot grow (and it cannot be merged) until crest boxes exist.
- **Crests for sale (built):** a copy of a crest is bought with Gold in the lobby's Crests window, as many times as the player likes (that is how copies exist before boxes), only once its starting weapon is unlocked. The server checks the price, the Gold and the unlock; a crest that is not for sale yet says which mission unlocks its weapon. Prices and bonuses are proposals.
  - **Gun Crest** (500 Gold a copy): starts with the Pistol and gives +10% move speed at Basic (+20% at Gold). It is the only one for sale now. 100 copies cost 50,000 Gold, a long Gold sink.
  - Parked until the unlock redesign (rows kept in a comment in `Config/Crests.luau`): Storm Crest (Lightning, Magnet 1, +15% XP) and Gale Crest (Wind Ring, Clover 1, +20% move speed, +20% Gold; it was a Gold-tier row, the Gold look is now the Gold tier of a crest).
  - Crest boxes are built with Gold only (see Gacha below).
- **Gacha (crest boxes):** the player opens crest boxes to get crests. Every box can roll any tier. Robux only buys boxes faster; it never gives a better chance or a tier that free players cannot get.
  - **Gold box (built, owner, 2026-12-18):** the first version is bought with Gold only (the price is a proposal, Common 300 Gold a chest), so it is not a paid random item and Robux does not touch it for now (Robux is for game passes). It rolls a crest from the player's pool and a tier from the odds of the chest's kind (Common: Basic 70%, Gold 25%, Rainbow 4.5%, Secret 0.5%; Rare, Epic and Legendary shift them towards higher tiers and cost more, all placeholders), improved by luck outside a run; each copy it gives merges and equips like any other. A player owns chests of four kinds (the Backpack): the Backpack's tile menu opens the owned ones (Use) and shows the luck and the odds of each tier (Chances). Chests are bought at the lobby's Shop (the green stall); a new player has none. What came up shows on a black screen as a grid of tiles with their tier edge, `xN` for a repeat, sorted by tier (highest first) and then by what was added last; every crest entry keeps the order it was added in (a number the player never sees) for that sort and for later sorting. A game pass that changed the box's odds, luck or number of rolls would make it a paid random item. Design: [crest box design](docs/superpowers/specs/2026-12-18-crest-box-design.md).
  - The notes below are for the stage that sells boxes for Robux (not built).
  - A crest can only be rolled once its starting weapon is unlocked, so each player's box pool is different and grows as they unlock weapons.
  - The odds shown must match that player's own pool and add up to 100%. When a tier has no crest the player can roll yet, its share is moved to the tiers that do have one, in proportion to their shares, and the adjusted numbers are shown. The odds are recomputed whenever the player unlocks a weapon.
  - Because boxes can be bought with Robux, the odds must be shown to the player. The policy summary is in [docs/Clarifying Requirements for Paid Random Items.md](<docs/Clarifying Requirements for Paid Random Items.md>); re-check the live policy when this stage starts.
  - Players in regions where paid random items are restricted get crests from a free box that is earned only through play (for example when winning a run) and cannot be bought. How it is earned and whether it shares the paid box's odds are not decided.
  - The drop rates and what a box costs in game currency are not decided. Crest boxes are different from the treasure chests that bosses drop.
- All saves use OwlData with ProfileStore.

## Party and flow

**Lobby and party**
- **Lobby:** a hub area the player can walk around, with places to go to for buying permanent upgrades, buying Gems and viewing what is unlocked. Where the player opens crest boxes and picks a crest and a map is not decided yet; the proposal is one place (NPC or station) for each. The hub is small: a player can walk to every point in about 10-15 seconds. Other players in the same lobby server can see each other. It uses the normal Roblox camera and controls (proposal).
- Before a run each player picks a crest, the party picks a map, then the run starts. In a party, the host picks the map, and it can be any map the host has unlocked, even if a friend has not. A friend who survives 20 minutes there also unlocks that map's next map for themselves. Whether this also applies to a stranger in the party is not decided; decide it with meta progression.
- **Party pads:** the first player on a pad is the host, others walk onto the same pad (3 at most) and the host presses Start. Anyone can join: no friends filter and no kick; players avoid each other and find a pad themselves. Details: [lobby and party design](docs/superpowers/specs/2026-12-07-lobby-party-design.md).
- **Start and Quick Play buttons:** two buttons at the bottom middle of the lobby screen. START is grey and does nothing until the player stands on a party pad as its host, then it turns green and starts that pad's run. QUICK PLAY (beside it) opens the Maps window with a PLAY button on every open map: the pick starts a run for the player alone at once, a solo party of 1, with no pad (it works while standing on a pad too).
- **Map pick on the pad:** the Maps window opens by itself for the host when they step onto a pad and closes when they step off; Select picks the map and closes it, so the Start button shows. Other players on the pad do not see it (the host's map is the party's).

**Run**
- The party is teleported to a reserved server that holds only that party (1-3 players). One place, two modes: the server decides lobby or run by checking whether it is a reserved server. After the run the players return to the lobby and the server writes the rewards.
- **Exit button in a run:** a red Exit tile on the left edge, under Settings, asks "Leave run?" (Leave / Stay) and, on Leave, sends only that player back to the lobby. The rest of the party's run goes on without them, and they cannot return to it. A solo run closes with its only player.
- **Rejoining a run (deferred, not built):** until it is built, a player who drops cannot return to that run, which goes on without them. The design for later: a party member who drops can return to the same run with the HP, weapons and items they had; one who was dead waits out the revive time that was left; nobody outside the party can join a run that has started; a solo run cannot be rejoined, because the server closes when its only player leaves. In the lobby they see a button to return (proposal).

**Maps**
- The game has multiple maps, each with its own enemies and its own difficulty; later maps are harder. The chosen map is sent to the reserved server when the party is teleported, and the server loads it. Layout, number of maps and rewards per map are not decided beyond the four below. How maps are built and added: [docs/MAPS.md](docs/MAPS.md); their enemy models: [docs/ENEMIES.md](docs/ENEMIES.md).
- Maps unlock one at a time in order. The main condition is to survive 20 minutes on the previous map in a run begun alone (a party run unlocks nothing yet); other conditions may be added later. The unlock is saved with the player's data and the Maps window shows the lock and a locked "More maps soon" row.
- Every map is the same size, 300 x 210 studs. Players walk freely inside it, held in by a limit near the edge; enemies appear just outside the limit and walk in, and are kept close to it. Trees and decor block no one.
- A map has one number, its enemy power: enemies do that times the damage and get a smaller Hp bonus, half of it, so Hp is always below the power. The map picker shows only a skull and `x1.2`, no words. Death is the same on every map. Power, Gold multiplier and unlock are proposals.

| Map | Power | Gold | Opens by | Look and enemies |
|---|---|---|---|---|
| Forest | 1.0 | 1.0 | open from the start | Closed forest arena: green floor with grass, flowers and small rocks to walk through, a loose row of round trees and two rows of tall pines behind, on a band 100 studs deep; no trees on the fighting ground. Its boss and shooter are borrowed by the other maps for now. |
| Farm | 1.2 | 1.5 | 20:00 on Forest | A fence on the walkable edge, a wall of hay bales, cornfield rows, a barn and silo on the north side; low vegetable plots and hay stacks in a checkerboard to walk through. Chasers Carrot Grunt and Cabbage Crawler, shooter Corn Gunner (slings stones), miniboss a big Cabbage Crawler; the boss is still the forest's. |
| Ninja | 1.4 | 2.0 | 20:00 on Farm | A walled village courtyard: sand yard with low decor, a low stone wall, a ring of ninja houses, an outer wall with a watchtower on each corner and a gate on the north, trees and mountains beyond (about 5500 props, frame rate still to be checked). Chasers Rogue Ninja, Puppet Warrior and Toad Summon (the Toad is the miniboss); shooter and boss are the forest's for now. |
| Mage | 1.7 | 2.5 | 20:00 on Ninja | A world of magic at night in violet and blue: dark stone floor with a painted rune circle, low mushrooms, crystal shards and rune stones, mana crystals as the light, ruined pillars, arches, obelisks and wizard towers round the outside, floating islands in the sky (about 2200 props; not yet seen in Studio). Chasers Imp Jester and Demon Brute (the Demon Brute is the miniboss), shooter Hex Warlock (throws an orb); the boss is the forest's (the Imp Caster is only a concept). |

The Skeleton (owner, 2026-12-20) is a chaser on every map: it is in each map's `Enemies.Chasers`, so it is also one of the models a miniboss can be.

Designs: [forest map](docs/superpowers/specs/2026-12-11-forest-map-design.md), [farm map and unlock](docs/superpowers/specs/2026-12-11-farm-map-unlock-design.md). Each map has its own music. The Forest band was sized for the old camera and is still to be judged with the default one.

## Architecture (chosen approach)

Lobby plus a reserved server per run. Enemies are data on the server, not Models.

- The server keeps enemy state (position, HP, type) in plain arrays and updates it in one loop. A spatial grid handles hit tests.
- The server sends enemy state to clients in batches at a fixed rate. Clients interpolate and draw enemies from a part pool.
- Weapons, hits, damage, XP, drops and rewards are computed on the server only. Clients send intent only (move, pick an upgrade).
- Player movement stays with the Roblox character; the server checks it (speed and bounds). This is the builder's call to detail.
- Every Client-callable method validates its arguments and is rate-limited, per the Security section of [DEVELOPMENT.md](DEVELOPMENT.md).

## Approaches considered

1. **Reserved server per run, enemies as data (chosen).** Scales to hundreds of enemies, keeps the server authoritative, and co-op works from day one. The cost is a custom replication layer and a 5-15 second load when entering a run.
2. **Reserved server, enemies as Humanoid Models.** The simplest to write, but it slows down at about 50-80 enemies. A real horde is not possible.
3. **Client simulates everything, server takes the final result.** The fastest to feel good, but the server does not control rewards, which breaks the currency and gacha rules, and co-op would need a rewrite.

## Build order

The work is four independent projects. Design and build them one at a time.

1. **Run loop**, starting with a small prototype that proves a full horde (100 enemies) runs smoothly through the replication layer, before other systems are built on it.
2. **Lobby and party:** party pads and teleport to the reserved server (built). Rejoining a run is deferred (owner, 2026-12-07); to build it, the run server must keep each player's loadout, HP and revive time by `UserId`, send the XP gems already on the ground to the returning player, and freeze a character that arrives during a pause.
3. **Meta progression:** data, currencies, permanent upgrades, crests.
4. **Gacha and monetization:** last, because it needs crests and an economy that already work.

## Left to the builder

- Replication details: send rate, batching, interpolation, pool size.
- Numbers: wave curve, XP curve, weapon stats, prices, drop rates.
- Weapon and item list, evolution rules, boss design (one boss per 5 minutes).
- Enemy and crest art, models, animations, effects, sound.
- Lobby UI.
