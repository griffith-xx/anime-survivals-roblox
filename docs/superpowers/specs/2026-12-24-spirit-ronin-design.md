# Companion spirit: the Ronin

The first of the companion spirits. Built; the owner passed it in Studio on 2026-12-24 (a lobby screenshot). A first version was a fox; the owner asked for a floating ronin, to match the crest.

## Intent

Owner, 2026-12-24: crests are not worth collecting. A crest with a spirit is something others see, that the player wants, and that changes a run with a signature move. Start with the Ronin, judge it in play, then decide on a spirit for the Starter crest and one more. Not all 13 crests get one.

## Goals

- The Ronin floats by its owner in the lobby and in a run, and every player sees it.
- Every so often it does a move that is plainly seen and worth waiting for, with no button.
- A higher tier looks better and moves more often.

## Non-goals

- No spirit for the other crests yet.
- No change to the merge cost, box odds, saved ids or the crest's starting weapon and stat bonus.
- No spirit levels and no spirit in the weapon or item slots.

## Anti-goals

- It hides enemies or the player's own character.
- The client decides when the move hits or for how much.
- The move is one more hit nobody notices.

## Design

All of this is a proposal of the builder unless the owner changes it.

- **Whose:** the spirit of the Ronin crest. Its id and its Katana stay.
- **Body:** a ghost with no legs, fading to smoke below, about as tall as a player; it floats and has its tier's outline, so it is not taken for one. It is solid, not see-through: Roblox drew no outline round it while it was (owner, 2026-12-24).
- **Following:** behind the right shoulder, bobbing. Turns the way its owner walks.
- **The move, "Iai Flash":** when it is ready and an enemy is within 55 studs, the Ronin holds its sword raised for 0.4 s (it does not grow; owner, 2026-12-24), and flashes in a line from its owner through the thickest crowd, 50 studs long and 10 wide (30 at first; owner, 2026-12-24: farther), leaving 4 slashes like the Katana's, white fading to red (owner, 2026-12-24). It cuts everything in the lane once, then goes back.
- **Model as built:** the owner's voxel rig (`RoninSpiritData`, `RoninSpiritClips`, clip `Walk`); code turns the bone `arm.R`, which holds the sword.
- **Damage:** 3 times the Hp a chaser has at that moment of the run (so it stays useful late), times Might. Bosses, minibosses and Death take the same number, a small share of theirs.
- **How often and look, by tier:**

| Tier | Seconds between | Look |
|---|---|---|
| Basic | 15 | plain |
| Gold | 13 | gold glow |
| Rainbow | 11 | turning rainbow glow, a trail |
| Secret | 9 | red glow, a trail, a little bigger |

- The timer stands still while the run is paused. A downed player's Ronin does nothing.

## The second spirit: the lucky cat (owner, 2026-12-24)

For the Starter crest, so a new player has a spirit from the first run. It must help a beginner and be plainly less than a spirit that has to be unlocked: no damage. **Lucky Beckon:** it waves its paw and the XP gems within 40 studs fly to its owner; it waits for a gem when none is near. Passed by the owner in Studio. Smaller than the Ronin, not see-through. Model: the owner's `CloudNeko`. Considered: a spirit flame that pushes enemies away, a second swordsman (too like the Ronin); the owner picked the cat.

## Approaches

1. **The server decides the move, every client draws the Ronin (chosen).** The server puts the spirit and its tier on the player as attributes, runs the timer and hits the lane; each client moves the model itself. Smooth, cheap, and nothing to cheat.
2. **The server moves a real model.** Simpler to picture, but it replicates jerkily.
3. **The spirit as a hidden weapon in the loadout.** Reuses weapon code, but it would show in slot lists and needs levels it does not have.

## The model (from the owner)

- `src/ReplicatedStorage/Assets/Spirits/Ronin/`: `RoninSpiritData.luau` and `RoninSpiritClips.luau`, the format of the enemy models.

## To check in Studio

The Ronin follows in lobby and run and others see it; the move fires only with an enemy in reach, hits the lane and nothing else, stops during a pause; it looks right in size, facing and see-through.

## Gun: cowboy Shiba (owner, 2026-12-24)

The third spirit, for survival where the cat gathers and the ronin kills. It walks on the floor at its owner's side and does not float (owner). Showdown: when an enemy is within 22 studs, it goes once round its owner firing both guns, and those enemies are thrown 18 studs out with no damage, bosses aside (`EnemyService:PushAway`). Every 20, 17, 14 and 12 s by tier; all proposals.

## Infinity: two-tailed cat (owner, 2026-12-24)

The attacker: the owner wants it strong. It walks at its owner's side. Singularity: the thickest crowd within 40 studs is chosen; for 1.2 s everyone within 16 studs of that spot is pulled together and held (`EnemyService:Drag`), then blown up (`EnemyService:HitCircle`) for 8 times a chaser's Hp times the player's damage, survivors thrown 6 studs. Bosses are hit but not pulled. Every 12, 10, 8 and 6 s by tier; all proposals. The look: a blue orb and a red one (the crest's two weapons) fall into each other, then a violet blast.

