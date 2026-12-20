# Mistakes: Studio playtests

Entry numbers are the same as in [MISTAKE_INDEX.md](../../MISTAKE_INDEX.md). Add a new entry here and in the index.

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
