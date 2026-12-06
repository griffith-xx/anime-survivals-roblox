# Developing AnimeSurvivals

Roblox game. Code synced with [Rojo](https://rojo.space). Framework: [OwlKnit](https://github.com/avadakedavra6/owlknit) 1.1.2 (Knit-style): Services on the server, Controllers on the client.

Game design (genre, run loop, look, targets): [GAME_DESIGN.md](GAME_DESIGN.md).

## Setup

Tool versions are pinned in `rokit.toml` (rojo, wally, lune, selene, StyLua).

```sh
rokit install   # install pinned tools
wally install   # fetch OwlKnit into Packages/
rojo serve      # then Connect from Studio's Rojo plugin
selene src      # lint
stylua src      # format
lune run tests/<name>.spec   # run one Shared spec (see Testing)
```

The user runs `rojo serve` themselves. Claude never starts it.

## Layout

DataModel mapping lives in `default.project.json`.

```
src/
  Server/
    ServerScriptService/
    ServerStorage/
  Client/
    StarterGui/
    StarterPlayerScripts/
    StarterCharacterScripts/
  ReplicatedStorage/
    Shared/                code used by both sides
    Assets/                models, animations, effects, maps (Studio-added children are kept: $ignoreUnknownInstances)
  Workspace/
Packages/                  wally install output
ui/                        screen specs (*.json), theme.json, icons/
tests/                     Lune specs for pure modules in Shared
```

`ReplicatedStorage.OwlKnit` points at `Packages/_Index/avadakedavra6_owlknit@1.1.2/owlknit/src`. When the version in `wally.toml` changes, update that path in `default.project.json` too.

## Adding code

- New Service: a ModuleScript in `src/Server/ServerScriptService/Services/`.
- New Controller: a ModuleScript in `src/Client/StarterPlayerScripts/Controllers/`.
- Both Mains load those folders automatically; no registration step.
- Patterns for Services, Controllers, Signals, Properties, Middleware, OwlData: `.claude/skills/owlknit/SKILL.md`.
- Player data: OwlData with `Backend = "ProfileStore"`.

### Luau

- Use `--!strict` only in files that are pure Luau and do not use OwlKnit. OwlKnit ships no type declarations, so strict mode does not work in files that require it.

### Testing

Test through Roblox Studio MCP or a Luau script.

- Pure modules in `Shared` (rules, stats, math) have a Lune spec in `tests/<Name>.spec.luau`, written with `assert`. Run it with `lune run tests/<Name>.spec`. Add or update the spec when such a module's rules change.
- Reading logs through MCP (`get_console_output`) is allowed without asking.
- Ask the user first, saying which one is needed, before adding or changing anything in Studio through MCP, and before starting a playtest with Play.

#### Driving a playtest through MCP

- Press real input first: `user_mouse_input` and `user_keyboard_input` (Client) work.
- When timing matters, send the whole sequence with its waits in one call: separate calls are seconds apart.
- `execute_luau` cannot get a Service or Controller (`Owl.GetService` says it does not exist). It can require pure modules in `Shared`.
- For what input cannot reach, call the remotes from a Client script: `ReplicatedStorage.OwlKnit.Comm.<Service>`, folders `Owl_RF` (Client methods), `Owl_RE` (Signals) and `Owl_RP` (Properties). Each remote is named by `OwlShared.HashName` of the method or signal name.
- `screen_capture` shows ScreenGuis and particles but not BillboardGuis. Check those by their properties, or the user looks.
- A playtest reads and writes the user's real saved data.

### Input

Bind input through named actions, never hard-coded keys inside gameplay logic, so controller and mobile support can be added later without rewriting gameplay code. Use OwlAction (see the OwlKnit docs).

## Skills

Use all available skills as normal.

When a skill conflicts with this file (OwlKnit instead of plain Knit or RemoteEvents, scripts only in `src/`), this file wins.

## Security

The server is authoritative: never trust the client. For every Client-callable method and Signal:

- Validate argument types and ranges on the server. Use OwlKnit's type-checker middleware (`.claude/skills/owlknit/docs/security/type-checker.md`).
- Rate-limit with OwlKnit's rate-limiter middleware (`.claude/skills/owlknit/docs/security/rate-limiter.md`).
- Check ownership, cooldowns, distance and state on the server before acting. Damage, rewards, currency and stats are computed on the server only.
- Never let the client send results (damage dealt, items earned, positions to teleport to); it sends intent only.

## Git

- `main`: default branch. Claude merges `develop` into `main` and pushes `main` only when the user asks for it.
- Merge without switching branches: `git fetch . develop:main` (fast-forward only), then `git push origin main`. Never check out another branch while `rojo serve` is running: scripts can go missing in Studio until Rojo is restarted and reconnected.
- `develop`: integration branch. The main folder always stays checked out on `develop`; never check out another branch there.
- Work happens in a git worktree, one per task or plan, on its own branch cut from `develop`: `git worktree add ../anime-survivals-roblox-<name> -b feature/<name> develop`. All commits happen in the worktree. `Packages/` is git-ignored, so run `wally install` in a new worktree. To playtest a worktree the user runs `rojo serve` from that folder; Claude never starts it.
- Claude merges `feature/<name>` into `develop` (`git merge feature/<name>`, run in the main folder) only when the user asks for it, then removes the worktree with `git worktree remove ../anime-survivals-roblox-<name>`.
- Claude writes the commit messages.
- Before every commit, run `selene src` and `stylua src`.
