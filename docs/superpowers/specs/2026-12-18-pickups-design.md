# Pickups: design

Date: 2026-12-18. Status: **waiting for the owner's approval.** Nothing is built.

## Intent

Things lie on the ground during a run. A player walks into one and gets an effect at once. It gives a run a moment of luck that is not a level-up: a heal when low, a burst of power, a breather. The owner took the idea from the pickups of Vampire Survivors ([Pickups](https://vampire.survivors.wiki/w/Pickups)) and named three:

| Pickup | Vampire Survivors source | What it does here |
|---|---|---|
| Chicken | [Floor Chicken](https://vampire.survivors.wiki/w/Floor_Chicken) | heals the player who takes it |
| Flame | [Nduja Fritta Tanto](https://vampire.survivors.wiki/w/Nduja_Fritta_Tanto) | the player breathes fire in front of them for 10 seconds |
| Hourglass | [Orologion](https://vampire.survivors.wiki/w/Orologion) | every enemy is frozen for 10 seconds |

More kinds will follow later (the wiki lists a kill-all, a screen bomb, a gem vacuum), so a new kind must be a new row and one effect, not a new system.

Word: these are **pickups**. `Config.Items` already means the passive items a player holds, and a pickup is never held.

## Goals

- Three pickups work in a run, solo and co-op.
- A new kind later = one row in `Config/Pickups.luau` + one effect function.
- The server decides everything: where a pickup is, who takes it, what it does. The client only draws.
- Pickups are rare, so each one is noticed.

## Non-goals

- No inventory, no button, no keeping a pickup for later: walking into it uses it.
- No pickups in the lobby.
- No new kinds beyond the three now (only room for them).
- No HUD timer for the flame or the freeze (the HUD stays as GAME_DESIGN.md lists it).
- Not gacha, not paid, not saved in player data. A pickup lives for one run.

## Anti-goals (a failure even if it technically works)

- The client says it picked something up or says what it did.
- A freeze or flame that survives a pause wrongly: a level-up or chest must hold their timers.
- Many pickups on the ground make a run trivial. Chance must stay low.
- The flame goes into `Config.Weapons`: that table also feeds level-up offers, the Backpack, Unlocks, the chest screen and `WeaponFxController`. A flame there would be offered at level-up.

## Rules (the owner's decisions are marked)

**Where pickups come from**
- On the ground (owner): every 3 to 4 minutes of run time, one pickup at a random spot of the map. The next time is drawn again after each one. The first comes 3 to 4 minutes after the start. In a 25 minute run that is 6 to 8 pickups.
- From enemies (owner): a killed enemy has a very small chance to drop one where it died. Proposal: 0.1% a kill (a run kills thousands, so 2 to 3 a run).
- Which kind (proposal): a weighted draw from `Config.Pickups`, Chicken 3, Flame 2, Hourglass 1.
- Time is the run clock (`RunDirector:Elapsed()`), which stands still in a level-up or chest pause.
- A pickup stays until someone takes it (proposal: no timeout, no cap; the numbers above keep the total low).

**Taking one**
- A living player walks within `TakeRadius` (proposal 4 studs) of it, as with a chest. The first one in range gets it. A dead or down player cannot.
- The pickup disappears, then its effect runs.

**Effects (numbers are proposals, tuned in play with 100 enemies at most)**
- **Chicken:** heals the taker 30 HP, capped at their max HP. Shown as the green `+30` the HUD already draws for NoodleBowl and Vitality.
- **Flame (owner: as in the wiki):** for 10 seconds the taker breathes fire along the way they face. Every 0.25 s a lane 40 studs wide and 100 long in front of them (owner, after a playtest; it was 12 by 28) is hit for 12 damage, and it pushes nothing. It follows the taker's facing, so it works when walking. Damage is scaled by the taker's damage mod (Might) and not by cooldown or crit. A second Flame while burning resets the timer to 10 s, it does not stack. It ends if the taker dies, and a pause holds it.
- **Hourglass:** for 10 seconds every enemy is frozen: it does not walk, does not start a shot, and deals no contact damage. Enemies that spawn meanwhile are frozen too. Weapons still hurt frozen enemies. A second Hourglass resets the timer to 10 s. A pause holds it. Death and bosses freeze too (proposal; Death has 500,000 Hp so a 10 s breather costs nothing).
- Arrows already in the air keep flying (proposal; stopping them means freezing them on the client too).

**Looks (client only, `PickupController`; proposals)**
- A pickup on the ground floats and turns slowly over a soft glow, so it is seen across the arena. The owner makes the models and icons (2026-12-18): models in `Assets/Pickups/<Id>.rbxm`, an icon as a small sign above the pickup. Until they exist a placeholder box is drawn.
- Flame: a fire cone drawn in front of the taker for 10 s, seen by everyone. Hourglass: a blue ring turns round the taker for the length of the freeze, and frozen enemies are tinted blue and stop their Walk clip. Use the `roblox-vfx` skill for the flame and the ring (DEVELOPMENT.md rule).
- Sounds: from the Creator Store through the `roblox-sfx` skill, or the owner's own. They follow the SFX switch.

## Approaches

1. **One `PickupService` + `Config/Pickups.luau`, Flame as an effect of its own (chosen by the owner).** The service owns the ground list, the spawn timer, taking, and effect timers for Flame. Heal goes through `PartyService`, Freeze through `EnemyService`. Flame is not a weapon in the loadout.
2. *Flame as an instant burst round the taker (rejected by the owner).* Smaller (it would reuse `HitCircle` only) but not what the wiki shows.
3. *Flame as a temporary weapon in the player's loadout.* Rejected: it would take one of the 6 weapon slots, show in the level-up, Backpack and end screen, and need every `Config.Weapons` reader to skip it. Flame's own state in `PickupService` avoids all of that.

## Parts

New:
- `Shared/Config/Pickups.luau`: one row per kind: `Name`, `Weight`, `Effect` (`"heal"`, `"flame"`, `"freeze"`), the effect's numbers, and the look. Plus a table of the rules: `GroundEvery = { 180, 240 }`, `EnemyChance = 0.001`, `TakeRadius`.
- `Shared/Pickups.luau`: pure rules, spec `tests/Pickups.spec.luau`: the weighted draw from a roll, the next spawn time from a roll, a random point inside the walkable limits, and the timer step (`left -= dt`, refresh on a second pickup). Plain numbers only so Lune runs it (as `Shared/Arena`).
- `Services/Run/PickupService.luau`: the ground list `{ id, kind, x, z }`, the spawn timer, taking, and the flame timers. Sends the list to clients as a Property of flat numbers (the chest's way). Signals: `Taken(kind, userId)`; `Flame(userId, seconds)` and the flame hits through `WeaponService`'s `Fired`-style packet so the client draws the lane (the builder picks the packet).
- `Controllers/Run/PickupController.luau`: draws pickups, the flame cone, the freeze ring and the blue tint.
- `/pickup <chicken|flame|freeze>` for the owner and testers (same gate as `/give`, `DevService`): puts one 10 studs in front of the caller. Added to `docs/DEV_TOOLS.md`.

Changed (small):
- `PartyService:Heal(plr, amount)`: adds HP up to the max, updates the shown value the way `_tick` does.
- `EnemyService`: a freeze timer (`:Freeze(seconds)`) that counts down only while not paused. While it runs, `_tick` skips `EnemySim.step`, the separation and `_stepBullets`' new attacks, and `ContactDamage` returns 0. It still spawns waves, still sends snapshots (MISTAKE 8: a freeze must not stop replication, or clients sweep every enemy as stale). It tells clients the time left (a Property) so they tint and stop the walk.
- `EnemyService` kill path: a kill rolls `EnemyChance` and gives `PickupService` the spot (the way `TakeBossDeaths` hands spots to the chest).
- `EnemyRenderController`: tint and stop the Walk clip while frozen.
- `Main.server` already loads `Services/Run/`, `Controllers/Run/` likewise: no registration.

## Constraints from the codebase

- Server authoritative. The client sends nothing for a pickup, so there is no Client method to type-check or rate-limit. The Property read still counts against the Service's rate limit (MISTAKE 9 and 26): if a limit is set, it must cover the Properties and accept the empty call.
- Hooks run before `OwlInit` finishes (MISTAKE 3): build the controller's state in `OwlStart`.
- Pause: everything with a timer uses the run clock or checks `IsActive()`, as `WeaponService` does. A new loop must not run in a level-up pause.
- Test with 100 enemies at most (`Config.Timeline.PeakCount`).
- Validate every config row at load, like `Config/init.luau` does for maps and weapons, so a typo in an `Effect` fails at start.

## Left to the builder

- The packet that draws the flame lane (reuse `Fired` with a pickup id, or a signal of its own).
- Looks of the three pickups, the ring and the cone; the sound picks.
- How the freeze reaches the client (a Property of the end time is the proposal).
- Whether in-flight arrows are held on the client.
- All numbers above (they are proposals, as in `Config`).

## Docs to update when it is built

- `GAME_DESIGN.md`: a Pickups section (this design, with the owner's marks) and the Run loop line.
- `docs/DEV_TOOLS.md`: `/pickup`.
- `DEVELOPMENT.md`: where pickup code lives, one line.

## Checks

- `tests/Pickups.spec.luau`: the draw hits every kind by its weight, the spawn time stays in 180 to 240, spots stay inside the limits, a refresh resets to 10.
- Studio, with the owner's OK: `/pickup` each kind; chicken at low HP; flame on a horde (lane matches the drawing, a level-up pause holds it); freeze with shooters and a boss (no walk, no damage, snapshots keep flowing, an enemy count on the client stays the same); 3 players, two take pickups at once; a ground pickup spawns in 3 to 4 minutes (use `StudioStartAt` or a shortened test value, never commit it).
