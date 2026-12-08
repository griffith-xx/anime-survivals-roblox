# Katana: a melee weapon that swings in an arc

Small change to the run loop. Rules for the project: [DEVELOPMENT.md](../../../DEVELOPMENT.md), [MISTAKE.md](../../../MISTAKE.md).

Status: approved by the owner (2026-12-08), who made it a katana. Calls marked (proposal) are the builder's and can be rejected.

## Intent

All current weapons are the same hitscan with different numbers. The owner wants a katana that swings back and forth and deals damage: it hits a whole slice of the horde, and the player has to stand close.

## Goals

- The katana hits every enemy inside an arc, with no limit on the number of targets.
- It swings toward the nearest enemy by itself (owner's decision). No new input.
- Swings alternate: left to right, then right to left (owner's idea).
- A higher level visibly makes it longer and wider.
- The drawn sweep covers the same area the server hits.

## Non-goals

- No back slash, knockback or evolution.
- No katana sound.
- No charm that starts with the katana (meta project).

## Anti-goals

- The client decides who is hit or how much damage is dealt.
- The drawn sweep (blade and slash) is visibly shorter or narrower than the area that takes damage.
- The frame rate with 200 enemies drops noticeably when the katana is held.

## Approaches

Where the katana swings:

- **Toward the nearest enemy (owner's pick).** Always connects and suits one-thumb play. The player does not control the direction.
- **Along the walking direction.** More skill, but it cuts air while the player flees.
- **All around the player.** Safest, but it reads as a damage aura, not a katana.

The hit test is computed on the server from enemy positions, because enemies are data there and have no parts to touch.

## Design

- **Weapon:** `Config.Weapons.Katana`. It replaces `Burst`, the other close-range weapon (proposal).
- **Numbers (proposal, tune after play).** After the first playtest the owner had damage lowered (level 1 was 20, which killed a starting enemy in one swing) and the blade moved further from the character, so the range grew by 1.5:

| Level | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| Damage | 12 | 17 | 22 | 27 | 32 |
| Cooldown (s) | 0.9 | 0.85 | 0.8 | 0.75 | 0.7 |
| Range (studs) | 10.5 | 11.5 | 12.5 | 13.5 | 14.5 |
| Arc (degrees) | 120 | 140 | 160 | 180 | 200 |

- **`Loadout.weaponStats`:** also scales `Range` and `Arc` when `PerLevel` has them.
- **`EnemySim`:** a new function returns the enemies inside a range and an arc around a direction.
- **`EnemyService`:** the damage and kill code of `HitNearest` is shared with a new arc hit, so corpse buff, boss death and XP drops work the same.
- **`WeaponService`:** a weapon with `Arc` aims at the nearest enemy in range and hits the arc. As today, it fires only when an enemy is in range. `Fired` gets a second argument `{ angle, range, arc }`, only for a swing, so the other listeners do not change.
- **`WeaponFxController`:** for a swing, a stud-voxel blade sweeps the arc around the player in about 0.2 s, following the player, and no line is drawn to the targets. It alternates the direction per player. The blade is the owner's model `Assets/Weapons/Katana/Katana.rbxm`: one MeshPart with the tip on +Y, the flat facing Z and the cutting edge on +X.
- **Size:** the owner found a blade that reached the hit range too big. It now covers `Config.Swing.BladeShare` (0.6) of the way from the grip to that range, and the slash trail goes all the way out.
- **Variety (owner's request):** each cut is drawn differently: its plane leans for a rising or falling diagonal, or stays level, never the same kind twice in a row, and it starts and ends a random way outside the arc. Only the look changes; the server hits the same flat arc. On a steep cut the sides look a little short of that arc seen from above. The lean is limited so the slash never goes into the ground (about 28 degrees at level 1 and 20 at level 5), and the first frame of a cut is drawn at its very start, so the slash is whole at any frame rate (both found in the second playtest).
- **Between swings (added after the first playtest, owner's pick):** the blade does not disappear. It floats where the sweep ended, drifting a little, then glides to the start of the next sweep (`Shared/SwingPose`). It appears from a player's first swing, and is put away while that player is down and when the run is not going. The other choices were resting beside the character and circling it, which would pass through enemies without hurting them.
- **Icon:** the owner's `ui/icons/Katana_icon_256.png`, shown in the HUD weapon slot and on the level-up button.
- **`GAME_DESIGN.md`:** the katana rules go under Weapons.

## Left to the builder

- Blade shape, colour, trail and sweep easing.

## Done when

- Lune: enemies inside the arc are returned, enemies behind or out of range are not; range and arc grow with level.
- Studio playtest: one swing damages every enemy in the arc and none behind; swings alternate; the slash reaches the hit range; FPS at 200 enemies is measured with and without the katana.
