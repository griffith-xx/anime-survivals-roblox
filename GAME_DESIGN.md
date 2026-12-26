# Game Design: Stud Survivors

## Overview

A short-run, survivors-like Roblox game with an anime look. The player walks, the character attacks on its own, enemies come in growing waves, the player collects XP and picks upgrades on level-up. Runs last 15 minutes. Between runs, a meta layer (crests, permanent upgrades, gacha) gives players a reason to come back.

Solo play and co-op (up to 3 players: a host and up to 2 others, friends or strangers) use the same mode. A solo run is a party of 1.

Status: in development. Built: the run loop, the lobby with party pads and the teleport to a run, co-op (shared level-ups, graves and revive), four maps, level-ups, treasure chests, weapon evolution, pickups, the weapons and items below, saving of player data, crests (a free one, the others from unlocks and crest boxes, with copies in four tiers that merge, equipped in the lobby), crest boxes opened with Gold with luck outside a run, Gold, permanent upgrades, weapon and item unlocks, a daily reward, two game passes and a paid revive. Not built: Gems and crest boxes bought with Robux.

## Intent

The owner wants the Vampire Survivors feeling: easy to pick up (walk, collect, choose), with depth from build choices, and a reason to return tomorrow through meta progression. Short runs suit mobile and quick sessions.

## Goals

- One-thumb control. Movement is the only input during a run.
- Up to 200 enemies on screen without lag, server-authoritative.
- Each level-up is a real choice that changes how the run plays.
- Solo or co-op with the same rules.
- Meta progression that makes the next run feel stronger and gives each crest a different play style.

## Non-goals

- No manual aiming, no dodge/dash button in a run, no combo input.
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

Over every player's head is the username in small white letters (Roblox's own name is hidden), and over it a tag for the owner (red, "Owner") or a tester (purple, "Tester"), seen by everyone in the lobby and in a run, and the same tag stands in its colour before their name in the chat. A flat deep-blue ring on the ground under the player's own character tells them which one is theirs; nobody else's character has it.

## Screens

