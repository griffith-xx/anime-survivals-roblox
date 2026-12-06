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
