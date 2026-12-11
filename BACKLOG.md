# Backlog

Known issues and small jobs that are not urgent. Each has a reason it can wait. Move an entry to [MISTAKE.md](MISTAKE.md) once it is fixed and has taught something, or delete it.

## Chest panel shows the wrong evolution line when two recipes give the same weapon

- **Priority:** low. Nothing triggers it today: `Config.Evolutions` has one recipe (Blue + Red → Purple). It starts to matter when a second recipe has the same `To`.
- **What happens:** `ChestController` (the `Opened` handler) loops over `Config.Evolutions` and writes a line for every recipe whose `To` equals the evolved weapon, so two recipes with the same `To` give two lines, and the line may name a recipe that was not the one used.
- **Why:** the server sends only the evolved weapon's id as the last argument of `ChestService.Opened`; `Evolution.ready` picks the first ready recipe, which the client cannot know.
- **Fix when it matters:** `ChestService._openChest` sends the index of the recipe it applied in place of (or beside) the weapon id, and `ChestController` shows only that recipe. Three files (`ChestService`, `ChestController`, the `Opened` signal's argument list). Check it with a playtest, or with a spec of `Evolution.ready` choosing the first recipe when two are ready.
- **Found by:** the architecture review of the weapon and item config, 2026-12-10.

## Late-game FPS is low (about 48 in Studio): enemy drawing on the client costs most

- **Priority:** medium. Not blocking, but the goal is 150 enemies without lag, and the late game misses it on the owner's PC in Studio.
- **What happens:** with `StudioStartAt=1680` and `StudioFullLoadout=true` (clock 28:00, 150 enemies, 6 weapons and 6 items at top level), the client runs at 46 to 50 FPS (20 to 22 ms a frame), with sporadic spikes of 150 to 190 ms.
- **Measured (2026-12-12, 5 to 8 s windows, same Play):** hiding `Workspace.Enemies` took it to 60 FPS (17 ms; 60 is the Studio cap, so the real gain is unknown). Hiding `Gems`, `Map`, `Bullets`, shadows or PostEffects/Atmosphere changed nothing. Server `EnemyService` tick is about 0.2 ms, so the server is not the problem. Gems stay at 401 after the cap, no cost.
- **Scene size at that moment:** Part about 4,000, Weld 1,300, Motor6D 394, MovingPrimitives about 6,200, PerformanceStats CPU 23 ms. Client memory read 3.3 GB.
- **Not found yet:** which part of enemy drawing is heavy. Suspects: the Death model (many Motor6D), animation stepping (`Config.Enemy.AnimatedModels = 60`), parts per enemy (see MISTAKE.md entry 15). The spikes also happen with every folder hidden, so they come from elsewhere (guess: the Purple blast every 12 s, or Studio itself); the spike times were never recorded because Death ended the run during the check.
- **Next step:** A/B one thing at a time with the MicroProfiler (skill `rbx-perf-profiling`): `AnimatedModels = 0`, Death hidden, enemy count lower. Record spike times over 30 s with a Client script. Measure when nothing else (ComfyUI) uses the GPU (MISTAKE.md entry 5). Do not read 60 FPS as a result: it is the cap.
- **Found by:** the owner's question "what causes the FPS drop", 2026-12-12.
