# Game Design: AnimeSurvivals

## Overview

A short-run, survivors-like Roblox game with an anime look. The player walks, the character attacks on its own, enemies come in growing waves, the player collects XP and picks upgrades on level-up. Runs last 30 minutes. Between runs, a meta layer (kits, permanent upgrades, gacha) gives players a reason to come back.

Solo play and co-op (up to 3 players: a host and up to 2 others, friends or strangers) use the same mode. A solo run is a party of 1.

Status: in development. Built: the run loop, the lobby with party pads and the teleport to a run, co-op (shared level-ups, graves and revive; the shared camera was removed, 2026-12-11), the forest map, level-ups, treasure chests, weapon evolution, the weapons and items listed below, saving of player data, and kits (one free kit and four bought with Gold, equipped in the lobby). Gold and permanent upgrades are built (2026-12-13), and weapon unlocks through missions (2026-12-14). Not built: the rest of meta progression (Gems, luck outside a run) and the gacha.

## Intent

The owner wants the Vampire Survivors feeling: easy to pick up (walk, collect, choose), with depth from build choices, and a reason to return tomorrow through meta progression. Short runs suit mobile and quick sessions.

## Goals

- One-thumb control. Movement is the only input during a run.
- Up to 150 enemies on screen without lag, server-authoritative (owner's decision, 2026-12-11; it was 200 on 2026-12-08 and 300+ before).
- Each level-up is a real choice that changes how the run plays.
- Solo or co-op with the same rules.
- Meta progression that makes the next run feel stronger and gives each kit a different play style.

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

The first camera was a fixed top-down camera above the player, tilted about 35 degrees from straight down, shared by the party (owner's decision, 2026-12-08). The owner deleted it on 2026-12-11 (`CameraController`, the shared frame and the camera lock) and on 2026-12-14 decided to keep Roblox's default camera: a run uses it, players walk freely inside the arena, and no new camera system is planned. Art style is stud voxel (blocky, studded bricks), like Steal a Brainrot (owner's decision), with an anime theme. The player uses the Roblox avatar; there are no custom playable character models (owner's decision, cheaper than modelling characters). Enemies, kits and names are original and only inspired by anime (owner's decision); real anime IP (names, items, likenesses) risks a takedown. The owner's cursed-finger example is a design inspiration only: the shipped kit gets an original name and look.

Input goes through named actions (OwlAction), per [DEVELOPMENT.md](DEVELOPMENT.md).

Over every player's head (owner, 2026-12-12) is the username in small white letters (owner, 2026-12-14: the big ones blocked the view) (Roblox's own name is hidden), and over it a tag for the owner (red, "Owner") or a tester (purple, "Tester"), seen by everyone in the lobby and in a run. `NamepadService`, the lists are in `ServerStorage/Config/Dev.luau`.

## HUD (in a run)

The run screen shows these three things (owner's decision): an HP bar, an XP bar (one shared bar for the whole party, across the full width at the bottom of the screen; owner's decision, 2026-12-08, it was at the top), and the weapons the player holds. The time until the next boss is not shown (owner's decision). A run clock, minutes and seconds counting up from 00:00, sits at the top middle of the screen (owner, 2026-12-12); it stands still while a level-up or chest pauses the run. Held items are shown as a small icon row above the weapons (owner, 2026-12-09). Teammate status is not shown on the HUD for now. The Gold collected in the run is shown in the top right corner, the number and then the coin (owner, 2026-12-14; under the clock from 2026-12-13, and before that no currency was shown). The level-up screen (owner, 2026-12-11) shows three navy cards (owner, 2026-12-14; redrawn 2026-12-15 in the lobby windows' navy), each with a pill with its kind (a weapon's blue, an item's green), its icon over slowly turning light rays (floating gently up and down; owner, 2026-12-14), its name, what it does and either a gold `NEW!` or a row of pips, one per level, with `Lv 2 → 3`, under the slanted "LEVEL UP!" banner of the lobby windows, and a bar that runs down to the random pick with the seconds under it (`Shared/LevelUpWindow`). It has no rarity tiers, reroll button or recipe panel. The chest screen (owner, 2026-12-11) is a window of slot reels, one per result, that spin and stop one after the other on the weapon or item that was upgraded, with its name and `Lv 2 → 3` under it; an evolution is the first reel (`Shared/ChestWindow`). The title is `NICE!` for 1 to 2 results, `RARE!` for 3 to 4 and `LEGENDARY!` for 5 to 6, with no evolution title (owner, 2026-12-11). The board is purple for 1 to 3 results and gold, with a glow, for 4 to 6; every result, an evolution too, sits on a band of white glass with a faint reflection (owner, 2026-12-11; the rainbow band was dropped); the light rays turning behind the board are purple on the purple board, an evolution counting as one result. Space or the button skips the spinning, then continues; the screen closes by itself after `Config.Chest.Seconds` (10). Sounds (owner gave them, 2026-12-12): the lid opening, a loop while the reels turn, a stop and a chime as each reel stops (a stronger one for the evolved result), and one sound at the end for NICE, RARE or LEGENDARY; they follow the SFX switch. The lobby screens are not designed yet.

**Backpack (owner, 2026-12-15; lobby only):** a `Backpack` tile on the right edge of the lobby opens a window with the weapons the player has unlocked and every item, which is what a level-up can offer them. Pointing at one (a tap on a phone) shows a card with its name and what it does. It does not say how to unlock a weapon; that is the Unlocks window. Design: [backpack design](docs/superpowers/specs/2026-12-15-backpack-design.md).

**Stats panel (owner, 2026-12-14; redrawn 2026-12-15 with a name, a value and a green chip per row, a stat nothing has changed grey):** a `Stats` button on the right edge of the run screen opens a panel on the right, next to the button, without pausing, with the player's own Max HP, move speed, damage, cooldown, attack size, pickup range, damage taken, XP, Gold and Luck bonuses, the kit's, the upgrades' and the items' added up (`Shared/StatSheet`, computed from what the server sends). A value something has raised is green, else grey. It is also up by itself while the player chooses a level-up. It is not in the lobby yet.

**End of a run (owner, 2026-12-14):** a dark panel in the middle of the screen (`Shared/RunSummaryWindow`) shows `YOU WIN!` or `RUN OVER`, the time survived, the party's kills and level, the player's Gold counting up from 0, the weapons and items held with their levels, what a mission unlocked in this run (only when something was), and the countdown back to the lobby. It shows no next goal. A player who leaves with the Exit button does not see it.

**Weapon and item frames (owner, 2026-12-14):** on the HUD, the level-up cards and the end screen a weapon or item sits in a thick pixel-style frame with `+level` in the corner (`Shared/SlotFrame`). Every frame is white-grey whatever the level (owner, 2026-12-15; it was gold, red and teal by level), and only an evolved weapon has a rainbow band (`Shared/SlotFrame`, `Shared/SlotTier` still says which one is evolved). The chest screen does not use it.

## Music

One OST track loops during a run (owner's decision, 2026-12-08), and each map has its own track (owner, 2026-12-11: `Music` in `Config/Maps/<Id>.luau`). It starts when the run starts, keeps playing while a level-up or chest pauses the game, and stops when the run is won or lost. The lobby has its own track that loops (owner gave it, 2026-12-10). A Settings window, in the lobby and in a run, has a Music switch and an SFX switch that mutes every sound except the music (owner, 2026-12-10); the switches set in the lobby carry into the run but are not saved after the player leaves the game.

## Hit feedback

A hit enemy flashes white, also on the hit that kills it, and a damage number floats up from it (owner's decision, 2026-12-08). Every player sees the flashes; a player sees only their own numbers (owner's decision). There are no critical hits, per-weapon colours or a setting to hide numbers.

A player taking damage flashes white and throws small red voxel cubes, with no damage number (owner's decision, 2026-12-08). Everyone in the party sees it. Contact damage is continuous, so the effect repeats every 0.5 s while it goes on (proposal). Blood has to be declared in Roblox's Maturity & Compliance questionnaire before publishing.

The hurt player also hears a hurt sound, at a slightly random pitch and not loud (owner's decision, 2026-12-08). Only that player hears it, as with XP pickups (proposal).

A katana cut plays a hit sound at a slightly random pitch and no swing sound (owner's decision, 2026-12-09). It plays once per cut, however many enemies it hits, and a player hears only their own katana (proposal).

A pistol shot plays its own hit sound, also at a slightly random pitch (owner, 2026-12-09). It plays at most once every 0.8 seconds and quieter than the other sounds, because the pistol fires every 0.4 seconds (owner, 2026-12-10: the sound on every shot was too much), and a player hears only their own pistol (proposal, as for the katana).

Blue's pulse plays its own sound once per pulse at a slightly random pitch, and a player hears only their own (owner gave the sound, 2026-12-09; the rest is proposal, as for the pistol).

## Cutscenes

Cutscenes exist only for opening a chest and for the gacha roll (owner's decision). Space skips them. There are no cutscenes for boss arrivals or map starts.

## Input

The only inputs are WASD for movement and Space (owner's decision). Space is used only to skip a cutscene. A chest opens when a player walks into it (owner's decision). There is no attack, aim, dash or skill button. On mobile, a thumbstick and an on-screen button for the Space action are a proposal. The actions are named (for example Move and Confirm) so other devices can be added later.

## Weapons

- Weapons fire automatically; there are many types (owner's decision), in the style of Vampire Survivors.
- Weapons must be unlocked by playing (owner's decision). A weapon that is not unlocked never appears in a run, including level-up offers. Weapons are unlocked by clearing a map and by completing missions, in the style of achievements (owner's decision). The exact missions, and which weapon each one unlocks, are not decided. A new player starts with 2-3 weapons already unlocked and 1 free Basic kit, so the first run can start at once and the first free box has more than one kit to roll (owner's decision). Which weapons these are is left to the builder. Unlocking weapons gives luck outside a run (see Meta progression). **Built (2026-12-14):** a new player has the Katana, Lance and Lightning (owner, 2026-12-15; the unlock rules for the rest are to be redesigned, and the bought kits are parked, only the Starter Kit is in the game for now). Pistol (play 5:00 of a run), Blue (the party reaches level 10) and Red (the party defeats 1000 enemies in one run) are unlocked by missions, saved the moment the goal is reached, for every player in the run, alive or dead. A level-up offers a player only the weapons they have unlocked. The lobby's Unlocks window (owner, 2026-12-14) is a checklist: "Unlocked: N of M" on top, then one line per mission with a tick box, what to do and the icon of the weapon it gives. The values are proposals (`Config/Missions.luau`). Missions do not yet unlock by clearing a map, and luck is not built. For everyone Blue, Red, Seal, Gale Ring and Ember Steps are locked for now (owner, 2026-12-15; the unlock rules are to be designed, only Pistol keeps its mission): their missions show as `????`, cannot be finished, and saved ones are ignored, so there is no Purple either. The code stays for tests and `/give` still works (`ServerStorage/Config/Dev.luau`, `Locked`). Design: [weapon unlock design](docs/superpowers/specs/2026-12-14-weapon-unlock-design.md).
- A player holds up to 6 weapons and up to 6 items at once, in separate slots (owner's decision). Items are passive pickups offered on level-up in the 3-item rounds.
- One of the weapons is a Katana (owner's decision, 2026-12-08). It swings toward the nearest enemy by itself, hits every enemy in an arc, and swings left and right in turn. Between swings the blade stays out: it floats up and down where the last swing ended and follows the player, and each swing is drawn as a rising diagonal, a falling one or a level one, while the area it hits stays the same (owner's decision, 2026-12-09). Each level makes it longer and wider. Design: [katana weapon design](docs/superpowers/specs/2026-12-08-katana-weapon-design.md).
- There are 9 items, one stat each, up to level 5, except Reach which goes up to level 8 with +10% per level (owner's decision, 2026-12-09): Might (damage dealt), Haste (weapon cooldown), Magnet (pickup range), Swift (move speed), Reach (attack size, owner's decision 2026-12-09: a swing with an arc gets longer and wider, a shot with a splash hurts a bigger circle around its target, and Blue's circle around the player grows) and Guard (damage taken, from contact and projectiles). Two more (owner, 2026-12-14): **Insight** (+8% XP per level, only on the gems its holder collects, since the XP bar is the party's) and **Fortune** (+10% Gold per level, only on the Gold earned from the moment it is held; it adds to the permanent Gold upgrade). Per-level numbers are proposals in `Config.Items`. And **Clover** (owner, 2026-12-14; a clover leaf): +10% chest luck per level, see the chest rule under Run loop. With 6 item slots and 9 items, a player has to choose which ones to leave. **Unlocked items (owner, 2026-12-15):** a new player has Guard, Haste, Might, Magnet and Swift; a level-up offers only unlocked items, and the Backpack shows them as `5 / 9` (`Config.Unlocked.Items`). Four more unlock by a goal counted across all of the player's runs (owner, 2026-12-15; the numbers are proposals in `Config/ItemUnlocks.luau`): **Clover** by opening 10 chests, **Insight** by collecting 2000 XP gems and **Fortune** by spending 500 Gold, and **Reach** by the party defeating 3000 enemies (every player in a run gets the run's kills added, alive or dead). The Unlocks window shows them with their progress. Design: [item unlock design](docs/superpowers/specs/2026-12-15-item-unlock-design.md).
- One of the weapons is Lightning (owner, 2026-12-11), like the Lightning Ring of Vampire Survivors: every 2 seconds a bolt strikes 1 random enemy within 30 studs and hurts only that enemy at level 1 (owner, 2026-12-11: level 1 was too strong); each level after widens a circle around the strike that hurts everything in it, and every second level it strikes one more. One of the weapons is Lance (owner, 2026-12-11): whenever an enemy is in reach (at most every 1.8 seconds, like the Katana it does not swing at nothing) the character thrusts a spear at the nearest enemy in front of it (it never locks onto one behind; with none ahead, the way it faces) and hits everything in a short lane in front of it, pushing them back (a boss is hurt but not pushed). The numbers in `Config.Weapons.Lightning` and `Config.Weapons.Lance` are proposals.
- One of the weapons is Blue (owner's decision, 2026-12-09): every 3 seconds glowing blue orbs turn around the player for a second (like the King Bible of Vampire Survivors). While they turn, the whole circle around the player is hit and pushed back 4 times, a quarter of a second apart, so enemies are held off for that second; the hit is the circle, not the orbs (owner chose this, 2026-12-10). A boss is hurt but not pushed. Each level makes the circle bigger, the hits stronger and the cooldown shorter. The numbers in `Config.Weapons.Blue` are proposals. Design: [pulse weapon design](docs/superpowers/specs/2026-12-09-pulse-weapon-design.md).
- One of the weapons is Red (owner's decision, 2026-12-10): every 2 seconds a bolt flies out in front of the character, the way it faces, whether or not an enemy stands in the lane (owner, 2026-12-10, like the Knife of Vampire Survivors), and hits everything in a lane 8 studs wide and 30 long. A hit enemy is carried along the shot to the end of the lane, wherever it stood in it (owner, 2026-12-10); a boss is hurt but not carried. It looks like Blue's orb, smaller and red. Each level makes the lane longer, the hit stronger and the cooldown shorter, and the Reach item lengthens and widens the lane. The numbers in `Config.Weapons.Red` are proposals.
- Purple is the first evolved weapon (owner's decision, 2026-12-10): Blue and Red, both at their top level, merge into it on opening a boss chest. It has no levels. Every 12 seconds, whether or not an enemy is near, Blue's and Red's orbs come together above the character's head, merge into one Purple orb that grows, and then it blasts with a big purple boom: everything in a circle (120 studs, the whole camera view, owner 2026-12-10) around the character takes very heavy damage at the moment of the blast. The blast plays its own sound once and a player hears only their own (owner gave the sound, 2026-12-10), and the whole screen flashes purple for everyone. Purple is not the weapon that beats the 30:00 boss: the owner wanted the evolution system first. The numbers in `Config.Weapons.Purple` and `Config.Weapons.Purple.Fx` are proposals.
- The rest of the weapon types, their levels and their unlock conditions are not decided yet.
- **Three more weapons (owner, 2026-12-14; built):** **Seal** lays a talisman circle under the player every 5 seconds that burns what stands in it for 3 seconds. **Gale Ring** is thrown at the nearest enemy, flies out and comes back to the player, cutting on both ways. **Ember Steps** leaves patches of fire where the player walks; standing on two does not hurt more. They freeze while the run is paused and have no evolutions yet. Missions unlock them: survive 10:00 (Seal), reach party level 20 (Gale Ring), defeat 3000 enemies in one run (Ember Steps). All numbers are proposals.
- A kit can only be rolled from a kit box after its starting weapon has been unlocked (owner's decision). So the set of kits a player can roll depends on the weapons they have unlocked.

## Run loop

Calls marked (proposal) are not yet confirmed by the owner and can change.

- A run lasts 30 minutes. A boss spawns every 5 minutes (5:00, 10:00, 15:00, 20:00, 25:00, 30:00) (owner's decision).
- **Miniboss (owner, 2026-12-12; built):** every 2 minutes (2:00, 4:00, ... 28:00, none at 30:00) a big bat, the CaveBat model drawn 3 times a chaser's size, comes in from the edge and walks at the party like a chaser. Killing it drops a treasure chest, the same as a boss (so an evolution can come out of it too). It is never pushed or held back (like a boss). At 10:00 and 20:00 it comes together with the boss. The numbers are `Config.Enemy` (kind 6: 300 Hp, speed 5, 4 damage a second on contact, `MiniScale`, `MiniBoxes`) and `Config.Timeline.MiniEvery`, all proposals.
- The 30:00 boss is a very hard enemy that kills the player to force the run to end (owner's decision). It can only be beaten with evolved weapons. Evolution is built, but nothing balances the fight against this boss yet (owner's decision).
- **Death (owner, 2026-12-12; built):** the 30:00 boss is Death (`Assets/Enemies/Bosses/Death`, kind 4). It appears when the clock reaches 30:00 and the run does not end then: it goes on until the whole party is dead. Death runs faster than a player (50 studs a second against 16), has 500,000 Hp (not grown by run time) and hits for 200 a second on contact, 600 at 30:00 against the player's 100 Hp. It is never pushed, drops no chest, and is drawn about 14 studs tall. The numbers are `Config.Enemy.Speeds`, `Hp`, `ContactDps` (4th entry), `FinalLook` and `FinalScale`, and are proposals.
- Surviving until the 30:00 boss spawns counts as a win (owner's decision). The Gem reward for a win is a proposal.
- Difficulty rises steadily through the whole run, and each boss (every 5 minutes) is a peak (owner's decision). The exact curve (spawn rate, enemy stats, enemy types over time) is not decided and is tuned after playtests.
- The character attacks automatically with its weapons.
- Defeated enemies drop XP gems. Collecting enough XP levels the player up. At most 400 gems lie on the ground (owner, 2026-12-12, the rule of Vampire Survivors): past that, the XP of every new drop grows one consolidated gem instead of making a new one, so the ground never fills up. A gem is blue up to 2 XP, green up to 9 and red from 10, with no top, so the consolidated gem changes colour as it grows (`Config.Gem.Tiers`); it lies where the first overflow dropped and a new one starts after it is collected. A normal gem is worth 1 XP (`Config.Gem.Xp`).
- On level-up the game randomly shows either 3 weapon offers or 3 item offers (owner's decision), and the player picks 1 of the 3. Offers can be a new weapon/item or an upgrade to one already owned. The weapon-or-item chance is left to tuning.
- **Auto level-up (owner, 2026-12-11):** a Settings switch, off by default (it was on only while the game was in development; owner, 2026-12-12), in the lobby and in a run (it carries from the lobby into the run, and is not saved after the player leaves). With it on, the server picks one of the 3 offers at random for that player as soon as it is their turn, with no screen and no pause for anyone; the rotation, the offers and the dead-player skip are unchanged. Turning it on while their own choice is open picks for them at once. The rule is the same as when the 10 seconds run out.
- Weapons evolve only when a boss chest is opened (owner's decision, 2026-12-10). Two kinds of recipe: two named weapons, both at their top level, merge into one new weapon (both are removed and the new one takes a slot); or one weapon at its top level plus a named item at any level turns the weapon into its evolved form (the item stays). When a recipe is ready for the opener, one of the chest's rolled results is always the evolution, so a chest that rolled N results gives 1 evolution and N-1 upgrades. The chest panel shows the evolution as a purple first line, for example `Blue + Red → Purple`. A weapon an evolution used up is never offered again on a level-up, as if the player still held it at its top level, but its slot is free (owner, 2026-12-10). The recipes are in `Config.Evolutions`. Design: [weapon evolution design](docs/superpowers/specs/2026-12-10-weapon-evolution-design.md).
- Killing a boss drops a treasure chest (owner's decision). Any player can open it by walking into it. It randomly upgrades 1 to 6 things the opener already owns, depending on luck, and the whole party pauses while it is open (owner's decision). The count is drawn from fixed odds: 1 thing 50%, 2 25%, 3 12%, 4 7%, 5 4%, 6 2% (owner approved, 2026-12-08). The opener's luck (owner, 2026-12-14; built) is the chance that the count is drawn a second time and the higher one stands; only the Clover item gives it for now, +50% at level 5. Each thing gains one level and none is picked twice in one chest; with fewer upgradable things than the count, all of them gain a level.
- The run ends when every player is dead. Reaching 30:00 counts as the win (the end screen then says so), but the run goes on, with Death after the party. Rewards are paid by the server.

## Pacing targets (proposal)

Starting numbers, not final. The owner approved writing them down as a starting point. Tune them after playtests, once we know how much Gold and how many Gems a run gives.

| When | What the player should have |
|---|---|
| After the first run | Enough Gold for at least 1 permanent upgrade, and 1 free kit box (teaches the system) |
| Day 1 (about 5-8 runs) | Map 2 unlocked, several permanent upgrade levels, 2-3 boxes opened |
| Week 1 | Maps 3-4 unlocked, probably a Gold kit |
| Month 1 | Permanent upgrades nearly full, a Rainbow kit if lucky |
| Long term (months) | Secret kit as the last goal, very rare, free players can get it too |

Starting box odds (placeholder): Basic 70%, Gold 25%, Rainbow 4.5%, Secret 0.5%. These must be shown to players before they open or buy a box.

## Enemies

Rules from the owner (owner's decision):

- Each map has its own set of enemies (see Maps).
- There are two kinds of enemy behavior. Most enemies are **chasers**: they walk toward the player and deal damage on contact. A smaller share are **shooters**: they fire projectiles in random directions, in a bullet-hell style. A shooter stops while it draws and shoots (owner's decision, 2026-12-08).
- Enemies of the same kind differ only in stats (HP, speed, damage) and look.
- Bosses are chasers that are big, have a lot of HP and hit hard (owner's decision). They have no special moves, no projectiles and no minions. A boss spawns every 5 minutes; defeating one drops a treasure chest. The 30:00 boss is the exception: it is nearly unkillable and force-ends the run (see Run loop).

Shooter projectiles are extra data the server must update and replicate, so the number of live enemy projectiles needs a limit. The exact limit and the shooter share per map are left to the builder and to tuning.

## Co-op: shared XP and level-ups

Rules from the owner (owner's decision):

- The party has one shared XP bar, shown at the bottom of the screen. XP gems picked up by any player fill that same bar, so players do not compete for gems.
- When the bar fills, the party levels up and one player at a time chooses the upgrade. The owner's example is a rotation: level 1 goes to player 1, level 2 to player 2, and so on in a loop. The owner also mentioned a random pick as a possible alternative; this document uses the rotation.
- A dead player (a grave) is skipped, and the choice goes to a living player.
- A solo run works the same way with a party of 1.

- The game pauses for everyone while that player chooses (owner's decision): enemies, projectiles, damage, XP pickup and the run clock stand still. Nobody can walk while the choice is open: every character stands still (owner, 2026-12-12; from 2026-12-09 to then only the choosing player stood still). The pause has to be done on the server, because the server runs the enemies.
- The choice has a time limit of 10 seconds (owner, 2026-12-12; it was 30). When it runs out, the server picks one of the 3 offers at random for that player (owner's decision). If the chosen player leaves the game during the pause, the choice goes to the next living player in the rotation (proposal, follows from the limit; not yet confirmed by the owner).

## Co-op: death and revive

Rules from the owner (owner's decision unless marked):

- The camera lock on the corpse and the shared frame that held the party together are removed (owner, 2026-12-11: free, no camera lock), and the default camera stays (owner, 2026-12-14). The dead player cannot move.
- A dead player becomes a grave while waiting (owner's decision; a coffin until 2026-12-12). The grave is a target: every weapon of the living hits it like an enemy (it never moves, hurts no one, drops no XP and counts as no kill), and the damage it still needs is written above it (owner, 2026-12-12; model `Assets/Grave`).
- When the grave has taken `Config.Party.GraveHp` damage (300, grown by run time like enemy HP; a proposal) it breaks and the dead player comes back with half HP, at the position of the grave (owner, 2026-12-12). There is no timer any more (it was 30 seconds), so a dead player waits until a teammate does the damage.
- Enemies near a corpse get stronger (more HP and damage), as if they eat the body.
- A player can die and revive any number of times in a party.
- A solo run (party of 1) ends when the player dies (owner's decision).
- A party run ends the moment every player is dead at the same time (owner's decision).

A player who dies becomes a grave where they died and comes back there. Players now walk freely, limited only by the edge of the arena (see Maps), so a teammate may die far from the others.

## Meta progression

- **Currencies:** Gold (every run) and Gems (harder rewards, e.g. winning a run). Names and sources are a proposal.
- **Earning Gold (owner, 2026-12-13; built):** 1 Gold every 6 seconds of the run clock and 1 for every 10th kill of the party (proposals, `Config.Gold`). A kill that pays throws a gold coin that flies to the player, however far the enemy was; nothing has to be picked up. Every player in the run gets the same base amount, dead or alive. **Map Gold multiplier (owner, 2026-12-15):** each map multiplies the Gold of a run on it (`GoldMultiplier` in the map file: Forest 1.0, Farm 1.5, proposals), never less than its enemy power, so a harder map pays more. It multiplies together with the Gold upgrade and the Fortune item, and the map picker shows it as a coin and `x1.5`, no words. It is saved every 60 seconds during the run (owner, 2026-12-14), when the run ends, and for one player when they press the Exit button; a player who disconnects keeps what was saved. Design: [Gold and upgrades design](docs/superpowers/specs/2026-12-13-gold-upgrades-design.md).
- **Permanent upgrades:** bought with Gold. They only add base stats (owner's decision): HP, damage, shorter cooldown, move speed, attack speed, more Gold earned, and luck. They do not unlock new abilities. **Built (2026-12-13):** five upgrades, HP, Might, Haste (shorter cooldown and attack speed are one stat), Swift and Gold, 5 levels each, prices 50, 100, 200, 350, 500, bought in the lobby's Upgrades window (a dark window with a glowing edge and a slanted blue banner, one card per upgrade with its total bonus, a sentence, a coloured bar of one part per level, and a button with the coin and the price of the next level in the corner; owner's reference picture, 2026-12-15; the Backpack, Unlocks, Kits and Maps windows use the same frame, banner and X, `Shared/BannerWindow`); per-level numbers are proposals in `Config/Upgrades.luau`. Luck is not built. The game has two kinds of luck (owner's decision):
  - **Luck in a run (owner, 2026-12-14; built):** it gives better chest counts (see Run loop). It comes from the Clover item. A Gold upgrade for luck that gives this kind is a proposal and is not built.
  - **Luck outside a run:** raises the chance of higher tiers in kit boxes (owner's decision). It comes only from unlock progress made by playing, never from Gold or Robux (owner's decision). The owner's examples: unlocking 3 maps gives some luck, unlocking 4 weapons gives some luck. The exact milestones and amounts are not decided.
  - The policy requires the effect of luck outside a run to be shown in numbers before a box is opened, and the displayed odds to update to match the player's luck (see docs/Clarifying Requirements for Paid Random Items.md). Because luck cannot be bought, Robux still never improves the odds.
- **Kits (owner's decision):** instead of characters, the player unlocks kits and equips one before a run, like choosing a character. Each kit gives stats that apply for that run and sets the starting weapon (owner's decision). A kit is the starting weapon plus 1-2 clear stat bonuses, with no special rules (owner's decision). Higher tiers give bigger bonuses, for example +50% attack speed; a Basic kit may give no stat bonus and only carry its starting weapon (owner's decision). Whether a bonus can come with a drawback (for example faster but less HP) is not decided. Example from the owner: a cursed-finger kit. The player equips exactly 1 kit per run (owner's decision). Kits come in tiers: Basic, Gold, Rainbow and Secret (owner's decision). Kits are unlocked by purchase or gacha. Kits are where the game earns Robux (owner's decision), through kit boxes (see Gacha). The first kit is **Starter Kit** (owner's decision, 2026-12-10; first named Broken Kit, its id in the data is still `Broken`): Basic, free, owned by every player from the first run. It starts the run with the Katana and the item Guard at level 1 (held in an item slot, it levels up like any item) and gives +15% Might. A player has stats (Might, Magnet and the others) that start at 0, and a kit adds to them from the first second; picking an item adds to the same stat, so the kit's +15% Might and the item Might add up (item slots are limited to 6 so the player decides what to raise). The player's data is saved (kits owned, kit equipped) and read by the lobby and by the run. Design: [kit system design](docs/superpowers/specs/2026-12-10-kit-system-design.md).
- **Kits for sale (owner, 2026-12-14; built):** four kits are bought with Gold in the lobby's Kits window, and only once their starting weapon is unlocked: **Lancer Kit** (Basic, 300: Lance, Reach 1, 15% less damage taken), **Storm Kit** (Basic, 500: Lightning, Magnet 1, +15% XP), **Pistol Kit** (Basic, 500: Pistol, 15% shorter cooldown) and **Gale Kit** (Gold, 1500: Gale Ring, Clover 1, +20% move speed, +20% Gold). The server checks the price, the Gold and the unlock. A kit that is not for sale yet says which mission unlocks its weapon. Prices and bonuses are in `Config/Kits.luau` and are proposals. Kit boxes are not built.
- **Gacha (kit boxes):** the player opens kit boxes to get kits (owner's decision). Every box can roll any tier: Basic, Gold, Rainbow or Secret (owner's decision). Robux only buys boxes faster; it never gives a better chance or a tier that free players cannot get (owner's decision). A kit can only be rolled once its starting weapon is unlocked, so each player's box pool is different and grows as they unlock weapons. The odds shown must match that player's own pool, and must add up to 100% (see the policy summary). When a tier has no kit the player can roll yet, its share is moved to the tiers that do have one, in proportion to their shares, and the adjusted numbers are shown, adding up to 100% (owner's decision). The odds are recomputed whenever the player unlocks a weapon. The drop rates and what a box costs in game currency are not decided. Because boxes can be bought with Robux, the odds must be shown to the player. The policy summary and what it means for us are in [docs/Clarifying Requirements for Paid Random Items.md](<docs/Clarifying Requirements for Paid Random Items.md>); re-check the live policy when this stage starts. Players in regions where paid random items are restricted get kits from a free box that is earned only through play (for example when winning a run) and cannot be bought (owner's decision). How the free box is earned and whether it shares the paid box's odds are not decided. Kit boxes are different from the treasure chests that bosses drop.
- All saves use OwlData with ProfileStore.

## Party and flow

- **Lobby:** a hub area the player can walk around (owner's decision), with NPCs or places to go to for buying permanent upgrades, buying Gems, and viewing what is unlocked (owner's decision). Where the player opens kit boxes and picks a kit and a map is not decided yet; the proposal is one place (NPC or station) for each. A party is formed on party pads (below). The hub is small: a player can walk to every point in about 10-15 seconds (owner's decision). Other players in the same lobby server can see each other. The lobby uses the normal Roblox camera and controls (proposal). Before a run each player picks a kit, the party picks a map, then the run starts (owner's decision). In a party, the host picks the map, and it can be any map the host has unlocked, even if a friend has not unlocked it (owner's decision). A friend who survives 20 minutes there also unlocks that map's next map for themselves (owner's decision). Whether this also applies to a stranger in the party is not decided; decide it with meta progression.
- **Maps:** the game has multiple maps (owner's decision). The chosen map is sent to the reserved server when the party is teleported, and the server loads that map. Each map has its own set of enemies (owner's decision) and its own difficulty, and later maps are harder (owner's decision). Maps unlock one at a time in order (owner's decision). The main unlock condition is to survive 20 minutes on the previous map (owner's decision); e.g. surviving 20 minutes on map 1 unlocks map 2. Other conditions may be added later. Map layout, number of maps and rewards per map are not decided yet.
- **Forest map (owner, 2026-12-11; built):** the first map is a closed forest arena, 300 x 210 studs: a green floor with grass, flowers and small rocks to walk through, one loose row of round trees (16 to 26 studs) round it and two rows of tall pines behind (28 to 72 studs), on a band 100 studs deep (owner's new forest, 2026-12-14; built by `Shared/ForestArena`). The fighting ground in the middle has no trees (owner, 2026-12-11). Trees block no one; players are held inside the arena by a limit 4 studs in from the edge. Enemies appear outside it, in the trees, 2 to 10 studs past that limit (owner, 2026-12-11), and walk in to the players; they are kept within 10 studs past it. Outside the band the ground is dark green. The data is `Config/Maps/Forest.luau`, chosen in the lobby's Maps window (owner, 2026-12-11): the pick travels with the teleport (the host's pick for a party) and the run server loads it. **Farm (owner, 2026-12-11; second map):** the same size, with a fence on the edge of the walkable ground, a wall of hay bales, cornfield rows and a barn and silo on the north side, and in the yard low veg plots (cabbage, pumpkin, beet) and hay stacks in a checkerboard that players walk through (owner's new farm, 2026-12-14) (`Config/Maps/Farm.luau`, built by `Shared/FarmArena` from the owner's `Farm.luau`). Its enemies are its own (owner's models, 2026-12-14): the chasers Carrot Grunt and Cabbage Crawler and the shooter Corn Gunner, which slings stones; a big Cabbage Crawler is the miniboss (proposal) and the boss is still Forest's. Each map names its own enemy and boss models and its difficulty (owner, 2026-12-14; built: `Enemies` and `Difficulty` in `Config/Maps/<Id>.luau`); a map has one number, its enemy power (owner, 2026-12-15; `Power` in the map file, Forest 1.0 and Farm 1.2, proposals): enemies do that times the damage and get a smaller Hp bonus, half of it (`Config.Enemy.HpShare`), so Farm enemies do 20% more damage and have 10% more Hp than Forest's, and Hp is always below the power. The map picker shows only a skull and `x1.2`, no words, and does not say how it is spent, and Death is the same on every map. It is locked until the player survives 20:00 on Forest in a run they began alone (a party run unlocks nothing yet); the unlock is saved with the player's data and the Maps window shows the lock. The window also shows a locked "More maps soon" row. Design: [farm map and unlock design](docs/superpowers/specs/2026-12-11-farm-map-unlock-design.md). Design: [forest map design](docs/superpowers/specs/2026-12-11-forest-map-design.md). The band was sized for the old camera and is still to be judged with the default one.
- **Run:** the party is teleported to a reserved server that holds only that party (1-3 players).
- **Rejoining a run (owner's decision; deferred by the owner on 2026-12-07, not built):** until it is built, a player who drops cannot return to that run, which goes on without them. The design for later: a party member who drops can return to the same run with the HP, weapons and items they had. One who was dead waits out the revive time that was left. Nobody outside the party can join a run that has started. A solo run cannot be rejoined, because the server closes when its only player leaves. The returning player appears inside the party's camera frame (proposal). In the lobby they see a button to return (proposal).
- One place, two modes: the server decides lobby or run by checking whether it is a reserved server.
- After the run the players return to the lobby and the server writes the rewards.
- **Exit button in a run (owner, 2026-12-11; moved and renamed from Lobby, 2026-12-14):** a red Exit tile on the left edge, under Settings, asks "Leave run?" (Leave / Stay) and, on Leave, sends only that player back to the lobby. The rest of the party's run goes on without them, and they cannot return to it (rejoining is not built). A solo run closes with its only player.
- **Start and Quick Play buttons (owner, 2026-12-15; the big Play button of 2026-12-10 is gone):** two buttons at the bottom middle of the lobby screen. START is grey and does nothing until the player stands on a party pad as its host, then it turns green and starts that pad's run. QUICK PLAY (beside it) opens the Maps window with a PLAY button on every open map: the pick starts a run for the player alone at once, a solo party of 1, with no pad (it works while standing on a pad too).
- **Map pick on the pad (owner, 2026-12-15):** the Maps window has no tile any more. It opens by itself for the host when they step onto a pad and closes when they step off; Select picks the map and closes it, so the Start button shows. Other players on the pad do not see it (the host's map is the party's).
- **Party pads (owner's decision):** the first player on a pad is the host, others walk onto the same pad (3 at most) and the host presses Start. Anyone can join: there is no friends filter and no kick; players avoid each other and find a pad themselves. Details: [lobby and party design](docs/superpowers/specs/2026-12-07-lobby-party-design.md).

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

1. **Run loop**, starting with a small prototype that proves a full horde (150 enemies) runs smoothly through the replication layer, before other systems are built on it.
2. **Lobby and party:** party pads and teleport to the reserved server (built). Rejoining a run is deferred (owner, 2026-12-07); to build it, the run server must keep each player's loadout, HP and revive time by `UserId`, send the XP gems already on the ground to the returning player, and freeze a character that arrives during a pause.
3. **Meta progression:** data, currencies, permanent upgrades, kits.
4. **Gacha and monetization:** last, because it needs kits and an economy that already work.

## Left to the builder

- Replication details: send rate, batching, interpolation, pool size.
- Numbers: wave curve, XP curve, weapon stats, prices, drop rates.
- Weapon and item list, evolution rules, boss design (one boss per 5 minutes).
- Enemy and kit art, models, animations, effects, sound.
- Lobby UI.
