# L1 Modes and Party Pads Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A server starts as a lobby or as a run, and in the lobby players form a party of up to 3 on a pad whose host can press Start.

**Architecture:** A pure `Mode` module names the mode, and each Main loads only that mode's folder. `LobbyService` owns the pads: it reads character positions on a short tick and keeps an ordered member list per pad with the pure `PartyPads` module.

**Tech Stack:** Luau, Rojo, OwlKnit 1.1.2, Lune, selene, StyLua.

**Spec:** [lobby and party design](../specs/2026-12-07-lobby-party-design.md).

**Project milestones:** L1 (this plan); L2 teleport to a reserved server, the pad lock and its failure message, waiting for the party, and the return to the lobby; L3 rejoining. L2 and L3 get their own plans. Until L2, Start only writes a log line, so this must not be published.

**Geometry:** the existing `Ground` is the floor in both modes. Pads exist only in the lobby, because only `LobbyService` creates them.

## Global Constraints

- The server decides who is on a pad. The client only sends `Start()`, with no arguments, rate-limited.
- The first player on a pad is the host; 3 at most; anyone can join; stepping off leaves the party.
- The mode values are exactly `"Run"` and `"Lobby"`, the folder names.
- Pure Shared modules are `--!strict`, require nothing and have a Lune spec.
- Tunables go in `Config.luau`. Screen text is English.
- Run `selene src` and `stylua src` before every commit. Claude never starts `rojo serve`, and asks before changing anything in Studio or pressing Play.

## Review Focus

1. A client that starts before the server has set the mode waits for it and does not error. Task 2.
2. Run mode loads every service and controller it loaded before the move. Task 6.
3. A host who resets or leaves the game while on a pad hands Start to the next player, with no button left behind. Task 6.
4. A player who is not a host and fires the Start remote is refused. Task 6.
5. A `StudioMode` attribute left in the place file does nothing on a live server. Task 2.

---

### Task 1: Mode

**Files:** Create `src/ReplicatedStorage/Shared/Mode.luau`; test `tests/Mode.spec.luau`.

**Interfaces:** `Mode.of(privateServerId: string, privateServerOwnerId: number, studioChoice: unknown): string` returns `"Run"` or `"Lobby"`. A `studioChoice` of `"Run"` or `"Lobby"` wins; any other value is ignored. Otherwise `"Run"` only for a reserved server (`privateServerId ~= ""` and `privateServerOwnerId == 0`).

- [ ] **Step 1: Write the failing spec**

```luau
local Mode = require("../src/ReplicatedStorage/Shared/Mode")

assert(Mode.of("", 0, nil) == "Lobby") -- public server
assert(Mode.of("abc", 0, nil) == "Run") -- reserved server
assert(Mode.of("abc", 123, nil) == "Lobby") -- VIP server
assert(Mode.of("", 0, "Run") == "Run") -- Studio switch
assert(Mode.of("abc", 0, "Lobby") == "Lobby")
assert(Mode.of("", 0, "banana") == "Lobby") -- unknown value is ignored
print("Mode ok")
```

- [ ] **Step 2:** `lune run tests/Mode.spec`. Expected: FAIL, module not found.
- [ ] **Step 3:** Implement. **Step 4:** Run: `Mode ok`. **Step 5:** Commit with this plan: `feat: add Mode`.

### Task 2: One folder per mode

**Files:**
- Move (`git mv`): the 9 services to `src/Server/ServerScriptService/Services/Run/`, the 9 controllers to `src/Client/StarterPlayerScripts/Controllers/Run/`.
- Create: `Services/Lobby/.gitkeep`, `Controllers/Lobby/.gitkeep`.
- Modify: `Main.server.luau`, `Main.client.luau`, `DEVELOPMENT.md` ("Adding code").

**Interfaces:** the ReplicatedStorage attribute `Mode`, set by the server before `Owl.Start`.

- [ ] **Step 1:** Move the files.
- [ ] **Step 2:** `Main.server.luau`: `mode = Mode.of(game.PrivateServerId, game.PrivateServerOwnerId, studioChoice)`, where `studioChoice` is `workspace:GetAttribute("StudioMode")` only when `RunService:IsStudio()`, else `nil`. Set the `Mode` attribute, then `Owl.AddServices(script.Parent.Services:FindFirstChild(mode))`.
- [ ] **Step 3:** `Main.client.luau`: wait on `GetAttributeChangedSignal("Mode")` while the attribute is `nil`, then `Owl.AddControllers(script.Parent.Controllers:FindFirstChild(mode))`.
- [ ] **Step 4:** DEVELOPMENT.md "Adding code": services and controllers go in the `Run` or `Lobby` folder; each Main loads only the folder of the server's mode; in Studio, Play starts the lobby, and the Workspace attribute `StudioMode = "Run"` starts a run.
- [ ] **Step 5:** All specs, `selene src`, `stylua src`, `rojo build default.project.json -o` into a temp folder. Expected: no errors. Commit: `feat: load services and controllers by server mode`.

