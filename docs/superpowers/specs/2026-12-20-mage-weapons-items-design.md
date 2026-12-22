# Mage-themed weapons and items (design)

Date: 2026-12-20. Status: approved by the owner, scope raised from 3 + 3 to 6 weapons and 6 items (2026-12-20). All numbers are proposals.

## Intent

The Mage map (violet magic night) has no weapons or items that look like it. The owner wants new fantasy-wizard weapons and items, in the global pool (not exclusive to the Mage map), added so they can be used and tested now. How a player unlocks them is decided later, with the redesign of unlocking for the whole game.

## Goals

- 6 weapons and 6 items, each with a rule or a rhythm the game does not have yet, so a level-up choice means something new. Build in two batches so the first can be tested before the second: batch 1 = Arcane Missiles, Frost Nova, Void Orb, Ward Charm, Frost Amulet, Phoenix Feather; batch 2 = Meteor Staff, Spirit Owl, Prism Beam, Arcane Focus, Soul Vial, Blink Cloak.
- They appear in level-up offers and chests on every map.
- They reuse the existing server rules (`HitNearest`, `HitCircle`, the zone state of Seal, the knock rules, the level-up unhurtable window) wherever possible.
- Everything stays server-authoritative; the client only draws.

## Non-goals

- No unlock rule, mission or crest for them. They go in `Config.Unlocked` (open to every player) as a stopgap and move out when the unlock redesign lands.
- No evolutions yet (ideas for later: Frost Nova + Guard, Void Orb + Magnet, Meteor Staff + Reach).
- No change to the Mage map itself.

## Anti-goals

- A slow that makes a boss, a miniboss or Death easy to hold (they ignore it, like knockback).
- A revive or shield that breaks the co-op grave and revive rules, or that resets when the character respawns (MISTAKE_INDEX 4, 10).
- A weapon that drops the frame rate with 100 enemies (`Config.Timeline.PeakCount`).

## Approaches considered

Unlocking (decided: A, owner, 2026-12-20):
- **A. Open to everyone now** (chosen): no unlock code, fastest to test. Cost: the slowing weapon is in Forest from the first run; tune after playtests.
- B. Missions and ItemUnlocks rows: reuses code, but the rules for the five locked weapons are not decided, so it would repeat that gap.
- C. A new "survive N minutes on the Mage map" mission goal: fits the theme best, needs a map id in `Shared/Missions` and `MissionService`. Left for the unlock redesign.

## Weapons

Each is a file in `Config/Weapons/<Id>.luau`, a line in `Config.Weapons` and in `Config.Unlocked.Weapons`, a `DRAW` entry in `WeaponFxController`, and a row in the docs ([WEAPON_CODE.md](../../WEAPON_CODE.md)).

- **Arcane Missiles.** Every cooldown it picks `Targets` (3) different enemies within `Range` and hurts each one (`EnemyService:HitNearest`, the Lightning path without `Random`). Clone Scroll adds a missile. Levels add damage, a missile every second level, and a shorter cooldown. The hit is instant on the server; the client draws a violet orb curving from the player to each target (a look only, not real homing). Fires only when an enemy is in reach.
- **Frost Nova.** Every cooldown, if an enemy is within `Radius`, it hurts everyone in the circle (`HitCircle`, the Dragon Slash branch) and slows them to `Slow` (50% less speed) for `SlowSeconds` (2). Bosses, minibosses and Death are hurt but never slowed. Levels add radius (Reach also scales it), damage and slow time. The client draws an ice ring that grows out from the player.
- **Void Orb.** Drops an orb on the nearest enemy within `Range`. For `Duration` (2 s) it pulls every non-boss within `Radius` toward its centre and hurts them every `Tick`, then blasts the circle for `BlastDamage`. It lives in `WeaponService` as a zone like Seal (ages by the run clock, so a pause freezes it, dropped when the player is down or gone) and needs one new push, toward a point instead of away (`EnemySim.knockToward`). The client draws a dark violet sphere with a swirl of particles and a pulse on the blast.

Batch 2:

