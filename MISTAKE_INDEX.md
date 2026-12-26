# Mistake index

Mistakes already made and fixed. Full entries (what happened, why, fix, how to avoid) are in [docs/mistakes/](docs/mistakes/), grouped by topic. Read only the group file for the topic you are about to work on.

**Adding an entry:** when a mistake is fixed, write the full entry at the end of the fitting group file (new group file if none fits), give it the next number (next: **41**), and add one line here.

## OwlKnit and Services: [owlknit.md](docs/mistakes/owlknit.md)

Read before: writing a Service or Controller, a Property or Signal, middleware, player data, or a hook (`OwlOn...`).

| # | Title | Short |
|---|---|---|
| 2 | `Scheduler:OnRender(fn)` ran once | Tasks are one-shot unless they have `Interval`; pass `{ Interval = 0 }` per frame. |
| 3 | Player and character hooks run before `OwlInit` | In a hook, `OwlInit` fields are nil; build UI and connect events in `OwlStart`. |
| 4 | A respawn reset HP and revived the dead | Per-run state does not belong in `OwlOnCharacterAdded`; test Reset Character. |
| 9 | Service TypeChecker rejected the Property read | A Service with a Property must accept the empty call (`"number?"`). |
| 11 | OwlKnit does not start with a player already in the server | `Owl._GetPlrToken` must be set before `Owl.Start`; Play after anything that delays Start. |
| 26 | A new Property hit the Service's rate limit | Property reads count against the Service's rate limit; raise it with the Property count. |
| 27 | A Studio test attribute applied one Play late | Change a profile on `Data.ProfileLoaded`, not in the load promise. |
| 34 | A method was hidden by a table field of the same name | `self._x = {}` hides `:_x()`; name a method with a verb, search `self._name =` first. |
| 35 | A new config key was read as another weapon's flag | `_fire` branches on the first key it finds; search `def.<Key>` before naming a weapon key. |
| 36 | A property the docs call writable stopped a whole controller | `DevEnableMouseLock` needs RobloxScript; run a new controller once and read the console. |

## Replication and enemy simulation: [netcode-sim.md](docs/mistakes/netcode-sim.md)

Read before: touching snapshots, interpolation, the pause, enemy movement, spawning, separation, or party-wide rules.

| # | Title | Short |
|---|---|---|
| 1 | A constant render delay made enemies step at 15 Hz | Render time must be anchored to the newest packet; measure on-screen speed per frame, not FPS. |
| 7 | Separation weaker than walking leaves a pile | Test walking and separation together with real counts. |
| 8 | Pausing the run stopped the snapshots | A pause freezes the sim, never the replication. |
| 10 | A shared frame limited only the mover | Test party rules on every member after each move, with 3 players. |
| 25 | Enemies spawned on one or two edges | Placement that clamps to the nearest border piles up; count where 200 land. |

## Studio playtests: [studio-testing.md](docs/mistakes/studio-testing.md)

Read before: running or driving a Play through MCP, measuring FPS, or calling a milestone done.

| # | Title | Short |
|---|---|---|
| 5 | Driving a Studio playtest through the MCP | Many traps: Config edits from `execute_luau`, late recorders, FPS probes, teleports to old places, Rojo lag, `user_mouse_input` offset. |
| 6 | Lune specs cannot see Roblox runtime behaviour | A milestone is done only after a Studio check with numbers. |

## Visual effects and colour: [visuals-vfx.md](docs/mistakes/visuals-vfx.md)

Read before: making a weapon, hit or pickup effect, a light, a Neon or additive colour, or an arrival animation.

| # | Title | Short |
|---|---|---|
| 13 | A Neon part looked paler than its Color | Judge Neon colour on screen from the game camera. |
| 14 | A pulled orb vanished before reaching the player | Draw the frame at progress 1; check the last distance is near 0. |
| 21 | The katana's slash was shorter than what it hit | Measure a trail against the hit area at 60 FPS and the top level. |
| 22 | Red particles with LightEmission 1 looked orange | Additive colour depends on the ground; judge on the real ground, test `LightEmission` first. |
| 28 | Lights fine alone washed the floor out together | Judge a light with the most copies it can have at one spot. |

## Models, assets and uploads: [models-assets.md](docs/mistakes/models-assets.md)

Read before: adding an enemy or boss model, importing a GLB/rbxm, animating a model, or uploading an icon or image.

| # | Title | Short |
|---|---|---|
| 15 | Part-built models halved the frame rate | Count parts times peak enemies and measure FPS before using a model. |
| 16 | A re-saved boss lost its PrimaryPart | Find parts by name; play the model and read the client console after replacing it. |
| 17 | The imported boss came out dark | Run `glb_srgb.py` on every rigged GLB; use `_rig_srgb.glb`. |
| 18 | Clip scale ignored the model's scale | A model using a new feature runs never-run code; compare drawn size with data size. |
| 31 | An uploaded icon read as a swastika | Look at the silhouette before upload; never four arms bent round a centre. |
| 32 | New enemy models lost limbs to the box limit | Look at a new model in game next to the full one; set a map's `ModelBoxes`. |

## UI and windows: [ui.md](docs/mistakes/ui.md)

Read before: building or changing a window, list, HUD piece or count-up.

| # | Title | Short |
|---|---|---|
| 20 | The "Level up" title sat under the offers | Set `SortOrder = LayoutOrder` on every code-made `UIListLayout`. |
| 29 | A row's icon covered the name | Do not size one element by height and place its neighbour by width. |
| 30 | A count-up stopped part of the way | Count with a thread, not a tween on an unparented value; read the label after it ends. |
| 33 | A bad constructor argument killed a controller | Run a UI change once and read the Output; check `NumberSequence`/`UDim2` arguments. |
| 37 | `TextWrapped = false` made text tiny | It turns `TextScaled` off; never set it on a `K.label`. |
| 38 | The last row of a grid was cut off | A canvas size set by code adds the real `UIPadding`, not a constant. |
| 40 | UI broke on phones and tablets | Look at every UI change on a phone and a tablet (UI_CODE.md, Phones and tablets). |

## Maps and the place file: [maps.md](docs/mistakes/maps.md)

Read before: building or changing a map, its floor or collisions, or anything in the `Workspace` that Rojo does not own.

| # | Title | Short |
|---|---|---|
| 12 | Studio's Baseplate stayed under the Ground | List the `Workspace` children in Studio, not only `src/Workspace`. |
| 24 | The new map's floor could not be stood on | A "nothing collides" check must name the parts that must; check the character's Y. |

## Shell and editing tools: [tooling.md](docs/mistakes/tooling.md)

Read before: running a shell command with stdin, or editing source with a script.

| # | Title | Short |
|---|---|---|
| 19 | A command waited for input that never came | The last stdin redirect wins; write a script to a file, then run it. |
| 23 | A scripted replace changed nothing | Use the Edit tool or assert the old text exists; check log order for "A before B" changes. |
| 39 | A line starting with `(` joined the line before it | Lua calls the previous result; never start a statement with `(`, and read the lines after `stylua`. |
