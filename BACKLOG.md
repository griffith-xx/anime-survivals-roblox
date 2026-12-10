# Backlog

Known issues and small jobs that are not urgent. Each has a reason it can wait. Move an entry to [MISTAKE.md](MISTAKE.md) once it is fixed and has taught something, or delete it.

## Chest panel shows the wrong evolution line when two recipes give the same weapon

- **Priority:** low. Nothing triggers it today: `Config.Evolutions` has one recipe (Blue + Red → Purple). It starts to matter when a second recipe has the same `To`.
- **What happens:** `ChestController` (the `Opened` handler) loops over `Config.Evolutions` and writes a line for every recipe whose `To` equals the evolved weapon, so two recipes with the same `To` give two lines, and the line may name a recipe that was not the one used.
- **Why:** the server sends only the evolved weapon's id as the last argument of `ChestService.Opened`; `Evolution.ready` picks the first ready recipe, which the client cannot know.
- **Fix when it matters:** `ChestService._openChest` sends the index of the recipe it applied in place of (or beside) the weapon id, and `ChestController` shows only that recipe. Three files (`ChestService`, `ChestController`, the `Opened` signal's argument list). Check it with a playtest, or with a spec of `Evolution.ready` choosing the first recipe when two are ready.
- **Found by:** the architecture review of the weapon and item config, 2026-12-10.