- **Meteor Staff.** Every cooldown (6 s) it looks at up to 8 random enemies within `Range` and picks the one with the most enemies around it (`EnemySim.countWithin`, bounded cost), then marks that spot. After `Charge` (1 s, held by a pause, dropped if the player is down, like Purple's `_blast`) it blasts a circle of `Radius` (12) for heavy damage. Fires only with an enemy in reach. Difference from Blast Tag: it aims at the densest cluster, not the nearest enemy, the circle is far bigger and the cooldown long. The client draws a red ring that closes on the spot, then a falling rock and the blast.
- **Spirit Owl.** The player holds `Owls` (1 at level 1, one more at levels 3 and 5, so 3 at the top level) that hover near them. Every cooldown (0.8 s) each owl dives at the **farthest** enemy within `Range` and hurts it (a small `Splash`), so the owls hunt shooters and stragglers, which the nearest-first weapons leave alone. Needs one new rule, `EnemySim.farthest`, and no new entity on the server: the owls' position is a look only, drawn by the client from the player's position. Clone Scroll does not add owls. This is the least new of the six; judge it in a playtest and cut it if it feels like Arcane Missiles.
- **Prism Beam.** A beam turns round the player for `Duration` (4 s) every cooldown (8 s). Every `Tick` (0.1 s) the server hits the lane at the beam's current angle (`HitLane`, `Length` 25, `Width` 3), the angle being `Spin` (radians a second) times the time since it started. Its state is a zone like Seal's (aged by the run clock, frozen by a pause, dropped when the player is down). Fires only with an enemy in reach. The client draws a neon bar turning round the player.

## The slow status (new, shared by Frost Nova and Frost Amulet)

Two arrays in `EnemySim` beside `kvx/kbs`: the slow strength and the seconds left. `EnemySim.step` multiplies an enemy's walking speed by `1 - slow` and ages the timer; a paused run skips `step`, so it freezes with it. A new slow replaces a weaker or shorter one, it does not add. The client gets no new data: the ring is the only look for now (a blue tint on slowed enemies needs a flag in the snapshot and is left out).

## Items

Each is a row in `Config/Items.luau` with a new `Stat` added to `ITEM_STATS` in `Config.validate`, to `Loadout.neutral` and `Loadout.mods`, and to `Config.Unlocked.Items`.

- **Ward Charm** (`ward`, max level 5). A shield that pops on the first damage from contact or an arrow: the player takes nothing for 1.5 s (continuous contact damage would otherwise drain it at once), then it recharges in 25 s minus 4 s a level. The 1.5 s window reuses the level-up unhurtable window if that can be shared. The client flashes a bubble when it pops.
- **Frost Amulet** (`chill`, max level 5). Each hit of any of the player's weapons has a 10% chance a level to slow that enemy to 70% speed for 2 s (the same slow status). Rolled for each enemy a hit struck, in one helper (`WeaponService._after`) that every hit site calls after it hits, which also drops the gems and feeds Soul Vial.
- **Phoenix Feather** (`revive`, max level 3). The first time the player would die in a run they stand back up with 40% max HP at level 1 (+10% for each level after), unhurtable for 3 s, and enemies within 10 studs are pushed out (the level-up push). Once per run. Its used flag is kept per player for the whole run, not on the character, so a respawn does not give it back; it fires before the grave appears.

Batch 2:

- **Arcane Focus** (`duration`, max level 5, +15% a level). Lengthens what lasts: Seal, Ember Steps, Void Orb, Prism Beam and the slow time of Frost Nova and Frost Amulet. Applied in `Loadout.weaponStats` to any weapon stat named `Duration` or `SlowSeconds`. Does nothing for weapons without those.
- **Soul Vial** (`leech`, max level 5). Every kill by the player's own weapons heals 0.2% max HP a level, at most 3% max HP in any one second, so a 100-enemy blast does not heal the whole bar. The builder checks first whether a kill is credited to a player; if it is not, the fallback is the kills of the party, and the doc is updated to say so.
- **Blink Cloak** (`dodge`, max level 5). Each damage hit from contact or an arrow has a 6% chance a level (30% at most) to be ignored, and the player flickers for a moment. Contact damage is continuous, so every tick rolls. A new item; it uses the same damage path as the Ward Charm and Phoenix Feather.

## Constraints

- Server decides damage, slow, shield and revive; the client sends nothing new.
- Pure rules (slow in `EnemySim.step`, the new `Loadout.mods` stats, shield recharge and revive percentages) get Lune specs; `tests/RealConfig.spec` must pass with the new rows.
- Studio checks need the owner's OK first, with 100 enemies at most. Test through `/give`, and with 3 players for the shield and the revive.
- Follow MISTAKE_INDEX 4 (per-run state off the character), 10 (party rules on every member) and 26 (a new Property raises the rate limit).

## Left to the builder

- Exact numbers and curves (all proposals), the VFX (made in code with the `roblox-vfx` skill, no models), and sounds.
- Whether the level-up unhurtable window can be shared with the ward and the revive, and how `StatSheet` shows the new stats.
- Icons: the owner makes them. Until then, check whether `Config.validate` accepts a missing `Icon`; if not, use a placeholder id and list it in `scripts/ASSETS.md`.
- At build time update [GAME_DESIGN.md](../../../GAME_DESIGN.md) (weapons and items), [WEAPON_CODE.md](../../WEAPON_CODE.md), [DEV_TOOLS.md](../../DEV_TOOLS.md) and run `scripts/make_game_sheets.py` for `GameData.xlsx`.

## Open risks

- Frost Nova in Forest for new players may make the first minutes too easy: judge in a playtest.
- The shield and the revive touch the damage path of the player; the builder reads that code first and reports if a change is larger than expected.
