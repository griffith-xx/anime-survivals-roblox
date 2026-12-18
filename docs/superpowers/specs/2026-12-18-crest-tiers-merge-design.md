# Crest copies, tiers and merge: design

Status: approved by the owner and built (2026-12-18; the plan is [2026-12-18-crest-tiers-merge.md](../plans/2026-12-18-crest-tiers-merge.md)). Builds on [the crest system design](2026-12-10-kit-system-design.md) (it says kit, as history). Gacha boxes stay a separate project.

## Intent

The owner wants crests to be something a player collects: many crests, each in four tiers (Basic, Gold, Rainbow, Secret), and spare copies are not wasted: **100 copies of a crest at one tier merge into 1 copy of the same crest at the next tier** (owner, 2026-12-18). A higher tier gives a bigger bonus. The Crests window becomes an icon grid with a glowing edge per tier and an `xN` count on each tile, like the owner's reference (a backpack grid from another game).

Why: a reason to keep earning Gold and, later, to open boxes, and a long goal (a Secret crest) that free players can reach too.

## Goals

- A player owns **copies** of a crest per tier (`Gun`: Basic x37, Gold x1).
- Merge on the server: 100 copies of (crest, tier) become 1 copy of (crest, next tier). Secret is the top tier.
- Equip one (crest, tier). The run starts with that crest's weapon and items and the crest's bonus times the tier's multiplier.
- Crests are bought with Gold **more than once**, so copies exist before gacha does.
- The Crests window is a grid of tiles (icon, tier glow, `xN`), with a side card for the selected tile: name, tier, weapon, items, bonus, and the buttons Equip, Buy and Merge.
- Old saves keep working with no wipe.

## Non-goals

- Gacha boxes and their odds. Nothing here gives copies except buying.
- A merge that rolls a random result, merging different crests together, selling or trading crests.
- Tabs and a search box in the window (2 crests now; add them when there are about 20).
- A merge animation or sound (a plain refresh now).
- Items or weapon changing with tier. Only the bonus scales.

## Anti-goals (a failure even if it technically works)

- The client decides copies, a merge or what is equipped.
- A merge that takes the copies and fails to give the new one, or the other way round (it must be one step with no yield).
- An old save loses a crest, or a player ends with nothing equipped.
- Robux gets a better tier or better odds than free play (GAME_DESIGN, Gacha).

## Approaches considered

- **A. One crest per tier.** Merging 100 of any same-tier crest lets the player choose a crest of the next tier. Matches today's rows (the parked Gale Crest is a Gold row), but needs an authored crest for every tier and every weapon.
- **B. One crest, four tiers (chosen by the owner).** A crest is one row; its tier is a multiplier on its bonus. Merging 100 `Gun` Basic gives `Gun` Gold. One row is enough for all four tiers, so a new crest costs one row, not four.
- C. Merge into a random crest. Dropped: it needs the odds shown (Roblox's paid random item policy) and feels bad.

## Design

**Config.** `Config.Crests` rows lose `Tier` (every row is the Basic version). New `Config.CrestTiers`:

```lua
Config.CrestTiers = {
	Order = { "Basic", "Gold", "Rainbow", "Secret" },
	Mult = { Basic = 1, Gold = 2, Rainbow = 3, Secret = 5 }, -- proposals
	MergeCost = 100, -- copies of one tier for one of the next (the owner's number; tune it)
}
```

`Config.Tiers` is replaced by `Config.CrestTiers.Order` (it is used only by `Crest.validate`). The parked Storm and Gale rows lose their `Tier` too, Gale's old Gold bonus becomes a note in its comment.

**Saved data.** The key `Crests` stays: `Crests[id]` is `{ [tier]: count }`. A value of `true` (old saves) reads as `{ Basic = 1 }`; it is rewritten as a table the first time the crest is changed, never in bulk. A free crest always counts as at least 1 Basic copy (as `Crest.owns` does today). New key `EquippedTier` (default `"Basic"`) beside `Equipped`. If the equipped (crest, tier) has no copy, the run falls back to that crest at Basic, then to the first free crest (`Crest.resolveEquipped`).

**Rules (`Shared/Crest.luau`, pure, spec in `tests/Crest.spec`).** `copies(owned, id, tier, crests)`, `buy` (now allowed while owned; it still checks price, Gold and the unlocked weapon; adds 1 Basic copy), `merge(owned, id, tier, config)` returns the new table or nil (not owned, top tier, fewer copies than `MergeCost`), `bonusAt(bonus, tier)` multiplies each stat by the tier's `Mult`, and `validate` checks `CrestTiers` (all tiers have a `Mult`, `MergeCost` is a whole number of 2 or more).

**Server (`PlayerDataService`).** `BuyCrest` adds a copy. New `MergeCrest(crestId, tier)` (lobby only, type-checked, rate-limited by the Service's existing middleware): one step that removes `MergeCost` copies, adds 1 copy of the next tier and, when the merge used up the equipped copies, equips the new one. `Equip(crestId, tier)` takes the tier. A new Property `Copies` (id -> tier -> count) replaces `Owned` for the window. `LoadoutService` builds the loadout with `Crest.bonusAt`.

**Window (`CrestController`).** The same `BannerWindow` frame as the other lobby windows. Left, a `UIGridLayout` of tiles in `KitUI` style: dark navy rounded box, the crest icon, a glowing `UIStroke` in the tier colour (Basic white, Gold gold, Rainbow a rainbow `UIGradient`, Secret violet), `xN` top right, a small mark on the equipped one. One tile per owned (crest, tier); a crest for sale with no copy shows one dimmed Basic tile with its price. A crest whose weapon is not unlocked shows `LOCKED` and the mission that gives the weapon. Right, the card of the selected tile with Equip or EQUIPPED, Buy (price) and Merge (`37 / 100`, off until enough, hidden at Secret). The client only shows state and sends intent.

**Studio only.** `StudioGrant` also takes `StudioGrantCopies` (default 1): that many Basic copies, so a merge can be tried without gacha.

## Touches

`Config/Crests.luau`, `Config/init.luau`, `Shared/Crest.luau`, `tests/Crest.spec.luau`, `PlayerDataService`, `LoadoutService`, `CrestController`, `scripts/make_game_sheets.py` (the sheet shows tiers), and after it works GAME_DESIGN.md (Crests) and DEVELOPMENT.md (Crests, `StudioGrant`).

## Decisions

Owner's: crests have copies and four tiers; 100 copies merge into the next tier; the merged crest is the same crest at a higher tier (B); the window is an icon grid like the reference.

My calls (change any):
- **Buying again with Gold** is how copies exist before gacha. The price stays 500 a copy, so one Gun Gold costs 50,000 Gold. It is also a long Gold sink.
- Tier multipliers 1, 2, 3, 5; they are proposals.
- Merging is one step at a time, by a button, not automatic.
- The free Starter crest has no price, so it cannot be merged until boxes exist.
- Tabs, search and a gold banner are left out; the frame stays the lobby windows' blue.
- A crest's items and weapon do not change with tier.

## Left to the builder

Tile sizes and glow look (judge it in a capture, MISTAKE.md 29 and 33), the exact Property shape, the rate limit count (the Service has 8 Properties and a limit of 12, MISTAKE.md 26), and the spec cases.

## Check

Lune spec first (old `true` saves, repeat buy, merge succeeds and fails, top tier, equip fallback, `bonusAt`). Then, with the owner's OK, a Studio Play: `StudioGrant = Gun` with `StudioGrantCopies = 100`, merge to Gold, equip it, start a run and read the Stats panel (move speed +20%), and read the Output of a clean Play.
