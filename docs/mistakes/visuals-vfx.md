# Mistakes: Visual effects and colour

Entry numbers are the same as in [MISTAKE_INDEX.md](../../MISTAKE_INDEX.md). Add a new entry here and in the index.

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

## 28. Lights that were fine one at a time washed the floor out together

- **What happened:** Each Gold coin had a `PointLight`. Once coins circled the player, a dozen of them met at one point and the floor around turned pale yellow, right after the light had been turned down for the same complaint.
- **Why:** The light values were judged with the coins spread out. Lights add up where their ranges overlap.
- **Fix:** A coin's light goes off while it circles.
- **How to avoid:** Judge a light, a glow or an additive effect with the most copies it can have at the same spot, not one at a time (`/coindemo 30`).
