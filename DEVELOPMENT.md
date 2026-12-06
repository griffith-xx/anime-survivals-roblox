# Developing AnimeSurvivals

Roblox game. Code synced with [Rojo](https://rojo.space). Framework: [OwlKnit](https://github.com/avadakedavra6/owlknit) 1.1.2 (Knit-style): Services on the server, Controllers on the client.

## Overview

- Game genre: action roguelite / roguelike.
- Target: 1-3 player co-op on PC first. Mobile and controller support come later.
- Player data: OwlData with `Backend = "ProfileStore"`.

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
ui/                        screen specs (*.json), theme.json, icons/ (see UI)
tests/                     Lune specs for pure modules in Shared
```

`ReplicatedStorage.OwlKnit` points at `Packages/_Index/avadakedavra6_owlknit@1.1.2/owlknit/src`. When the version in `wally.toml` changes, update that path in `default.project.json` too.

## Adding code

- New Service: a ModuleScript in `src/Server/ServerScriptService/Services/`.
- New Controller: a ModuleScript in `src/Client/StarterPlayerScripts/Controllers/`.
- Both Mains load those folders automatically; no registration step.
- Patterns for Services, Controllers, Signals, Properties, Middleware, OwlData: `.claude/skills/owlknit/SKILL.md`.

### Luau

- Use `--!strict` only in files that are pure Luau and do not use OwlKnit. OwlKnit ships no type declarations, so strict mode does not work in files that require it.

### Testing

Test through Roblox Studio MCP or a Luau script.

- Pure modules in `Shared` (rules, stats, math) have a Lune spec in `tests/<Name>.spec.luau`, written with `assert`. Run it with `lune run tests/<Name>.spec`. Add or update the spec when such a module's rules change.
- Reading logs through MCP (`get_console_output`) is allowed without asking.
- Ask the user first, saying which one is needed, before adding or changing anything in Studio through MCP, and before starting a playtest with Play.

#### Driving a playtest through MCP

- Press real input first: `user_mouse_input` and `user_keyboard_input` (Client) work. Attacks are `MouseButton1` / `ButtonR2` and `MouseButton2` / `ButtonL2`, dash is `Space`, finisher is `LeftShift`.
- When timing matters, send the whole sequence with its waits in one call: separate calls are seconds apart. `user_keyboard_input` alone can attack (`ButtonR2`, `ButtonL2`) and dash.
- `execute_luau` cannot get a Service or Controller (`Owl.GetService` says it does not exist). It can require pure modules in `Shared`.
- For what input cannot reach, call the remotes from a Client script: `ReplicatedStorage.OwlKnit.Comm.<Service>`, folders `Owl_RF` (Client methods), `Owl_RE` (Signals) and `Owl_RP` (Properties). Each remote is named by `OwlShared.HashName` of the method or signal name.
- `screen_capture` shows ScreenGuis and particles but not BillboardGuis. Check those by their properties, or the user looks.
- To look from anywhere in a playtest, set the camera's `DebugCFrame` attribute from a Client script (`workspace.CurrentCamera:SetAttribute("DebugCFrame", cframe)`), and set it to `nil` to return. Studio only.
- A playtest reads and writes the user's real saved data.

### Input

Bind input through named actions, never hard-coded keys inside gameplay logic, so controller and mobile support can be added later without rewriting gameplay code. Use OwlAction (see the OwlKnit docs).

## Skills

Use these global skills when developing:

- Domain skills (`roblox-luau-core`, `roblox-luau-patterns`, `roblox-gui`, `roblox-input`, `roblox-camera`, `roblox-performance`, and the other `roblox-*` topic skills): guidance for code in `src/`.
- `roblox-map`: build and check rooms and maps before they go into `Assets/Maps`.
- Asset skills (`roblox-3d-model`, `roblox-animation`, `roblox-vfx`, `roblox-sfx`, `roblox-texture-gen`): make assets as files. The user places them in `ReplicatedStorage.Assets`. Any change in Studio through MCP still follows the Testing rule.
- `roblox-ui`: screens, as in the UI section.

When a skill conflicts with this file (OwlKnit instead of plain Knit or RemoteEvents, no anti-exploit work, scripts only in `src/`), this file wins.

## Git

- `main`: default branch. Claude merges `develop` into `main` and pushes `main` only when the user asks for it.
- Merge without switching branches: `git fetch . develop:main` (fast-forward only), then `git push origin main`. Never check out another branch while `rojo serve` is running: scripts can go missing in Studio until Rojo is restarted and reconnected.
- `develop`: working branch. All work and commits happen here directly, with no feature branches.
- Claude writes the commit messages.
- Before every commit, run `selene src` and `stylua src`.