The game is played in landscape only, on phones and tablets too. The run screen shows an HP bar, the party's XP bar, the run clock, the held weapons and items, the teammates' weapons and items (in place of Roblox's player list) and the Gold of the run; the lobby has a block of window tiles on its left edge. Every screen and window (HUD, level-up, chest, end of a run, stats, Backpack, Shop, Index): [docs/UI_DESIGN.md](docs/UI_DESIGN.md).

## Music

One OST track loops during a run, and each map has its own track. It starts when the run starts, keeps playing while a level-up or chest pauses the game, and stops when the run is won or lost. The lobby has its own track that loops. A Settings window, in the lobby and in a run, has a Music switch and an SFX switch that mutes every sound except the music; the switches set in the lobby carry into the run but are not saved after the player leaves the game.

## Hit feedback

- **Enemy hit:** a hit enemy flashes white, also on the hit that kills it. At most 25 enemies start a flash in one frame, so a blast on a whole horde flashes only some of them. A damage number floats up from it. Every player sees the flashes; a player sees only their own numbers. No per-weapon colours, no setting to hide numbers.
- **Critical hit:** a chance, from the SpiritMask item, that a hit does double damage (proposal). Its number is yellow-orange, bigger and ends in `!`. The server marks a critical hit by sending its damage with a minus sign.
- **Player hurt:** the player flashes white and shows a red number with the HP lost. HP gained (NoodleBowl, Vitality, a revive) shows as a green `+` number. Both add up what changed in half a second. Everyone in the party sees the flash; a player sees only their own numbers (proposal). Contact damage is continuous, so the effect repeats every 0.5 s while it goes on (proposal).
- **Sounds:** only the player who causes or suffers it hears it (proposal), each at a slightly random pitch.
  - Hurt: not loud.
  - Katana: a hit sound, once per cut however many enemies it hits, and no swing sound.
  - Pistol: its own hit sound, at most once every 0.8 s and quieter than the others, because it fires every 0.4 s.
  - Blue: its own sound once per pulse.
  - XP pickups are heard only by the one who picks them up.

## Cutscenes

Cutscenes exist only for opening a chest and for the gacha roll. Space skips them. There are no cutscenes for boss arrivals or map starts.

## Input

In a run the only inputs are WASD for movement and Space. Space is used only to skip a cutscene. In the lobby Space also jumps, with a second jump in the air, and Shift turns running on and off (a touch device gets a RUN button). A chest opens when a player walks into it. A run has no attack, aim, dash or skill button. On mobile, a thumbstick and an on-screen button for the Space action are a proposal. The actions are named (for example Move and Confirm) so other devices can be added later.

## Weapons and items

Weapons fire automatically; there are many types, in the style of Vampire Survivors. Items are passive, one stat each. A player holds up to 6 weapons and up to 6 items at once, in separate slots; a level-up offers either 3 weapons or 3 items. A weapon or item the player has not unlocked never appears in a run, including level-up offers (one already held is still upgraded). Weapons evolve when a chest is opened (see Chests and evolution under Run loop).

- How each weapon behaves, how weapons unlock and the evolution recipes: [docs/WEAPON_DESIGN.md](docs/WEAPON_DESIGN.md).
- How each item behaves and how items unlock: [docs/ITEM_DESIGN.md](docs/ITEM_DESIGN.md).
- Numbers per weapon, item and crest (damage, cooldown, range, per level, unlock): [spreadsheets/GameData.xlsx](spreadsheets/GameData.xlsx); all of them are proposals. The sheet is updated only now and then, so it can lag behind the latest values: `Config` is the truth.

## Run loop

Calls marked (proposal) are not yet confirmed by the owner and can change. Numbers are in `Config`.

**Timeline**
- A run lasts 15 minutes. Maps have no boss: a miniboss comes every 1:12, a pack of 2 more at 3:00, 6:00, 9:00 and 12:00, and Death at 15:00.
- Difficulty rises steadily through the whole run, and each pack of minibosses is a peak. The exact curve (spawn rate, enemy stats, enemy types over time) is tuned after playtests.
- **Target:** a new player with the Starter crest and no permanent upgrades dies at about 6:00 on Forest; upgrades and better crests carry a player further. To get there the run starts with fewer enemies (25), touching enemies hurt more, and enemy Hp grows faster later in the run (4.25 times at 6:00, 12 times at 12:00). Every enemy but Death walks 8 studs a second at the start and a little faster over the run, 10.5 at 15:00 (the player walks 16); a ring's enemies walk half that. All proposals. The numbers per minute are in the Balance sheets of the game data spreadsheet.
- **Set pieces:** between the minibosses, every 1:12 from 0:54, a horde runs through a player or a ring closes round one ([docs/ENEMY_DESIGN.md](docs/ENEMY_DESIGN.md)).
- **Miniboss:** every 1:12 a big enemy comes in; killing it drops a treasure chest ([docs/ENEMY_DESIGN.md](docs/ENEMY_DESIGN.md)).
- **Death (the 15:00 boss):** a nearly unkillable enemy that appears at 15:00 and ends the run by killing the party ([docs/ENEMY_DESIGN.md](docs/ENEMY_DESIGN.md)).
- Surviving until Death spawns (15:00) counts as a win and the end screen says so; the Gem reward for a win is a proposal. The run ends when every player is dead. Rewards are paid by the server.

**XP and level-up**
- The character attacks automatically with its weapons. Defeated enemies drop XP gems; collecting enough XP levels the party up.
- At most 400 gems lie on the ground (the rule of Vampire Survivors). Past that, the XP of every new drop grows one consolidated gem instead of making a new one. A gem is blue up to 2 XP, green up to 9 and red from 10, with no top, so the consolidated gem changes colour as it grows; it lies where the first overflow dropped and a new one starts after it is collected.
- On level-up the game randomly shows either 3 weapon offers or 3 item offers, and the player picks 1. Offers can be a new weapon or item or an upgrade to one already owned. The weapon-or-item chance is left to tuning.
- **Reroll, Skip, Banish:** charges a run, bought as permanent upgrades. Reroll draws 3 new offers, Skip passes the level-up with nothing, Banish removes one new weapon or item for the rest of the run for that player. Reroll and Banish start the time limit again.
- **Nothing left to upgrade:** when the chooser has no weapon or item left to take or level, the level-up offers 4 bonus cards instead: Gold (+10), Chicken (heal 30 HP), Gold Forever and Chicken Forever. A Forever card gives its reward now and on every later level-up of that player with nothing to upgrade, with no screen and no pause, until the run ends. Bonus Gold is multiplied like the rest of the run's Gold. Amounts are proposals (`Config.LevelUp.Bonus`).
- **Auto level-up:** a Settings switch, off by default, in the lobby and in a run (it carries from the lobby into the run and is not saved after the player leaves). With it on, the server picks one of the 3 offers at random for that player as soon as it is their turn, with no screen and no pause for anyone; the rotation, the offers and the dead-player skip are unchanged. Turning it on while their own choice is open picks for them at once. It is the same pick as when the choice's time runs out.

**Chests and evolution**
- Killing a miniboss drops a treasure chest. Any player can open it by walking into it. It randomly upgrades 1 to 6 things the opener already owns. While the chest screen is open only the opener stops (they stand still and cannot be hurt, as for a level-up choice) and the others play on, seeing only the lid open and a yellow-orange `Opening chest...` over the opener's head. With one player alive the whole run pauses as before. The party's other players do not see the chest screen then.
- The count is drawn from fixed odds: 1 thing 50%, 2 25%, 3 12%, 4 7%, 5 4%, 6 2%. Each thing gains one level and none is picked twice in one chest; with fewer upgradable things than the count, all of them gain a level.
- The opener's luck is the chance that the count is drawn a second time and the higher one stands. Only the Clover item gives it for now (+50% at level 5).
- Weapons evolve only when a chest is opened; when a recipe is ready for the opener, one of the chest's results is always the evolution. Recipes and rules: [Evolution in WEAPON_DESIGN.md](docs/WEAPON_DESIGN.md#evolution).

**Pickups:** things on the ground a player walks into for an effect at once (Chicken, Flame, Hourglass, Vortex, Purge Bell); one lies down about every 2 minutes and a kill has a very small chance to drop one. Every kind and its rules: [docs/PICKUP_DESIGN.md](docs/PICKUP_DESIGN.md).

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

Most enemies are chasers that hurt on contact, a smaller share are shooters, and a miniboss comes every 1:12 with a pack of 2 every 3 minutes; enemies are data on the server (see Architecture). Kinds, behaviour, the miniboss and Death: [docs/ENEMY_DESIGN.md](docs/ENEMY_DESIGN.md). Which enemies each map has: [docs/MAP_DESIGN.md](docs/MAP_DESIGN.md).

## Co-op: shared XP and level-ups

- **More players, tougher enemies and more Gold:** every player's Gold is times the number of players in the run (3 players: 3 times), and enemy Hp grows by half for each player beyond the first (2 players 1.5 times, 3 players 2 times; `Config.Party.HpPerExtraPlayer`). The number of enemies stays the same. Death does not change.

- The party has one shared XP bar, shown at the bottom of the screen. XP gems picked up by any player fill that same bar, so players do not compete for gems.
- When the bar fills, the party levels up and one player at a time chooses the upgrade, in a rotation: level 1 goes to player 1, level 2 to player 2, and so on in a loop. A dead player (a grave) is skipped and the choice goes to a living player. A solo run works the same way with a party of 1.
- **With 2 or more living players only the chooser stops.** The chooser stands still and takes no contact or arrow damage while choosing; their weapons keep firing. The others, the enemies and the run clock go on, and every other player sees a yellow-orange `Choosing...` over the chooser's head (above the username tag) instead of a line of text on the screen. When the chooser has chosen, the enemies within 8 studs that are not bosses are pushed 8 studs out, and the chooser stays unhurtable for 2 more seconds (both numbers are proposals, `Config.LevelUp`). If XP fills during a choice the next level-up waits its turn in the rotation. A chest screen and a level-up choice never overlap: whichever comes second waits (a chest stays on the ground, level-ups queue). While the chooser stands, enemies may crowd round them, which takes some pressure off the others.
- **With one living player (a solo run, or the others are graves) the game still pauses for everyone**: enemies, projectiles, damage, XP pickup and the run clock stand still, and every character stands still, nobody can walk. The pause is done on the server, because the server runs the enemies.
- The choice has a time limit of 60 seconds, with no countdown on the screen. When it runs out, the server picks one of the 3 offers at random for that player. If the chosen player leaves the game during the pause, the choice goes to the next living player in the rotation (proposal, not yet confirmed by the owner).

## Co-op: death and revive

- The camera is free, with no lock on the corpse. The dead player cannot move.
- A dead player becomes a grave where they died. The grave is a target: every weapon of the living hits it like an enemy (it never moves, hurts no one, drops no XP and counts as no kill), and the damage it still needs is written above it.
- When the grave has taken enough damage (grows with run time like enemy HP; a proposal) it breaks and the dead player comes back with half HP, at the position of the grave. There is no timer, so a dead player waits until a teammate does the damage, or pays. A teammate may die far from the others, since players walk freely inside the arena.
- Enemies near a corpse get stronger (more HP and damage), as if they eat the body.
- A player can die and revive any number of times in a party.
- A solo run (party of 1) ends when the player dies. A party run ends the moment every player is dead at the same time.
- **Paid revive:** a dead player can pay Robux to stand up where they fell with half HP, once a run and not from 15:00 on. When nobody is left alive and someone can still pay, the run pauses 10 seconds (longer while the purchase window is open) before it ends ([design](docs/superpowers/specs/2026-12-25-daily-reward-monetization-design.md)).

## Meta progression

- **Currencies:** Gold (every run) and Gems (harder rewards, e.g. winning a run). Names and sources are a proposal. Gems are not built.
- **Earning Gold (built):** 1 Gold every 6 seconds of the run clock and 1 for every 10th kill of the party (proposals). A kill that pays throws a gold coin that flies to the player, however far the enemy was; nothing has to be picked up. Every player in the run gets the same base amount, dead or alive.
  - Each map has a Gold multiplier (never less than its enemy power, so a harder map pays more). It multiplies together with the Gold upgrade, the Fortune item and the number of players in the run. The map picker shows it as a coin and `x1.5`, no words.
  - Gold is saved every 60 seconds during the run, when the run ends, and for one player when they press the Exit button; a player who disconnects keeps what was saved.
  - Design: [Gold and upgrades design](docs/superpowers/specs/2026-12-13-gold-upgrades-design.md).
- **Permanent upgrades (built):** bought with Gold in the lobby's Upgrades window. They add base stats or level-up charges, and never unlock weapons or items. Fifteen exist: HP, Might, Haste, Armor, Gold (20 levels each), Regen, Area, Swift, Magnet, XP, chest Luck (10), Reroll, Skip, Banish (5) and Revival (1: once a run a deadly hit stands the player back up). The price of level n grows with n squared; all of them are about 1,080,000 Gold, a goal of about 6 months of solo play. Prices and per-level numbers are proposals. Design: [long upgrades and co-op Gold](docs/superpowers/specs/2026-12-24-long-upgrades-coop-gold-design.md). The window: [docs/UI_DESIGN.md](docs/UI_DESIGN.md).
- **Luck:** the game has two kinds.
  - **Luck in a run (built):** better chest counts (see Run loop). It comes from the Clover item and the Luck upgrade.
  - **Luck outside a run (built):** raises the chance of higher tiers in crest boxes. It comes only from unlock progress made by playing, never from Gold or Robux: each map unlocked beyond the always-open ones (3 steps of +15%), each item unlocked beyond the starting ones (4 steps of +5%) and each weapon unlocked beyond the starting ones (5 steps of +7%), at most 100% (`Config/CrestLuck.luau`; the steps and amounts are proposals). It uses the rule of the chest luck in a run: with that chance the tier is drawn twice and the higher one stands, so full luck roughly doubles the chance of Rainbow and Secret.
  - The policy requires the effect of luck outside a run to be shown in numbers before a box is opened, and the displayed odds to update to match the player's luck (see docs/Clarifying Requirements for Paid Random Items.md). Because luck cannot be bought, Robux still never improves the odds.
- **Crests and crest boxes (gacha):** the player equips one crest before a run (starting weapon, items and a stat bonus), owns copies in four tiers that merge, and gets them from crest boxes and, for a crest whose weapons must be unlocked, 1 copy when they all are. Every rule, every crest and the gacha policy notes: [docs/CREST_DESIGN.md](docs/CREST_DESIGN.md).
- **Daily reward (built):** one a UTC day in the lobby, Gold or a crest chest over a 7 day calendar that loops and never resets ([design](docs/superpowers/specs/2026-12-25-daily-reward-monetization-design.md)).
- **Paid (Robux):** nothing random is sold. The paid revive (Co-op: death and revive), a VIP pass (+20% Gold, +10% XP, +25% Magnet, +1 Reroll, Skip and Banish a run, a VIP tag over the head and in the chat, and a [gold aura](docs/superpowers/specs/2026-12-26-vip-aura-design.md) round the body) and a Double Crest pass (hold 2 crests at once, neither is the main one: both give their weapons, items, bonus and spirit). Either pass can be [bought as a gift](docs/superpowers/specs/2026-12-26-gift-pass-design.md) for a player in the same server. Prices are proposals ([design](docs/superpowers/specs/2026-12-25-daily-reward-monetization-design.md)).
- All saves use OwlData with ProfileStore, except revive tokens and their receipts, which have a DataStore of their own.

## Party and flow

**Lobby and party**
- **Lobby:** an open town square the player walks around, with a stall and its keeper for Upgrades, Crests, the Chest Shop and the Index; walking up to one opens its window ([docs/UI_DESIGN.md](docs/UI_DESIGN.md)). A player can walk to every point in about 10-15 seconds. A place for buying Gems is not built. Other players in the same lobby server can see each other. It uses the normal Roblox camera and controls (proposal).
- Before a run each player picks a crest, the party picks a map, then the run starts. In a party, the host picks the map, and it can be any map the host has unlocked, even if a friend has not. A friend who survives 10 minutes there also unlocks that map's next map for themselves. Whether this also applies to a stranger in the party is not decided; decide it with meta progression.
- **Party pads:** the first player on a pad is the host, others walk onto the same pad (3 at most) and the host presses Start. Anyone can join: no friends filter and no kick; players avoid each other and find a pad themselves. Details: [lobby and party design](docs/superpowers/specs/2026-12-07-lobby-party-design.md).
- **Start and Quick Play buttons:** two buttons at the bottom middle of the lobby screen. START is grey and does nothing until the player stands on a party pad as its host, then it turns green and starts that pad's run. QUICK PLAY (beside it) opens the Maps window with a PLAY button on every open map: the pick starts a run for the player alone at once, a solo party of 1, with no pad (it works while standing on a pad too).
- **Map pick on the pad:** the Maps window opens by itself for the host when they step onto a pad and closes when they step off; Select picks the map and closes it, so the Start button shows. Other players on the pad do not see it (the host's map is the party's).

**Run**
- The party is teleported to a reserved server that holds only that party (1-3 players). One place, two modes: the server decides lobby or run by checking whether it is a reserved server. After the run the players return to the lobby and the server writes the rewards.
- **Exit button in a run:** a red Exit tile on the left edge, under Settings, asks "Leave run?" (Leave / Stay) and, on Leave, sends only that player back to the lobby. The rest of the party's run goes on without them, and they cannot return to it. A solo run closes with its only player.
- **Rejoining a run (deferred, not built):** until it is built, a player who drops cannot return to that run, which goes on without them. The design for later: a party member who drops can return to the same run with the HP, weapons and items they had; one who was dead waits out the revive time that was left; nobody outside the party can join a run that has started; a solo run cannot be rejoined, because the server closes when its only player leaves. In the lobby they see a button to return (proposal).

**Maps:** several maps, each with its own enemies, power and Gold multiplier, unlocked one at a time by surviving 10 minutes on the one before, solo or in a party. Every map, the unlock and the numbers: [docs/MAP_DESIGN.md](docs/MAP_DESIGN.md).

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

1. **Run loop**, starting with a small prototype that proves a full horde (`Config.Timeline.PeakCount` enemies) runs smoothly through the replication layer, before other systems are built on it.
2. **Lobby and party:** party pads and teleport to the reserved server (built). Rejoining a run is deferred; to build it, the run server must keep each player's loadout, HP and revive time by `UserId`, send the XP gems already on the ground to the returning player, and freeze a character that arrives during a pause.
3. **Meta progression:** data, currencies, permanent upgrades, crests.
4. **Gacha and monetization:** last, because it needs crests and an economy that already work.

## Left to the builder

- Replication details: send rate, batching, interpolation, pool size.
- Numbers: wave curve, XP curve, weapon stats, prices, drop rates.
- Weapon and item list, evolution rules, miniboss design.
- Enemy and crest art, models, animations, effects, sound.
- Lobby UI.
