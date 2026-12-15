# Run loop gate results

Gate for milestone M1 of [the run loop plan](superpowers/plans/2026-12-06-run-loop.md). Thresholds are the builder's proposal; the design doc sets none.

## M1 horde prototype, 2026-12-06

Measured in Studio Play (one local player, 300 chasers, 15 Hz snapshots, 800-byte packets), driven through the Studio MCP: a client script walked the character for 60 s while recording frame times.

| Metric | Pass | Measured | Result |
|---|---|---|---|
| Server tick (sim + encode + fire) | avg at most 2 ms, max at most 8 ms | avg 0.09-0.11 ms, max 0.22 ms (over 2 minutes of 5 s windows) | pass |
| Client FPS, average over 60 s | at least 55 | 60.0 (3730 frames); 1% low 54.2; worst frame 25 ms | pass |
| Payload received per client | at most 40 KB/s | 28-32 KB/s (3 packets per tick, 2127 bytes per tick) | pass |
| Active enemies after 60 s | 300, none stale | 300 enemy parts, HUD shows 300 | pass |
| Motion | no popping or stepping | see "Finding" below; after the fix on-screen speed p50 9.95 studs/s against a sim speed of 10, p99 13.1, max 19.1 | pass after fix |
| Controls | W moves toward the top of the screen | W moved the character to negative Z, camera follows at z + 12 | pass |

## Finding: the first interpolation design stepped at 15 Hz

The first run passed every numeric row, but measuring on-screen enemy speed per frame showed p50 = 42 studs/s and only 23% of frames with any movement. Enemies moved one 0.67-stud step every fourth frame instead of gliding.

Cause: the client rendered at `GetServerTimeNow() - 0.15`. With snapshots every 0.0667 s and about 7 ms latency, that time is always older than the second-newest sample, so the interpolator held that sample and jumped when a new packet arrived. No constant delay can sit between the two newest samples for every packet phase. The clocks themselves agreed (client minus packet time was 5.6-8.7 ms).

Fix: `SnapshotInterpolator.renderTime` anchors the render clock to the newest packet (one tick behind it, advancing in real time, held at the newest when a packet is late). `Net.InterpDelay` was removed. The fix has a Lune spec that failed first.

## Limits of this measurement

- Studio caps rendering at 60 FPS, so FPS headroom is unknown. The slowest-graphics-quality repeat in the plan was not done.
- All 300 enemies end up piled at the stop radius around the player, because M1 has no enemy-to-enemy separation. Draw and overdraw cost is lighter than a spread horde. Re-measure in M3 with the spatial grid, separation, weapon and gems running.
- One player only. Payload per client scales with the number of clients on the server side (3 players send the same packets 3 times).
- Mobile and low-end devices were not tested.
- Smoothness was judged by per-frame speed statistics, not by eye. The owner should look at it in the M2 playtest.

## M2 re-check, 2026-12-07

Same method with the M2 code on (party camera, HP, contact damage, HUD). Contact damage was lowered temporarily in `Config.luau` so the player survived the 30 s FPS recording; the file was restored with git afterwards and the committed value is `ContactDps = 5`.

| Metric | Pass | Measured | Result |
|---|---|---|---|
| Server tick | avg at most 2 ms, max at most 8 ms | avg 0.10 ms, max 0.18 ms | pass |
| Client FPS, 30 s of walking (shorter than the 60 s of M1) | at least 55 | 59.96; 1% low 54.6; worst frame 40 ms | pass |
| Payload received per client | at most 40 KB/s | 29.0 KB/s | pass |
| Active enemies | 300 | 300 | pass |

M2 behaviour checked in Studio Play through the MCP:

- With the committed damage the player dies a few seconds after the horde arrives: the server prints `run ended: wiped`, the Run over overlay shows, `WalkSpeed` is 0, and the `[EnemyService]` lines stop.
- With the damage lowered, the HP bar drained from 0.92 to 0.04 in about 10 s, then the overlay showed.
- `JumpPower` is 0 and the character did not rise after Space was pressed.
- W moves the character toward the top of the screen; the camera follows the player.

Not done: a human look at the motion, and testing with more than one player.

## M3 check, 2026-12-07

