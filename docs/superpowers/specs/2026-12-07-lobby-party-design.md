# Lobby and party: design

Project 2 of the build order in [GAME_DESIGN.md](../../../GAME_DESIGN.md). Date: 2026-12-07.

**(owner)** marks what the owner decided. **(call)** marks a choice made while writing; change any that is wrong.

## Intent

A player arrives in a small walkable hub, forms a party of 1 to 3 by standing on a pad, plays a run on a private server and comes back to the hub. Playing together needs no menus.

## Goals

- Lobby to run to lobby works for 1, 2 and 3 players.
- A player who drops from a party run can return with what they had. (Deferred, see Rejoining.)
- The run loop stays testable in Studio without publishing.

## Non-goals

- Shops, permanent upgrades, charms, saved data and rewards (projects 3 and 4).
- A map picker and map unlocks: there is only one map.
- An invite menu, party codes, a friends filter, a kick button.
- Lobby art beyond a greybox.

## Anti-goals

- The client decides who is in a party or which server to go to.
- A rejoin starts a fresh run.
- A lobby server runs run code (enemies, damage).

## Constraints

- One place. Each run has its own reserved server.
- A reserved server is reached with `TeleportAsync` and `TeleportOptions.ReservedServerId` set to a GUID made on the server. `ReserveServerAsync` and access codes are deprecated. Reusing the ID reaches the same reserved server, and starts a new instance if the old one has closed. On arrival `game.PrivateServerId` equals the ID. ([docs](https://create.roblox.com/docs/projects/teleport-private-servers.md), read 2026-12-07)
- Studio Test mode can run `TeleportAsync`, but `PrivateServerId` and `JobId` are empty there ([docs](https://create.roblox.com/docs/projects/teleport.md)). Tried 2026-12-07 with one player: the test session ends and a new one starts in the same Studio window, and `player:GetJoinData()` there holds the `TeleportData` that was sent and `Members`, the users teleported together. Several players at once have not been tried.
- The server is authoritative; Client methods are validated and rate-limited ([DEVELOPMENT.md](../../../DEVELOPMENT.md)).

## Approaches

1. **One place, one code folder per mode.** One folder and one `rojo serve`, as today. The run files move once, and Studio needs its own way to choose a mode. **Chosen by the owner.**
2. **Two places.** Complete separation and the mode follows from `PlaceId`, but two project files, two Studio sessions and two places to publish.
3. **One place, every file checks the mode.** Dropped: about 18 files to guard, easy to miss one.

## Design

### Modes

- A server is in run mode when `game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0`, otherwise in lobby mode. A VIP server is a lobby.
- `Services/Run`, `Services/Lobby`, `Controllers/Run`, `Controllers/Lobby`. Each Main loads only its mode's folder. The existing services and controllers move to `Run`. "Adding code" in DEVELOPMENT.md is updated to match.
- The server tells clients the mode before they load controllers.
- Only the geometry of the current mode is in Workspace.
- In Studio a developer can start in either mode without editing committed files. **(call)**

### Hub

- Greybox, three party pads **(call)**, every point within a 10 to 15 second walk **(owner)**.
- Normal Roblox camera and controls; the top-down camera belongs to the run. **(call)**

### Party pads

- The first player on an empty pad is the host. Others walk onto the same pad, 3 at most. The host presses Start. Solo uses the same pad. **(owner)**
- Anyone can join. No friends filter and no kick: players avoid each other and find a pad themselves. **(owner)**
- Stepping off leaves the party. If the host leaves, the next in arrival order is host. **(call)**
- The server decides who is on a pad from character positions. **(call)**
- The pad shows how many are on it. Only the host sees Start.
- After Start the pad is locked. If the teleport fails, the party stays, sees a message and the host can press Start again. **(call)**

### Starting a run

- The lobby teleports all members in one call to a new reserved server ID.
- The run server reads who is coming from `GetJoinData().Members`. It waits until every member has a character, at most 30 seconds, then starts the clock, spawns and damage. **(call)** Without this the first player to arrive can die alone and end the run for the others.
- A direct start in Studio, with no `Members`, begins as it does today. **(call)**

### End of a run

- The current "Run over" or "You win" screen counts down 10 seconds, then the server teleports everyone still there in one call, so they land in the same lobby server. **(call)**

### Rejoining

**Deferred by the owner on 2026-12-07: not built, and no longer part of this project.** What follows is kept for when it is.

- A party member who drops can return to the same run with their HP, weapons and items. One who was dead waits out the revive time that was left. Nobody outside the party can join. A solo run cannot be rejoined, because its server closes. **(owner)**
- A member who is away does not keep the run alive: if everyone present is down, the run ends. **(call)**
- In the lobby, a player whose run is still going sees a "Rejoin run" button. Nobody is pulled back automatically. **(call)**
- The run server keeps loadout, HP and revive time by `UserId`, sends the XP gems already on the ground, freezes a character that arrives during a pause, and places the player inside the party's camera frame. **(call)**
- The run record (the member list) lives in a memory store; the lobby writes it before the teleport. It is only needed for rejoining. The run server keeps it alive and removes it when the run ends or the server closes. A new server instance for a finished or expired run sends its players back to the lobby. **(call)**
- If the memory store cannot be read, the run starts anyway and rejoining is not offered. **(call)**

Screen text is English, like the current screens. **(call)**

## How it is checked

- Lune specs for the pure rules: pad membership and host order, who may rejoin.
- Studio: the lobby has no enemies, the run behaves as before, pads with 2 and 3 players, and a teleport from a pad into run mode.
- A published place with at least 2 accounts: lobby to run to lobby. The project is not done without this. Passed on 2026-12-07 with three devices ([lobby checks](../../lobby-checks.md)). Drop then rejoin is checked when rejoining is built.

## Left to the builder

The Studio mode switch, the record format and expiry times, teleport retry counts, the look of pads and buttons, the hub layout, and where a returning player sits in the level-up rotation.

## Open, not part of this project

- With strangers allowed, a newcomer can join a veteran's pad and unlock a later map by surviving 20 minutes. Decide this with meta progression.
- A kick button, if griefing turns out to be common.
