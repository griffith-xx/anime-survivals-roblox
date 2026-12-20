# Level-up without freezing the party: design

Date: 2026-12-20. Status: built 2026-12-20; the owner tested it in Studio and it passed (which of the checks below were run was not recorded). Decision of the owner (2026-12-20): approach B below. Chests: look at them later.

Call made in the plan: the push distance equals `PushRadius`, so no pushed enemy stays inside the radius.

## Intent and why

Today a level-up pauses the whole run for everyone while one player (rotating) picks 1 of 3 offers, for up to 10 seconds ([GAME_DESIGN.md](../../../GAME_DESIGN.md), "Co-op: shared XP and level-ups"). A friend who tested a party run called it annoying: "I have to stop and wait a long time while someone else chooses". The other players have no say in the pick, so their wait is pure dead time, and it repeats at every level-up, most often early in the run.

The change: in a party, only the player who is choosing stops. Everyone else keeps playing.

## Goals

- In a run with 2 or more living players, a level-up stops only the chooser. Enemies, projectiles, the run clock, gems, pickups and the other players' movement and weapons go on.
- The chooser cannot be hurt while choosing, and has a short moment of safety after choosing, so the pause is not a trap.
- Rotation, offers, the 10-second limit, auto-pick on time-out, the Auto level-up switch and the dead-player skip stay as they are.
- A solo run feels exactly as now.

## Non-goals

- Chests were out of scope at first; the owner asked for the same treatment the same day (see "Chests" below).
- More than one chooser at a time, or one pick for every player at every level-up (approach C below).
- Any change to the XP bar (still shared), the offers, or the rotation.

## Anti-goals (a failure even if it technically works)

- The chooser dies or loses most of their HP because enemies piled on them while they stood still.
- The client decides who is safe or how long (server-authoritative; the client only sends the index it picked).
- A chooser who is unharmed for up to 10 seconds can be used as an exploit (see "Known side effect").
- Solo play gets worse.

## Constraints from the code as it is

- One global flag: `RunDirectorService:Pause()` sets `_paused`, anchors every character and sets the `Paused` property. `IsActive()` reads it and about 15 places depend on it (enemies, weapons, gems, pickups, the party tick, chests, the run clock). `ChestService` uses the same Pause and Resume.
- `LevelUpService:_begin` calls `RunDirector:Pause()` when it opens a choice and `Resume()` when none is left.
- The player's HP and contact damage are worked out in `PartyService:_tick` (`ContactDamage`, `TakeBulletHits`, armor).
- Clients freeze their own animation, bullets and coins from the `Paused` property. A party level-up will no longer set it, so they keep running by themselves: no client change is needed for that.
- The client already shows "Another player is choosing..." to the others ([LevelUpWindow.luau](../../../src/ReplicatedStorage/Shared/LevelUpWindow.luau)). It is a small label, not a block, and stays.
- Per-run state must not live in a per-character hook, and Reset Character must be tested ([MISTAKE_INDEX.md](../../../MISTAKE_INDEX.md) 4). A rule about the whole party is tested on every member with 3 players (10).

## Approaches considered

- **A. Keep the full freeze, make it shorter** (5 seconds in a party, merge level-ups that come one after another into one pause). Cheapest: Config numbers and a small merge. Rejected: the others still stand and wait, just less. It does not fix what the friend said.
- **B. Stop only the chooser (chosen).** The chooser stands still and cannot be hurt; the game goes on. Needs per-player state in place of the global pause for this one case. It keeps the rotation and the shared bar.
- **C. Every player picks at once, each from their own offers.** Nobody waits. Rejected for now: a party of 3 would get 3 upgrades per level against 1 solo, and the shared XP bar and the balance would have to be redone.

## Design (approach B)

**Which mode.** When a choice opens, count the living players in the roster. If more than one lives, use the new per-player stop. If only the chooser lives (a solo run, or the rest are graves), use the existing global `Pause()` unchanged. The mode is fixed for that choice. Reason: with nobody else to wait, the freeze is harmless and is the tested path. This rule is my call, not the owner's.

**While a party choice is open (for the chooser only):**
- The character's `HumanoidRootPart` is anchored (it stands still).
- A shield is set on them in `PartyService`: contact damage and arrows do nothing to them. Arrows that reach them are taken out of the sky and do nothing, so none hit them later. No Hurt effect is sent.
- Their weapons keep firing, from where they stand (the run is active). Their pickups and gems in range are still collected. Healing (Noodle Bowl) goes on.
- `RunDirector:Pause()` is not called, so `Paused` stays false and everything else runs.

**When the choice ends (pick, time-out, auto-pick, or the chooser leaves):**
1. Unanchor the chooser.
2. Push every non-boss enemy within `Config.LevelUp.PushRadius` of them outward, the same push the Whip uses (`EnemySim.knockAway`; a boss, a miniboss and Death are never pushed). Enemies will have piled round a standing player; without this they would all hit the moment it ends.
3. Keep the shield for `Config.LevelUp.GraceSeconds` more, so they can walk out. After that the shield is off.
4. The next pending level-up opens at once for the next living player in the rotation, as now. The chooser of the next level-up gets the same treatment, so chained level-ups never leave a gap with nobody shielded.

New numbers, in `Config.LevelUp`, all proposals: `PushRadius` 8 studs (18 was tried and was too far, owner, 2026-12-20), `GraceSeconds` 2. `ChooseSeconds` stays 10 for everyone.

