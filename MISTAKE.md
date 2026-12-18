# Mistakes already made

Mistakes that were found and fixed, so they are not made again. Read this before writing OwlKnit code, replication code or a playtest. When you fix a mistake, add an entry: what happened, why, the fix, and the check that would have caught it.

## 1. A constant render delay behind server time made enemies step at 15 Hz

- **What happened:** The client drew enemies at `GetServerTimeNow() - 0.15` and blended the two newest samples. Every gate number passed (60 FPS, 28 KB/s, 0.1 ms tick), yet enemies moved in one 0.67-stud step every fourth frame instead of gliding.
- **Why:** Snapshots come every 1/15 s. A time that trails the clock by a constant is older than the second-newest sample for every packet phase, so the interpolator held that sample and jumped on each new packet. No constant delay fits between two samples. The clocks themselves agreed within 7 ms.
- **Fix:** `SnapshotInterpolator.renderTime` anchors the render clock to the newest packet, one tick behind it, advancing in real time and held at the newest. Spec added first.
- **How to avoid:** FPS and bandwidth do not show smoothness. Measure the on-screen speed of an enemy per frame (distance / dt). A smooth horde shows a speed close to the sim speed on nearly every frame. A stepped one shows a few fast frames among many still ones. If a design buffers only two samples, check that the render time can actually fall between them.

## 2. `Scheduler:OnRender(fn)` ran once

- **What happened:** Plan text said to run per-frame work with `Owl.Util.Scheduler:OnRender`. Without options the task is cancelled after its first run.
- **Fix:** Every per-frame call passes `{ Interval = 0 }`.
- **How to avoid:** Task functions in OwlScheduler are one-shot unless they have an `Interval`. `Every(n, fn)` and `Until(fn)` set one for you; `Add`, `NextFrame`, `OnRender` and `Defer` do not. Read `drainQueue` in `OwlScheduler.lua` when in doubt.

## 3. OwlKnit player and character hooks run before `OwlInit`

- **What happened:** `HudController:OwlOnLocalPlayerReady` read `self.PartyService`, set in `OwlInit`, and failed with "attempt to index nil". The server hooks (`OwlOnCharacterAdded`) are wired the same way.
- **Fix:** The HUD is built in `OwlStart`, which runs after every module has been initialised.
- **How to avoid:** In a hook, do not use anything `OwlInit` sets. Build UI and connect events in `OwlStart`, or create the state at module level. A render callback that reads the field later is safe.

## 4. A respawn reset a player's HP and revived the dead

- **What happened:** `OwlOnCharacterAdded` fires on every respawn and set HP to max and `alive = true`. Esc > Reset Character healed a player or brought back a downed one. A reviewer found it by reading; a live Studio run confirmed it (dead with `WalkSpeed` 0, then after Reset the bar was full and `WalkSpeed` 16).
- **Fix:** HP is per run, not per character. It is set only the first time. A respawned downed player gets `WalkSpeed` 0 again. `Humanoid.Died` counts as HP 0.
- **How to avoid:** Per-run state does not belong in a per-character hook. For every death or damage rule, test Reset Character and falling off the map.

## 5. Driving a Studio playtest through the MCP

