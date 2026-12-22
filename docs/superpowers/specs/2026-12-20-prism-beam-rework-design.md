# Prism Beam rework: a beam you aim by walking

Date: 2026-12-20. Status: waiting for the owner's approval. Small change: one weapon, no new system.

## Intent

The Prism Beam turns round the player like Blue and the Whip, so it feels like one more circle weapon, and the player has nothing to decide while it runs. The owner wants it to be different (chosen: "1" = it is too close to the other circle weapons) and picked option A: a long beam that the player aims by walking.

## Goals

- The beam points the way the character faces, and turns toward a new facing slowly, so the player steers it by walking.
- A long, narrow lane that rewards lining enemies up.
- Clone Scroll adds beams (it does nothing for this weapon now).
- The only input stays movement (GAME_DESIGN: one-thumb control).

## Non-goals

- No aim button, no auto-aim at enemies, no evolution, no new item.
- No change to who may use it (it stays in `Config.Unlocked.Weapons`).

## Anti-goals

- The client decides what is hit. The server keeps the beam angle and does every hit.
- A beam that snaps to the facing (then it is only a laser pointer with no weight).

## Approaches considered

- **A. A beam aimed by walking (chosen).** Different from every other weapon and uses the one input the game has. Cost: one lane hits fewer enemies than a circle, so the lane is longer and each hit stronger.
- B. A beam that splits through the prism at its first target. Close to Lightning, so less different.
- C. A prism placed on the thickest crowd that turns three beams. Close to Seal and Meteor Staff (ground zones).

## Design

Everything below is a proposal; numbers live in `Config/Weapons/PrismBeam.luau`.

- **Start:** as now. It starts only with an enemy within `Range` of the player (otherwise no beam and no cooldown). The first angle is the player's facing.
- **Steering:** every server step the beam angle turns toward the player's current flat facing (the root part's look vector) by at most `Turn` radians a second, the short way round. A player who stands still keeps the last facing, so the beam holds. `Spin` is removed, `Turn` replaces it.
- **Lane:** `Range` 25 to 35 studs, `Width` 3 to 2.5, `Damage` 6 to 8, `Tick` 0.1, `Duration` 4, `Cooldown` 8 stay. `Turn` = 1.5 rad/s (a half turn in about 2 seconds). `PerLevel` stays (Damage, Cooldown, Range, Duration).
- **Count:** `Count = 1` in the config. `Loadout.weaponStats` already adds Clone Scroll's projectiles to any weapon with `Count`, so each level of the scroll adds a beam. The beams are fanned `Spread` degrees apart (25, a proposal), centred on the steered angle.
- **Client look:** the prism model and the two scrolling `Beam`s stay, one pair for each beam. The client cannot be told the angle every tick for free (a tick with no hit sends nothing), so it follows the same rule itself: it turns toward the replicated root's facing at `Turn`. The server's angle is the truth for damage, the client's is a look, and they differ by network delay only.
- **Docs and data:** update GAME_DESIGN.md (Prism Beam line), docs/WEAPON_CODE.md, the `make_game_sheets.py` HOW line, and regenerate `spreadsheets/GameData.xlsx`.

## Tests

- A pure rule for the turn (`Shared/Beam.turn(angle, facing, max)`, short way round, never past the target) with a Lune spec: wrap-around at pi, a small remaining angle, zero step.
- `Loadout.spec`: Clone Scroll adds beams to `PrismBeam.Count`.
- Studio (needs the owner's OK to Play): walk and see the beam follow; stand still and see it hold; check 3 beams with 3 Clone Scroll levels; a respawn removes the beam.

## Left to the builder

The exact numbers after a playtest, the Spread angle, the beam's end flare, and how the prism model sits when several beams run.