Measured in Studio Play (one local player) with the weapon, gems, XP, separation and top-up running. `Config.Enemy.ContactDps` was lowered to 0.2 for the run so the player survived 60 s, then restored with git; the committed value is `ContactDps = 1`. A client recorder (task.spawn) walked the character in circles for 60 s, then stood still for 20 s; the server `[EnemyService]` and `[GemService]` lines came from the console.

| Metric | Pass | Measured | Result |
|---|---|---|---|
| Server tick (top-up, step, separation, weapon, gems, encode, fire), 300 enemies | avg at most 2 ms, max at most 8 ms | avg 0.64-0.77 ms (0.38 in the first window), max 1.06 ms over 22 windows of 5 s | pass |
| Client FPS, 60 s of walking | at least 55 | HUD showed 60 for the first 30 s and about 240 for the rest (Studio stopped capping); recorder average 146, p99 frame 18 ms, worst frame 77 ms | pass |
| Payload received per client | at most 40 KB/s | 28.1-33.1 KB/s | pass |
| Enemies | 300 on the server; client parts within 5 | 300 on the server in every window; client parts 299-300 | pass |
| Spread, walking | at most 12 within 3 studs | `near` 0-9 | pass |
| Spread, standing still 20 s | at most 12 within 3 studs | `near` 4-7 | pass |
| Combat | kills grow; bolt visible; dead parts disappear | kills 7 to 263 in about 100 s (about 3 per second); up to 3 bolt lines alive at once; client enemy parts stayed at 300 while the server killed and refilled | pass |
| XP | gems appear and vanish; level rises; bar fills | level 1 to 7; gem parts followed the server `gems=` value within a few (4/4, 12/12, 19/20, 23/23, 27/27, 33/32, 39/39); screenshot shows the bar part filled and blue gems | pass |
| Motion | no stepping | tracked 25 enemies: p90 on-screen speed 9.88 studs/s against a sim speed of 10 (p50 2.5 because boxed-in enemies hold still on purpose) | pass, see limits |
| Death path | weapon stops, overlay shows, Reset Character does not revive | `Humanoid.Health = 0`: `WalkSpeed` 0, `run ended: wiped`, overlay visible, no more `[EnemyService]` or `[GemService]` lines; `LoadCharacter()` gave `WalkSpeed` 0 | pass |

## Finding: separation alone left a pile around the player

The first M3 run failed the Spread row: `near=37` and the run was wiped within 15 s even at `ContactDps = 0.2`. `tests/CrowdSim.spec` reproduced it without Roblox (`near=31`, 789 overlapping pairs). Each tick `EnemySim.step` pulled every enemy 0.67 studs toward the player while separation pushed an overlapping pair apart by at most (2 - d) / 2 each, so the push balanced at a distance of about 0.67. Levers tried in Lune, one at a time: more neighbours (`near` 32), two passes (18, tick cost doubled), three passes (22), a larger stop radius (21). None reached 12. Fix: an enemy overlapped by `Config.Enemy.CrowdLimit = 2` or more others does not advance that tick. Result in Lune: `near=8`, no overlapping pairs, 0.57 ms; in Studio the table above.

## Limits of this check

- Studio ran at 60 FPS for the first half and about 240 for the second (the cap lifted when Studio changed focus), so the FPS row is not a clean 60 s at one rate. Mobile and low-end devices are untested.
- One player only. Payload per client scales with the number of clients.
- Smoothness is judged by speed percentiles of 25 tracked enemies, not by eye. p99 and max speed were not recorded, so a rare spike is not excluded. The owner should look at it.
- Enemies boxed in by others hold still, so the mob does not flow around a crowd. Whether that reads well is a look-and-feel call for the owner.
- A late-joining client does not see gems dropped before it joined.
- Kill rate (about 3 per second against 300 enemies) and XP curve are untuned proposals.
- The run was not played to the end with the committed `ContactDps = 1`; the first (failed) run at 0.2 shows the old pile killing the player in 15 s, and the fixed run kept the player alive for 100 s at 0.2.

## M4 check, 2026-12-07

