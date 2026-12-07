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
