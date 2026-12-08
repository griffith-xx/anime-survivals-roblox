# XP orbs: glowing look and pull into the player

Small change to the run loop. Rules for the project: [DEVELOPMENT.md](../../../DEVELOPMENT.md), [MISTAKE.md](../../../MISTAKE.md).

## Intent

XP pickups are static light blue cubes that vanish when a player gets within 4 studs. The owner wants them to be glowing round blue orbs that are visibly pulled into the player.

## Goals

- Each pickup is a round blue orb that glows.
- A collected orb flies into the player who collected it.
- Base pickup radius is 10 studs (owner's decision, was 4).

## Non-goals

- No change to the XP value, the level curve, or the Magnet item.
- No XP tiers, sounds, or HUD changes.

## Anti-goals

- The client decides what is collected or how much XP it gives.
- Frame rate drops with many orbs on the ground.
- Orbs left in the world after they were collected.

## Constraints

- Up to 512 orbs can be live (`Config.Gem.Capacity`), so orbs on the ground get no ParticleEmitter or light each. Heavier effects go only on flying orbs.
- Tunables go in `Config.Gem`.

## Approaches

- **A. The pull is visual only (owner's pick).** The server collects and adds XP as it does now; the client animates the orb into the player. Small change, no new server load. The XP bar moves slightly before the orb arrives.
- **B. The server moves the orbs** and adds XP on arrival. Matches the picture exactly, but needs orb positions sent every tick and rules for a player who dies or leaves while orbs fly.

## Design

- **Server (`GemService`):** `Collected` sends the collector with each orb: a flat array `id, userId, id, userId, ...`.
- **Client (`GemController`):** a collected orb pops a short way out, then speeds up toward the collector's `HumanoidRootPart`, follows it while it moves, and is destroyed on arrival, about 0.3 s in total. If the collector has no character, the orb is destroyed at once. One per-frame loop drives all flying orbs.
- **Pickup radius:** `Config.Gem.PickupRadius = 10`. Magnet still multiplies it:

| Magnet level | 0 | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|---|
| Radius (studs) | 10 | 14 | 18 | 22 | 26 | 30 |

## Left to the builder

- The exact blue, orb size, how the glow is made, the trail or flash on a flying orb, and the flight curve. The effects are made with the `roblox-vfx` skill (owner's request).

## Done when (Studio playtest)

- Orbs on the ground are round, blue and glowing.
- A collected orb's distance to the player shrinks over several frames, and no orb part remains afterwards.
- With 512 orbs and 300 enemies, frame rate stays near 60 FPS.
