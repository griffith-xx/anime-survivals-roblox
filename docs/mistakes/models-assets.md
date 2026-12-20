# Mistakes: Models, assets and uploads

Entry numbers are the same as in [MISTAKE_INDEX.md](../../MISTAKE_INDEX.md). Add a new entry here and in the index.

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