Measured in Studio Play (one local player). For the run `Config.Enemy.ContactDps` was 0.2, `Config.LevelUp.ChooseSeconds` 20, `Config.Xp` Base 2 / Step 2, so level-ups came fast and the player survived. All four were restored with git; the committed values are `ContactDps = 1`, `ChooseSeconds = 30`, Base 5, Step 10. A client recorder (RenderStepped, 50 s) and real mouse clicks (`user_mouse_input`) drove the check; the `Choose` remote was called directly from a Client script for the security rows.

| Check | Pass | Measured | Result |
|---|---|---|---|
| Offers | 3 offers of one kind, new or upgrade | e.g. "Bolt Lv 2 / NEW Burst / NEW Lance" | pass |
| Pause freezes the horde | enemy parts and positions unchanged for the whole panel | 300 parts at +0.3, +3 and +8 s, same position sum; player HP and position unchanged | pass (after fix, MISTAKE.md 8) |
| Resume | no jump | max median enemy step after resume 0.21 stud/frame | pass |
| Real click | panel closes, loadout changes | panels closed 1.3-2.1 s after the click; HUD went Bolt 1 to 5, then Might 1 to 2 | pass |
| Timeout | random pick at `ChooseSeconds` | panel open 20.03 s, then Burst 1 added, HUD updated | pass |
| Several level-ups in a row | next panel opens after each pick | 12 levels reached in one run, panels chained | pass |
| `Choose` bad arguments | rejected, panel stays open | 0, 4, 1.5, -1, NaN, huge: returned false; "x", none, nil, table: refused by TypeChecker (`Expected number, got ...`) | pass |
| `Choose` spam | rate limiter acts | 25 calls in a burst: 3 refused, then kicked, banned 60 s after 10 violations | pass |
| Server tick, 300 enemies | avg at most 2 ms | avg 0.07-0.42 ms, max 1.01 ms | pass |
| Payload per client | at most 40 KB/s | 2127 bytes/tick x 15 = 32 KB/s | pass |
| Enemies | 300 | 300 in every window | pass |

## Limits of the M4 check

- One player only. The 3-player rotation, a wrong player calling `Choose`, and the chooser leaving mid-pause are covered by `tests/PartyRotation.spec` and by reading the code, not by a Studio run.
- "No pending choice" was not called on its own: a level-up was pending in every call. The code path returns false when `_current` is nil.
- Death or Reset Character with a queued level-up was not played in Studio.
- FPS was not measured in this run (M3 measured 60+ with the same replication).
- The spam test kicks the Studio player; it must be the last step of a run.

## M4 final-review fixes, checked in Studio 2026-12-07

Run with `ContactDps = 0.2`, `Xp` Base 2 / Step 2 and, for the first row only, the `Choose` limiter temporarily `perPlayer(1, 30)`; all restored with git.

| Check | Measured | Result |
|---|---|---|
| A refused `Choose` brings the panel back | one remote call used the limit, then a real click on the first offer: server logged `hit rate limit on "LevelUpService"`, panel visible again with the same 3 offers | pass |
| Run ends while a choice is open | `Humanoid.Health = 0` during the pause: server `run ended: wiped`, panel hidden, "Run over" overlay shown, no errors in the console | pass |

Not run: the `Choose` call that is accepted after the run ended (covered by reading `_runOver`), and the deferred minors listed in the branch review.

## M5a check, 2026-12-07

Measured in Studio Play (one local player standing still). For the run only: `BossEvery = 20`, `EndAt = 90`, `PeakAt = 40`, `ContactDps = { 0.1, 1 }`, boss HP 300, `ChooseSeconds = 11`. All restored with git; the committed values are 300, 1800, 1200, `{ 1, 10 }`, 1500 and 30. A client recorder printed enemy parts every 4 s; level-ups resolved by timeout.