- **Config changes from `execute_luau` do nothing.** The plugin's `require` cache is separate from the running game, so editing `Config` there does not change the game. To change a tunable for a test, edit the file, wait about 2 s for Rojo, then Play, and restore it with `git checkout -- <file>`. Never commit a test value.
- **A recorder started by a later tool call starts late.** Tool calls are seconds apart, and a 300-enemy horde killed the player before the first recorder began. Start recorders from a Client `execute_luau` script with `task.spawn`, and drive input from inside it (`Humanoid:Move`) when timing matters.
- **Reading a property default as a result.** The HP bar showed 0 both for "dead" and for "never received a value". Check that the start value is the expected one (full) before reading a later 0 as proof.
- **A character that did not move reads like a rule that held it.** A `MoveTo` driver loop stopped moving the players (cause not found) and the positions looked like a frame limit. Drive with `Humanoid:Move` from `RenderStepped`, and check that a free character moves before reading a still one as blocked.
- **A probe left connected spoils the FPS number.** A `Color` listener on every enemy part stayed connected after its check and read as 55 FPS; the same scene without it was 117, with the effects on or off. Measure FPS in its own Play with only the frame counter, and compare on and off with the same script.
- **Other GPU work on the PC halves Studio FPS.** Three 5 s windows of one Play read 108, 105 and 58 because the owner was running ComfyUI at the same time. Measure several windows.
- **`user_keyboard_input` waits at most 10 000 ms per step.** Use several steps.
- **The character spawns on a pad that is 1 stud above the ground.** Heights measured there read 1 stud high: a lean limit worked out from them was 6 degrees too steep. Walk off the `SpawnLocation` before measuring heights.
- **A pooled model can be reused while it is being measured.** Arrows read as 126 degrees off their flight direction because some had been released and fired again before the second sample; the real error was 0. Count the removals of each instance and drop the samples that were reused.
- **A teleport in a Studio test can open an older copy of the place.** In three of four teleports the destination server ran scripts from before the latest edits, by up to a few minutes (it behaves like the last save of the place, not confirmed). Save the place before testing a teleport, and read a line of the destination's script `Source` before trusting what it does.
- **Registering the MCP server in Git Bash:** `claude mcp add-json` with a JSON string failed to parse. `MSYS_NO_PATHCONV=1 claude mcp add Roblox_Studio -- cmd.exe /c '...'` works; without that variable Git Bash rewrites `/c` into a path.
- **Play can start before Rojo has applied the last edits.** A Play right after editing `PlayerDataService` ran the old Service with the new `Crest` module and failed at startup (`attempt to index nil with 'Order'`); a few seconds after stopping, Studio held the new files. Before Play, read one new symbol from the `Source` of every edited script (`execute_luau`, Edit) and wait until it is there.
- **`user_mouse_input` takes the position of `AbsolutePosition` and adds the 58 px top inset itself.** Passing `AbsolutePosition.Y + 58` (the screenshot's y) clicked 58 px too low, on the dim behind the window, which closed it, and the Merge button looked broken. Pass the centre of `AbsolutePosition + AbsoluteSize / 2` as it is, or use `instance_path` (give a button a unique name so a path finds it), and check with `UserInputService:GetMouseLocation()` plus `PlayerGui:GetGuiObjectsAtPosition` which object is under the pointer before blaming the button.

## 6. Lune specs cannot see Roblox runtime behaviour

- **What happened:** Four Lune specs passed while the interpolation and the HUD were broken in Studio.
- **How to avoid:** Pure modules get specs, but a milestone is only done after a Studio playtest that checks the behaviour the milestone claims, with numbers. Write the check in the plan's gate task, not after the code.

## 7. Separation that pushes less than the enemies walk leaves a pile

- **What happened:** The first M3 Studio run killed the player in 15 s even at a fifth of the damage: 37 enemies were within 3 studs of the player (limit 12). Every Lune spec passed, including the spec of the separation itself.
- **Why:** `EnemySim.step` moved every enemy 0.67 studs toward the player each tick, and `SpatialGrid.separate` pushed an overlapping pair apart by at most (2 - d) / 2 each. The two balance at a distance of about 0.67, so a crowd presses together. More passes or neighbours did not fix it.
- **Fix:** `SpatialGrid.separate` records how many others overlap each enemy and `EnemySim.step` skips an enemy overlapped by `Config.Enemy.CrowdLimit` or more. `tests/CrowdSim.spec` runs step and separation together for 10 s and failed first.
- **How to avoid:** Test two systems that act on the same value together (here walking and separating), not only each alone. A crowd needs a spec with the real counts (the peak count of chasers around one target) and a bound on how many end up near the target.


## 8. Pausing the run stopped the snapshots, so clients swept the whole horde

- **What happened:** The first M4 Studio run measured a 50-stud jump of enemies when a level-up pause ended, and the pause measurement itself was invalid (the tracked enemy parts were gone).
- **Why:** `EnemyService._tick` returned early while the run was paused, so no `Snapshot` was sent. After `StaleSeconds = 1` the client `sweep` removed every enemy as stale; on resume they all came back at once.
- **Fix:** While paused `_tick` skips top-up, step, rebuild and separate, but still reads targets and sends the snapshot, so the client keeps seeing the same positions.
- **How to avoid:** A pause that freezes the simulation must not freeze the replication. Check it by counting enemy parts on the client across a pause (stays 300, positions unchanged), not by following parts that may be unparented.

## 9. A service-level TypeChecker also rejected the client's property read

- **What happened:** Every Play logged `Inbound validation failed ... Expected number, got nil`, and a client never received the starting value of `LevelUpService.Choosing`. The M4 check passed because later changes of the property still arrived.
- **Why:** OwlKnit applies `Middleware.Inbound` of a service to every remote of that service. A client reads a Property by firing its remote with no arguments, so `TypeChecker.args("number")` dropped it.
- **Fix:** `TypeChecker.args("number?")`, and `Choose` refuses `nil` itself.
- **How to avoid:** In a service that has a Property or Signal beside a Client method, the type schema must also accept the empty call. Read the console of a clean Play: any warning at startup is a finding.

## 10. A shared frame limited only the player who was moving

- **What happened:** In a 3-player Studio test a player ended 67 studs from the middle of a frame that allows 50. Two others had walked the other way and the middle moved away from the first.
- **Why:** The edge check asked only "is the mover inside the frame?". The camera follows the mean, so a move by one player can push another out. A 2-player party hides this, because both ends of the pair reach the limit together.
- **Fix:** `PartyCamera.range` gives the positions where nobody, mover or others, ends up outside. `tests/PartyCamera.spec` walks three players for 20000 steps and checks everyone each step.
- **How to avoid:** For a rule about the whole party, test the rule on every member after each move, with at least 3 players.

## 11. OwlKnit does not start when a player is already in the server

- **What happened:** The first L2 Studio Play had no pads and no HUD. The server log showed `OwlServer:195: attempt to call a nil value`.
- **Why:** `setupPlrTokens` in OwlKnit 1.1.2 calls `owl._GetPlrToken`, which the package never defines. The line runs only for players who are in the server when `Owl.Start` is called. L2 made a Studio server wait for the first player before starting, so it always ran. The plan had checked that the player hooks handle such players, not the rest of `Start`.
- **Fix:** `Main.server.luau` sets `Owl._GetPlrToken = Owl.GetPlrToken` before `Owl.Start`.
- **How to avoid:** Anything that delays `Owl.Start` changes what the framework meets. Press Play and read the server console right after such a change, before building the next task on it.

## 12. Studio's default Baseplate stayed under the repo's Ground

- **What happened:** `Workspace` held both the Studio default `Baseplate` and `Ground` from `src/Workspace`, with both top faces at y = 0, so the two surfaces overlapped.
- **Why:** `Workspace` has `$ignoreUnknownInstances`, so Rojo adds `Ground` and keeps whatever the place already holds. The Baseplate is not in the repo, so no diff or search of `src/` shows it.
- **Fix:** Removed `Workspace.Baseplate` in Studio. The place has to be saved for the removal to last.
- **How to avoid:** Before changing map geometry, list the children of `Workspace` in Studio, not only the files in `src/Workspace`.

## 13. A Neon part looked much paler than its Color

- **What happened:** The XP orbs were set to `(40, 130, 255)` for a blue orb and read as cyan in the game.
- **Why:** `Neon` brightens and blooms the colour, so the value in `Config` is not what is seen.
- **Fix:** `Config.Gem.Color = (0, 80, 255)`, picked from three orbs side by side under the game camera.
- **How to avoid:** Judge a Neon colour on screen from the game camera, not from its numbers. Compare a few values next to each other in one capture.

## 14. A pulled orb vanished before it reached the player

- **What happened:** Collected XP orbs disappeared about a quarter of the way short of the player, more at a low frame rate.
- **Why:** The orb was destroyed on the frame its time ran out, so the frame at the target was never drawn. An easing that accelerates covers much of the distance in that last frame. The Studio gate recorded the last distance (1.6 of 8.6 studs) and it was accepted as arrival.
- **Fix:** `GemController` draws the frame at progress 1 and destroys the orb on the next one.
- **How to avoid:** For something that must arrive, check that the last drawn distance to the target is close to 0, not only that it shrank.

## 15. Part-built enemy models halved the frame rate with a full horde

- **What happened:** Chasers drawn with `ModelBuild` (53 to 69 boxes each) and all animated gave 31 FPS with 300 enemies on a desktop that drew the old blocks far above 60.
- **Why:** 21,000 parts, plus a `ModelAnimator:Step` for every enemy every frame. With animation off it still gave only 51 FPS, so both mattered.
- **Fix:** `BoxPick` builds the biggest `Config.Enemy.ModelBoxes` boxes (at least one per bone), and only the `Config.Enemy.AnimatedModels` models nearest a player are stepped. 300 enemies: 67 FPS.
- **How to avoid:** Before using a new enemy model, count its parts times the peak enemy count, and measure FPS at that count.

## 16. A re-saved boss model lost its PrimaryPart and the client errored every frame

- **What happened:** After `GoblinKing.rbxm` was saved over while `rojo serve` ran, the boss spawn raised `table index is nil` in `EnemyRenderController` every frame and cloned a new boss each time.
- **Why:** The file had `PrimaryPart = RootPart`, but the instance in Studio had none (a reference lost in the live sync, inferred). The code used `model.PrimaryPart` as a table key without checking it.
- **Fix:** `buildBoss` sets `PrimaryPart` to `RootPart` itself.
- **How to avoid:** Do not rely on a reference property of a synced `.rbxm`; find the instance by name. After replacing a model file, play it and read the client console before judging how it looks.

## 17. The imported boss came out dark

- **What happened:** Goblin King was drawn much darker than its Blender render: green pixels on screen had a median of (39, 99, 39).
- **Why:** glTF stores vertex colours as linear values and the Importer keeps the numbers as they are, which Roblox reads as sRGB. The file held (31, 92, 5) for a green meant to show as (98, 162, 38).
- **Fix:** `lihfolk-stud-voxel/scripts/glb_srgb.py` (in the model generator folder `D:\CLAUDE\lihfolk-stud-voxel`) converts the colours before the import. Median on screen after: (91, 156, 58).
- **How to avoid:** Run the script on every rigged `.glb` before Import 3D. Compare an imported model with its render in game before accepting it.

## 18. Clip scale did not know the model had been scaled

- **What happened:** The first shooter model has scale keys in its clips (the arrow is hidden while it walks). `ModelAnimator` rewrites part sizes and offsets from the `Base*` attributes when a scale changes, so a model drawn at 0.5 would have grown back to full size. Found by reading, before it ran.
- **Why:** `Model:ScaleTo` does not change attributes. No earlier model had scale keys, so that path had never run on a scaled model.
- **Fix:** `ModelAnimator` multiplies by `model:GetScale()`.
- **How to avoid:** A model that uses something no other model uses (scale keys, a second clip) runs code that has never run. Check its drawn size in Studio against its data size.

## 19. A command waited for input that never came

- **What happened:** Twice a Bash command hung until the timeout: once `cat > file` with nothing to read, once `python - <<'EOF' < /dev/null`, which started an interactive Python prompt.
- **Why:** The last redirect of stdin wins, so `< /dev/null` replaced the heredoc.
- **Fix:** The task was stopped and the script written to a file with the Write tool.
- **How to avoid:** Redirect `< /dev/null` only on a command that has no heredoc or pipe. Write a script to a file first, then run the file.

## 20. The "Level up" title sat under the offers

- **What happened:** The level-up panel showed the three offers first and the title below them. It had been like that since the panel was built.
- **Why:** A `UIListLayout` made with `Instance.new` sorts by `Name`, so `LayoutOrder` was ignored and `TextButton` came before `TextLabel`.
- **Fix:** `layout.SortOrder = Enum.SortOrder.LayoutOrder`.
- **How to avoid:** Set `SortOrder` on every list layout built in code, and look at a new screen once before calling it done.

## 21. The katana's slash was shorter than what it hit

- **What happened:** At about 60 FPS up to 25 degrees of the arc had no slash at the start of a cut. At the level 5 reach a falling cut put the trail's tip under the ground for half of its frames, leaving 7 of 14.5 studs visible.
- **Why:** The `Trail` starts where it is switched on, and the first frame of a cut was drawn a frame into the sweep, which is fastest at its start. The leaning plane had no limit for the reach.
- **Fix:** The first frame of a cut is drawn at its very start, and `SwingPose.tilt` limits the lean by the height above the ground and the reach.
- **How to avoid:** For a trail or other effect that stands for a hit area, measure what is drawn against the area at about 60 FPS and at the biggest level, not only the first one.

## 22. Red particles with LightEmission 1 looked orange over the green ground

- **What happened:** Red's bolt was set to red colours, (255, 220, 200) fading to (255, 50, 40), and still came out orange to cream in the game. Making the colours redder, (255, 90, 90) to (255, 0, 0), changed nothing the owner could see.
- **Why:** `ParticleEmitter.LightEmission = 1` adds the particle's colour to what is behind it. Red added to the green ground (red plus green) is yellow, so the colour on screen depends on the ground and not only on the value in `Config`. Blue suffered too: its core came out white. The first fix only changed the numbers, so it looked at the wrong cause.
- **Fix:** `LightEmission` is now a setting of each effect (`Config.PulseFx`, `Config.BoltFx`), 1 for Blue and 0.3 for Red. It was picked from a row of orbs with 0.15, 0.3 and 0.6 placed side by side in the lobby (0.15 and 0.3 read as red, 0.6 as salmon).
- **How to avoid:** Judge the colour of an additive effect on the real ground, in the game camera, not from its RGB. Place the variants side by side in the Workspace in Edit mode (the emitters draw there), set the Studio camera with `workspace.CurrentCamera.CFrame` and compare in one capture. When a colour looks wrong, test `LightEmission` first, then the RGB. See also entry 13 (Neon colours).

## 23. A scripted text replace changed nothing and the run still started before the data loaded

- **What happened:** Making a run wait for the player's data, a Python `str.replace` on `RunDirectorService._tryStart` matched nothing (the code had two tabs of indent, the pattern three) and raised no error. The comment next to it did change, so the diff looked done. `selene`, `stylua` and every Lune spec passed.
- **Why:** `str.replace` returns the string unchanged when the pattern is missing. The first Studio Play showed it: `[RunDirectorService] run started` was printed before `[LoadoutService] loadout`.
- **Fix:** The Edit tool, which fails when its text is not found. The next Play printed the loadout first.
- **How to avoid:** Edit source with the Edit tool, or assert that the old text is in the file before replacing it. Check the order of the log lines when a change is about "A before B"; lint and specs cannot see it.

## 24. The new map's floor could not be stood on

- **What happened:** The first Studio Play of the forest map dropped the character through the floor to y = -404 within seconds. `MapService` built the map, the log was clean, and every Lune spec passed.
- **Why:** The helper that makes every box of the map set `CanCollide = false` (right for trees, which block no one) and the floor and outside plate went through the same helper. The plan said "no part is solid", and the first check printed `collide 0` and read it as a pass.
- **Fix:** After they are built, `Floor` and `Outside` are set `CanCollide = true` and `CanQuery = true`.
- **How to avoid:** A check that confirms "nothing collides" must name the parts that have to. Before reading a result as a pass, ask what a wrong answer would look like: here the character's Y after a few seconds, which should be about 3, not minus 404.

## 25. Enemies were pushed out through the nearest wall, so they piled on one or two sides

- **What happened:** In a run, enemies appeared in heaps along one edge or two, and a 60-enemy start plus 30 per tick refilled kills in bursts. A simulation of the old rule with the player in the middle put 191 of 200 enemies on the north and south edges (3 east, 6 west); with the player near a corner, all of them on two edges, 21 exactly on the clamp line.
- **Why:** `Arena.spawnOutside` took a point on a ring around the player and pushed it out through the nearest wall, so the ring was squashed onto that wall. A point already outside was clamped to the deepest row, which stacks them on one line.
- **Fix:** `Arena.edgeSpawn` picks a uniform spot round the whole edge (spec in `tests/Arena.spec`), `EnemyService:_spawnAt` retries up to 8 spots to keep `Config.Enemy.SpawnMinDistance` from the player, and `Config.Timeline.SpawnPerTick` is 4. The same simulation now gives about 25% of 200 on each of E/W and 30% on each of S/N, wherever the player stands, none closer than 20 studs.
- **How to avoid:** Test a placement rule by counting where 200 of them land for several player positions, not by checking one point. Any rule that moves a point to the nearest border or clamps it concentrates points there.

## 26. A new Property hit the Service's rate limit

- **What happened:** A lobby Play logged `hit rate limit on "PlayerDataService" - 4/4 in 1.0s`. The Service went from 3 Properties to 5 and its limit stayed at 4 requests a second.
- **Why:** A client reads every Property by sending its remote once, and a Service's `Middleware.Inbound` applies to those reads too (see 9). The read over the limit is dropped, so that value can stay at its default.
- **Fix:** `RateLimiter.perPlayer(12, 1)`.
- **How to avoid:** When a Property is added to a Service with a rate limit, count its Properties against the limit and read the console of a clean Play.

## 27. A Studio test attribute applied one Play late

- **What happened:** `StudioUpgradeLevel` was written to the profile in `Data.Load(...):andThen`, but `LoadoutService` had already made the loadout from the old levels. The first Play ran without the upgrades.
- **Why:** OwlData calls the `OwlOnProfileLoaded` hooks before the load promise resolves.
- **Fix:** The override runs on the `Data.ProfileLoaded` signal, which fires before the hooks.
- **How to avoid:** To change a profile before Services read it, use `Data.ProfileLoaded`, not the promise. Check a new test attribute on its first Play, with a value that differs from the saved one.

## 28. Lights that were fine one at a time washed the floor out together

- **What happened:** Each Gold coin had a `PointLight`. Once coins circled the player, a dozen of them met at one point and the floor around turned pale yellow, right after the light had been turned down for the same complaint.
- **Why:** The light values were judged with the coins spread out. Lights add up where their ranges overlap.
- **Fix:** A coin's light goes off while it circles.
- **How to avoid:** Judge a light, a glow or an additive effect with the most copies it can have at the same spot, not one at a time (`/coindemo 30`).

## 29. A list row's icon covered the name

- **What happened:** In the Weapons window the icons lay over the weapon names and the "Unlocked" line.
- **Why:** `K.row` sized the icon from the row's height (82% of it) but started the text at 16% of the row's width. A tall row, or a narrow screen, makes the icon wider than that gap.
- **Fix:** The icon's width is a part of the row (13%); `ScaleType = Fit` keeps the picture's shape.
- **How to avoid:** Do not size one element from the height and place its neighbour by the width. Look at every new window in a capture before calling it done; lint and specs cannot see overlap.

## 30. A count-up on the end screen stopped part of the way

- **What happened:** The end screen showed `+2` or `+3` Gold when the HUD and the server log said `4`. A capture with sample data (1584) looked right.
- **Why:** The number was a `NumberValue` with a tween and a `Changed` listener, and nothing held them after `Show` returned. The likely cause is that they were collected before the tween ended (inferred: the server value and its arrival order on the client were correct, checked with prints).
- **Fix:** A thread counts the number up and ends on the exact value.
- **How to avoid:** For a value that must end right, do not leave a tween on an unparented instance that nothing holds. Test a count-up with real data and read the label after it ends, then compare it with the source. `K.money` in `KitUI` used the same pattern; it counts with a thread too now (2026-12-15), not tested in Studio yet.

## 31. An uploaded icon read as a swastika and the account was warned

- **What happened:** The Gale Ring icon, a pinwheel of four arms each bent the same way, was uploaded as `WindChakram_icon`. Roblox moderation read it as a discriminatory symbol within minutes and warned the owner's account.
- **Why:** The picture was checked for its outline and transparency only, not for what its shape could be read as.
- **Fix:** The id is not used anywhere and is marked in `scripts/ASSETS.md`. The owner makes a new model and icon.
- **How to avoid:** Before any upload, look at the silhouette alone and ask what else it looks like. Never upload four arms bent in rotation around a centre, in any colour or angle. The same applies to a model or mesh that spins in game. When in doubt, show the picture to the owner and name the worry before uploading.

## 32. New enemy models lost their limbs to the box limit

- **What happened:** The Farm carrot looked like a pumpkin with a stick floating beside it, and the cabbage had no legs.
- **Why:** Chasers are built from their `Config.Enemy.ModelBoxes` (20) biggest boxes, one per bone at least. The carrot has 95 boxes, so its leaves, arms and most of its rake went. The models were wired in after checking their data and lint only.
- **Fix:** A map can set `Enemies.ModelBoxes` (both maps: 50).
- **How to avoid:** Look at a new enemy model in game as the game builds it, next to the full one, before calling it wired.

## 33. A bad constructor argument in a window stopped a whole controller and its chat command

- **What happened:** After the chest screen's title was redrawn, `/chestdemo 2` showed nothing, and a real chest would not have shown its screen either. The Studio test of the earlier version had passed, and `selene` and `stylua` passed on the new one.
- **Why:** The title's side lines were given `NumberSequence.new({ 1, 0 })`. `NumberSequence.new` takes a number, two numbers or a list of `NumberSequenceKeypoint`, not a list of numbers, so it raised when `ChestWindow` was built. `ChestDemoController` and `ChestController` both build it in `OwlStart`, so the error stopped that controller before `/chestdemo` was registered. Lint cannot see a wrong argument to a Roblox constructor.
- **Fix:** `NumberSequence.new(1, 0)` and `NumberSequence.new(0, 1)`.
- **How to avoid:** Do not hand over a UI change as done without running its code once: Play and open the screen, then read the Output. A window that is built in `OwlStart` can take its whole controller down, so a silent command or a missing screen after a UI edit means look at the Output first. Check the argument types of Roblox constructors (`NumberSequence`, `ColorSequence`, `UDim2`) when they are written.