### Task 3: PartyPads

**Files:** Create `src/ReplicatedStorage/Shared/PartyPads.luau`; test `tests/PartyPads.spec.luau`.

**Interfaces:**
- `PartyPads.step(members: { number }, standing: { number }, capacity: number): { number }`: the old members still standing, in their old order, then newcomers while there is room.
- `PartyPads.inside(x: number, z: number, cx: number, cz: number, half: number): boolean`: inside the square, edge included.

- [ ] **Step 1: Write the failing spec**

```luau
local PartyPads = require("../src/ReplicatedStorage/Shared/PartyPads")

local function same(a, b)
	if #a ~= #b then
		return false
	end
	for i, v in a do
		if b[i] ~= v then
			return false
		end
	end
	return true
end

local m = PartyPads.step({}, { 11 }, 3)
assert(same(m, { 11 })) -- first on the pad is the host
m = PartyPads.step(m, { 22, 11 }, 3) -- arrival order wins over the order they are listed in
assert(same(m, { 11, 22 }))
m = PartyPads.step(m, { 44, 33, 22, 11 }, 3)
assert(#m == 3 and m[1] == 11 and m[2] == 22) -- full: one of the new two waits
local third = m[3]
local waiting = if third == 44 then 33 else 44
m = PartyPads.step(m, { waiting, third, 22 }, 3) -- the host stepped off
assert(same(m, { 22, third, waiting }))
assert(same(PartyPads.step(m, {}, 3), {}))

assert(PartyPads.inside(6, -6, 0, 0, 6) and not PartyPads.inside(6.1, 0, 0, 0, 6))
print("PartyPads ok")
```

- [ ] **Step 2:** `lune run tests/PartyPads.spec`. Expected: FAIL. **Step 3:** Implement. **Step 4:** `PartyPads ok`. **Step 5:** Commit: `feat: add PartyPads`.

### Task 4: LobbyService

**Files:** Create `src/Server/ServerScriptService/Services/Lobby/LobbyService.luau`; modify `Config.luau`.

**Interfaces:**
- `Config.Lobby = { Capacity = 3, PadHalf = 6, TickSeconds = 0.25, PadColor = Color3.fromRGB(80, 120, 220), Pads = { Vector3.new(-20, 0, -28), Vector3.new(0, 0, -28), Vector3.new(20, 0, -28) } }`. The place's SpawnLocation is at the origin.
- `LobbyService.Client.IsHost`: Property, per player.
- `LobbyService.Client:Start(plr): boolean`: true only for the host of a pad.

- [ ] **Step 1:** In `OwlStart`, create one flat, anchored, non-colliding Part per pad with a BillboardGui label.
- [ ] **Step 2:** Every `TickSeconds`: for each pad, list the `UserId` of players whose living character is `inside` it, `PartyPads.step` the member list, write `"{n}/3"` on the label, and `SetFor` `IsHost` when a player's value changes. A player who left is simply no longer listed.
- [ ] **Step 3:** `Start`: find the pad where the caller is `members[1]`; print `[LobbyService] start pad=N members=...` and return true, else false. Middleware: `RateLimiter.perPlayer(2, 1, "LobbyService")` only, since there are no arguments to type check (MISTAKE.md 9).
- [ ] **Step 4:** `selene src`, `stylua src`, `rojo build`. Commit: `feat: add party pads to the lobby`.

### Task 5: LobbyController

**Files:** Create `src/Client/StarterPlayerScripts/Controllers/Lobby/LobbyController.luau`.

- [ ] **Step 1:** In `OwlStart` (MISTAKE.md 3), a ScreenGui with a `Start` button at the bottom centre, hidden. `IsHost:Observe` sets its visibility. `Activated` calls `Start()` and `warn`s on a rejected promise.
- [ ] **Step 2:** `selene src`, `stylua src`, `rojo build`. Commit: `feat: show the Start button to a pad host`.

### Task 6: Studio check

**Files:** Create `docs/superpowers/checks/lobby-checks.md`.

- [ ] **Step 1:** Ask the user to run `rojo serve`, reconnect, and approve: a Play, setting and then removing the Workspace attribute `StudioMode`, and later a local server with 3 players.
- [ ] **Step 2:** Check and record:

| Check | Pass |
|---|---|
| Lobby by default | Play: no `[EnemyService]` line, no enemy parts, three pads, the Roblox camera follows the avatar |
| Run unchanged | `StudioMode = "Run"`: `enemies=60`, HP and XP bars, a death gives "Run over"; same startup warnings as before |
| Host | first on a pad sees Start, the others do not; the label counts 1/3, 2/3, 3/3 |
| Hand-over | the host steps off: the second player sees Start |
| Reset and leave | the host resets, then another host leaves the game: Start moves on and no stale button stays |
| Refused | a non-host fires the Start remote: false, no log line |
| Start | the host presses Start: one log line listing the members |

- [ ] **Step 3:** Remove `StudioMode`, add any `MISTAKE.md` entries, commit: `docs: record L1 check`.