## Storm: thunder whelp (owner, 2026-12-24)

It has wings, so it floats. Thunderclap: when an enemy is within 40 studs it roars and lightning falls on the 8 nearest (`EnemyService:NearestSpots`, `HitSpots` with a 4 stud splash), 3 times a chaser's Hp times the player's damage. Every 12, 10, 9 and 7 s by tier; all proposals. The look is the Lightning weapon's strike in yellow.

## Onmyoji: white fox (owner, 2026-12-24)

It walks at its owner's side. Five Seals: five paper talismans fly to the thickest crowd within 40 studs and draw a star there; everyone within 12 studs is frozen for 1.2 s (`EnemyService:Drag` with a slow of 1), then burned (`EnemyService:HitCircle`) for 5 times a chaser's Hp times the player's damage, survivors thrown 8 studs; bosses are hit but not held. Every 14, 12, 10 and 8 s by tier; all proposals. It holds enemies still, where Infinity's cat hits harder.

## Shinobi: ninja frog (owner, 2026-12-24)

It walks at its owner's side. Smoke Veil: when an enemy is within 18 studs of the owner, it throws a smoke bomb down and everyone that near walks 60% slower for 4 s (`EnemyService:Drag` with no pull), unhurt; bosses are not slowed, and an enemy that comes in later is not either. Every 12, 10, 9 and 7 s by tier; all proposals.

## Archmage: wizard rabbit (2026-12-24)

It walks at its owner's side. Starlight Ray: when an enemy is within 45 studs it raises its wand for 0.6 s, then a ray of light hits one enemy, the one with the most Hp (`EnemyService:HitToughest`, graves left out), so a miniboss or Death comes first, for 30 times a chaser's Hp times the player's damage. Every 30, 26, 22 and 18 s by tier, long because the hit is so strong (owner); all proposals. First built as a meteor on that spot; the owner found it the same as the Meteor Staff and asked for one very strong ray instead.

## Wanderer: tanuki (2026-12-24)

It walks at its owner's side. Belly Drum: it pats its belly for 0.6 s, then coins pop up round the owner and fly to them, and they get 5 base Gold (`RewardService:Shower`, multiplied like the rest of the run's Gold). It waits for nothing and hurts no one. Every 45, 40, 35 and 30 s by tier, about 170 to 250 base Gold over a 25 minute run, where the clock alone gives 250; all proposals.

## Cryomancer: pirate penguin (2026-12-24)

It walks at its owner's side. Belly Slide: when an enemy is within 40 studs it raises its sword, then slides on its belly from the nearest one to the next not yet taken within 15 studs, 8 at most, cutting each for 2 times a chaser's Hp times the player's damage and freezing it for 3 s times the player's duration (`EnemyService:HitFreezeHops`); bosses and graves are cut but not frozen. One that lives goes into the Frost Nova's ice block as the penguin passes, on an icy track, and it comes back. The server hits them all at once; the slide is the look (`SpiritController:Slide`). Every 14, 12, 10 and 8 s by tier; all proposals. A freeze round the owner was planned first and dropped by the owner as a repeat; the slide was then tried with damage only (4 times) and with a freeze only, before the owner settled on both with the damage halved.

## Firewalker: phoenix (2026-12-24)

It flies, so it floats. Phoenix Flight: when an enemy is within 45 studs it dives 45 studs toward the thickest crowd and leaves a lane 9 studs wide burning for 4 s, which hits what stands in it every half second (`EnemyService:HitLane`) for half a chaser's Hp times the player's damage, 4 chaser Hp if it stays. The fire is timed by the run clock, so a pause holds the hits. Unlike Fire Steps, the lane is laid away from the owner at once, wherever the crowd is. Every 16, 14, 12 and 10 s by tier; all proposals. The flames are the Fire Steps' own texture.

## Warlock: vampire bat (2026-12-25)

It flies. Blood Drain: when an enemy is within 30 studs it opens its mouth and drinks from the nearest one, which is not hurt, and its owner gets 3 HP (`PartyService:Heal`). A thread and drops of blood run back to it. Every 16, 14, 12 and 10 s by tier; all proposals. It is the only spirit that heals. First built to hurt the 6 nearest and heal for each; the owner cut it to one enemy and no damage.

## Shaman: totem turtle (2026-12-25)

It walks at its owner's side. Totem Ward: when an enemy is within 15 studs of the owner, the totem shakes and every living player gets a bubble for 3 s, during which contact and arrow damage do nothing (`PartyService:Shield`). It hurts no one. Every 30, 27, 24 and 20 s by tier; all proposals. With this one every crest has its spirit.
