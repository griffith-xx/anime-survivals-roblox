# Lobby checks

## L1: modes and party pads, 2026-12-07

Measured in Studio, driven through MCP: one Play as the lobby, one with the Workspace attribute `StudioMode = "Run"` (removed afterwards), and a local server with 3 players.

| Check | Measured | Result |
|---|---|---|
| Lobby by default | mode `Lobby`, three pads at 0/3, no enemy parts or `[EnemyService]` line, Roblox camera on the avatar, 1 service proxy | pass |
| Run unchanged | mode `Run`, 9 service proxies, 60 enemy parts, run screens, camera at height 80, a death gave "Run over" | pass |
| Host | only the first player on the pad saw Start; the label read 1/3, 2/3, 3/3 | pass |
| Start | a real mouse click (solo) and the host's remote call (3 players) each wrote one log line listing the members | pass |
| Refused | a non-host's remote call returned false and wrote nothing | pass |
| Hand-over | host stepped off: the second player got Start; on return the first joined the end of the line | pass |
| Reset | host reset on the pad: the next player got Start; the old host had no button and one `Lobby` screen | pass |
| Leave | host left the game: the next player got Start | pass |
| Two pads | two players hosted two pads at the same time | pass |

## Limits of the L1 check

- A fourth player on a full pad could not be tried with 3 players; `tests/PartyPads.spec` covers it.
- A live server was not tried: the reserved-server and VIP branches of the mode rule are covered by `tests/Mode.spec` only.
- The count above a pad was read from its properties; nobody has looked at it on screen.
- Touch and gamepad were not tried on the Start button.
- Start only writes a log line until L2, so this build must not be published.

## L2: teleport, 2026-12-07

Measured in Studio, driven through MCP, solo. Temporary values (a forced `Run` mode, a missing party member, a wrong place ID, `EndAt = 8`) were removed afterwards.

| Check | Measured | Result |
|---|---|---|
| Pad to run | a real click on Start: a new test server in mode `Run` with `Members` and `TeleportData`, `run started players=1`, 60 enemies | pass |
| Back to lobby | a death: "Run over" counted down from 10, then a new test server in mode `Lobby` | pass |
| Win | "You win / Back to lobby in 6", then a new test server in mode `Lobby` | pass |
| One teleport | two remote calls of Start: `true` then `false`, one log line, no button, label `Starting...` | pass |
| Failure | wrong place ID: "Teleport failed. Try again." for 4 s, button back, label `1/3`, the reason in the log | pass |
| Waiting | a missing member: "Waiting for your party...", `elapsed=0 enemies=0`, the run started after the wait | pass |
| Reset while waiting | first measured: `run started`, then `run ended: wiped`. After the fix: full HP, no coffin, the run started and went on | pass |
| Party of 3 | a local server cannot teleport (`Cannot Teleport in the current Studio context`), so only the failure path ran: each press wrote one start and one failure line, all three saw the message, the pad stayed `3/3` and the host could press again | group teleport left to the published test |

Two defects were found and fixed: OwlKnit did not start once the Studio server waited for a player (`MISTAKE.md` 11), and a Reset while waiting wiped the run as soon as it started (found by the branch review).

## Published test, 2026-12-07

Reported by the owner, three devices on the published place. The server log was not read.

| Check | Reported | Result |
|---|---|---|
| Party to run | teleported from the lobby, no errors, the run was playable | pass |
| The run waited for all three | not checked (`run started players=3` in the server log would show it) | open |
| Back to lobby | the run was not played to its end | open |

## Limits of the L2 check

- A Studio test teleport opens a copy of the place that can be minutes behind the editor, so a destination server was only used to check behaviour that did not change in between.
- Studio has no reserved server (`PrivateServerId` is empty there); only the published test reaches one.
- A teleport that succeeds but takes more than `StartTimeout` (15 s) would show the failure message; its real duration is unknown.
- The wait for a real party has only `tests/RunStart.spec` and the solo "Waiting" check behind it until the server log of a published run is read.