| Check | Measured | Result |
|---|---|---|
| Waves | 65 parts at the start, 289 at about `elapsed=40`, 300 at `elapsed=42` | pass |
| Boss | 4 bosses at the 20, 40, 60, 80 marks; each walked from about 60 studs to 2.4-2.6 studs through the horde | pass |
| Boss size and pool | 0 parts whose size did not match their colour, in every sample, including after 3 bosses died | pass |
| Pause | `elapsed=` stayed the same across stats lines while a level-up was open | pass |
| Win | `run ended: won`, overlay "You win", 0 enemy parts 2 s later | pass |
| Wipe (second Play) | `Humanoid.Health = 0` at about 6 s: `run ended: wiped`, "Run over", no boss line after 35 more seconds | pass |
| Server tick, 300 enemies | avg at most 0.78 ms, max 1.59 ms | pass |
| Payload per client | 2127 bytes/tick x 15 = 32 KB/s | pass |

## Limits of the M5a check

- Not played at the real values: the 30-minute curve, boss HP 1500 and boss damage are untuned.
- One player, standing still.
- The screen captures of this run showed the UI but not the 3D world. The camera was in place above the ground, so boss looks and motion still need a human look.
- The Studio place had API access off, so nothing was saved.

## M5b check, 2026-12-07

Measured in Studio Play (one local player). Temporary values for the run only, all restored with git: `BossEvery = 20`, boss HP 100, `Shooter.From = 0`, low contact and bullet damage, `ChooseSeconds = 8`, `Chest.Seconds = 15`; the second Play also `StartCount = 300` and no level-ups.

| Check | Measured | Result |
|---|---|---|
| Shooters | orange enemies present; live bullets at most 48 at 300 enemies (cap 120) | pass |
| Hit | 2 bullets removed by a hit during one walk | pass |
| Pause | 8 bullets at a level-up and 14 at a chest, none moved; largest step after resume 0.36 stud per frame | pass |
| Chest, walking | not open at 22 studs; opened on walking into it; screen named the upgrade and the HUD matched | pass |
| Skip | a real Space press closed the screen | pass |
| Timeout | the screen closed by itself | pass |
| No open during a level-up | player moved onto a chest mid level-up: closed until the level-up ended, then opened | pass |
| Wipe while open | "Run over", no chest screen, no bullets left | pass |
| Gate, 300 enemies | server tick avg at most 0.79 ms, max 1.01 ms; 2127 bytes/tick (32 KB/s) for enemies; 60 FPS | pass |

## Limits of the M5b check

- One player. Another player skipping, the opener leaving, and two chests side by side were checked by reading only.
- "Nothing to upgrade" was not seen in Studio; the empty list is covered by `tests/Loadout.spec`.
- Bullet payload was not measured; the 32 KB/s figure is enemy snapshots only.
- The bullet cap was not reached in Studio; it is covered by `tests/Projectiles.spec`.
- Numbers are untuned, and nobody has judged by eye how the bullets read.

## M6 check, 2026-12-07

Measured in a Studio local server with 3 players, driven through MCP. Temporary values for the run only, all restored with git: `ReviveSeconds = 12`, low contact and bullet damage, `ChooseSeconds = 4`, XP `Base = 40`.

| Check | Measured | Result |
|---|---|---|
| Edge | walking apart on both axes, each player at most 51 studs (limit 50) and 38 studs (limit 35) from the middle, read on the server | pass |
| Server frame check | a 400-stud teleport was pulled back to the frame plus margin | pass |
| Coffin | coffin appeared, the downed player could not move; 0 enemies within 5 studs of it in 95 one-second samples | pass |
| Lock | camera stayed; living players stopped at the locked edge | pass |
| Revive | after the timer, 0.50 HP at the corpse, could walk; nobody else was teleported | pass |
| Two down | the first revived, the camera stayed locked until the second did | pass |
| Rotation | 90 s with Player2 kept down: no offer for Player2, the others got them | pass |
| Leave | downed player kicked: coffin gone, camera free | pass |
| Wipe | all down at once: "Run over" on the screens, server `run ended: wiped` | pass |
| Late join | not run | - |
| Solo death | one player, `Health = 0`: "Run over", server `run ended: wiped`, no revive after 36 s | pass |

## Limits of the M6 check

- Late join while locked is not checked in Studio.
- Coffin, lock, revive, two down, leave and wipe were run before the frame-edge fix of the same day; only the edge and server frame rows were repeated after it.
- The server reads replicated positions, so a few studs over the frame is latency; the server pulls back only past the 10-stud margin.
- Nobody has judged the shared camera by eye.