**Rules for the other state:**
- XP and gems keep coming while someone chooses, so more level-ups can queue. They resolve one at a time through the existing `_pending` count.
- The run clock does not stop, so bosses, miniboss timers and pickups run on the whole time. This is the point of the change.
- A chest cannot be opened while a party choice is open (the chest stays on the ground and opens when the choice is done, at most 10 seconds). Reason: the chest's screen and Pause would cover the choice and the choice's timer would run unseen.
- The chooser leaves the game: existing path, the choice goes to the next living player. Nothing to unanchor.
- The run ends while a choice is open: existing `_runOver` path, nothing granted.
- The chooser uses Reset Character: their new character must be anchored again and the shield kept, and a reset that kills them is the same as a death today. `OwlOnCharacterAdded` in `RunDirectorService` anchors only when `_paused` is true, so `LevelUpService` needs its own hook for this.
- A teammate revives during a global freeze (the solo-style mode): the freeze stays until the choice ends, at most 10 seconds. Accepted.

**Server-authority:** the client sends only the offer index to `LevelUpService:Choose`, and only the current chooser is accepted (unchanged). The shield, anchor and push are all server-side. No new Client method is added, so no new validation or rate limit is needed.

## Known side effect

While the chooser stands unharmed, enemies chase the nearest player, so many of them may go to the chooser and away from the others. That is relief for the others, and a chooser only does it for a few seconds at each rotation turn. It is accepted; Auto level-up shortens it. Watch it in playtests.

## Parts to touch (for the builder)

- `LevelUpService.luau`: the mode choice, anchor, shield, push, grace; a hook for Reset Character; `IsChoosing()` for the chest. Fix its header comment (it still says the whole game pauses).
- `PartyService.luau`: a per-player shield with an expiry (`math.huge` while choosing); `_tick` skips contact damage and arrow hits for a shielded player but still takes the arrows out. Fix the comment in `_tick` ("Players other than the chooser still walk in a level-up pause"): it is out of date today.
- `ChestService.luau`: do not open a chest while `LevelUpService:IsChoosing()`. Check that this adds no dependency cycle.
- `Config/init.luau`: `PushRadius`, `GraceSeconds` under `Config.LevelUp`.
- `EnemyService.luau`: a push-only method (no damage). `EnemyService` has no such public method today: `HitCircle` and the arc hit both damage as well. Both push through `EnemySim.knockAway(..., Config.Knockback.Seconds, Config.Enemy.Heavy)`, which already skips bosses and Death; the new method calls the same function and adds nothing else.
- Docs on build: [GAME_DESIGN.md](../../../GAME_DESIGN.md) ("Co-op: shared XP and level-ups": the pause paragraph, and the Auto level-up line if it says "no pause for anyone"), and [DEVELOPMENT.md](../../../DEVELOPMENT.md) if a test attribute is added.

## How to know it works (Studio, with the owner's OK first)

1. Two players, 100 enemies: while A chooses, B's character walks, enemies move, the run clock counts, and B's weapons fire.
2. A takes no damage for the whole choice plus the grace; after it ends, A's HP is not below what it was by more than a small amount, and enemies near A have been pushed out. Do it at the peak count, and with a boss next to A (it must not be pushed, and the shield must still cover A).
3. Three players, chained level-ups: the rotation gives each living player a turn, nobody is skipped or stuck anchored (check `Anchored` of every root after the last choice).
4. Reset Character during a choice, a disconnect during a choice, and the run ending during a choice: no one is left anchored or shielded.
5. A chest touched during a choice opens after it.
6. A solo run: the freeze is as before (`Paused` true, everything stands still).
7. Auto level-up on: no screen, no anchor, no push.

Pure rules (the mode choice, the shield window) are small enough to stay in the Service. If the builder moves them to `Shared`, add a Lune spec.

## Open for the owner

- Chests: done, see "Chests" below.
- `PushRadius` 8, `GraceSeconds` 2 and keeping `ChooseSeconds` at 10 for a party are proposals to judge in a playtest.

## Chests (added 2026-12-20, owner's request)

A boss or miniboss chest works the same way. With 2 or more players alive, only the opener stops (anchored, shielded) while the chest screen is open (`Config.Chest.Seconds`, or until they skip it); the others play on, see the lid open and a yellow-orange `Opening chest...` over the opener's head, and do not see the chest screen. With one player alive the run pauses as before, and the others (graves) still watch the screen.

- The hold, the shield, the push and the grace moved into `PartyService` (`Hold(plr, label)`, `Release(plr)`, `AnyHeld()`, `Living()`) so both features share them and neither service has to depend on the other. The `Held` Property (UserId, label, ...) feeds the tag over heads; `HeldTagController` draws it, in place of the code that was in `LevelUpController`.
- A chest screen and a level-up choice never overlap, so a player is never asked two things at once: a chest waits while anyone is held, and a level-up waits while a chest screen is open (`LevelUpService` tries again every 0.25 s). A wait is at most `Config.Chest.Seconds` or `ChooseSeconds`.
- `ChestService.Opened` gains a last argument, `party: boolean`; a non-opener ignores the window when it is true.
- The push and grace numbers are the same (`Config.LevelUp.PushRadius`, `GraceSeconds`).
