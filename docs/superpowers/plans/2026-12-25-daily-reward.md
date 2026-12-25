# Daily Reward Implementation Plan

**Goal:** A 7 day reward calendar, claimed once a UTC day in the lobby.

**Architecture:** Pure rules in `Shared/Daily`, rows in `Config/Daily`, the claim in `PlayerDataService` (it already owns Gold and chests), a lobby controller with a `BannerWindow`.

**Spec:** [daily reward and monetization](../specs/2026-12-25-daily-reward-monetization-design.md). Revive and the VIP pass get their own plan.

## Global Constraints

- Rewards, day 1 to 7: 1 Common Chest, 100, 150, 200, 250, 300 Gold, 1 Rare Chest.
- One claim a UTC day, decided by the server. A missed day does not reset the calendar.
- Saved as `Daily.Day` and `Daily.Claims`.
- Lobby only. Gold is not multiplied.

## Review Focus

- Two claims sent at once give one reward (nothing yields between the check and the write).
- A claim before the data has loaded, or in a run, changes nothing.
- A saved profile with no `Daily` key can claim day 1.
- After day 7 is claimed the window shows all seven as taken, not none.
- A client clock that is wrong cannot claim early.

---

### Task 1: Rules and rows

**Files:** Create `src/ReplicatedStorage/Shared/Daily.luau`, `src/ReplicatedStorage/Shared/Config/Daily.luau`, `tests/Daily.spec.luau`. Modify `Config/init.luau` (require, validate).

**Produces:** `Daily.day(unix): number`, `Daily.ready(saved, today): boolean`, `Daily.claim(saved, today, rows): (row?, saved?)`, `Daily.taken(claims, ready, count): number`, `Daily.validate(rows, chests)`; a row is `{ Gold = n }` or `{ Chest = id }`.

- [ ] Write `tests/Daily.spec.luau`, run `lune run tests/Daily.spec`, see it fail.
- [ ] Write the module and the rows, add them to `Config`, see it pass.

### Task 2: Server

**Files:** Modify `Services/Common/PlayerDataService.luau`.

**Produces:** Property `Daily` (`{ Day, Claims }`, `{}` until loaded), Client method `ClaimDaily(): boolean`.

- [ ] Add the schema key, the Property, the publish line and the method; raise the rate limit for the new Property (MISTAKE 26).

### Task 3: Window and docs

**Files:** Create `Controllers/Lobby/DailyController.luau`. Modify `docs/UI_DESIGN.md`, `GAME_DESIGN.md`.

- [ ] Window with seven cards and a CLAIM button; it opens once a join when a claim waits; a `Daily` tile under the block of six with a red dot.
- [ ] `selene src`, `stylua src`, all specs.
- [ ] Studio check (needs the owner's OK): claim, rejoin, window on a phone size.
