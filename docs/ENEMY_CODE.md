# Enemies

How enemy models are put on a map: the files, the roles a model can have, the map row and the box limit. Part of [DEVELOPMENT.md](../DEVELOPMENT.md); how enemies behave is in [ENEMY_DESIGN.md](ENEMY_DESIGN.md). The map itself: [MAP_CODE.md](MAP_CODE.md).

## Set pieces

Enemy kinds 8 (ring) and 9 (swarm runner) (`Config.Events`, speed, Hp and contact damage per kind in `Config.Enemy`): the server only knows the kind, and the client draws both with a chaser's model tinted `Config.Events.Tint`. The client turns a runner to the way it first moves, not to the players. `Timeline.eventsDue` says when (`Config.Timeline.EventFrom`, `EventEvery`); `EnemyService:StartSetPiece` places them (`Arena.rushSpots`, `Arena.ringSpots`). A runner is `EnemySim.rush` (a straight line for a time, then `removeSpent`); the ring is ordinary chasing with kind 8's slower speed, taken away `Config.Events.Ring.Life` seconds later; `_spawnWave` does not count kind 8 toward the wave. `EnemySim.removeFarthest` makes room. An enemy taken away is sent on `Killed`, so clients drop it at once; `Warning` shows the banner (`HudController`).

## Putting an enemy model on a map

Enemy models are drawn on the client only (`EnemyRenderController`); the server only knows an enemy's kind, position and
Hp. A map picks its models by name in its row of `Config.Maps`, so adding a model to a map is two things: the files in
`Assets/Enemies`, then the names in `Config/Maps/<Id>.luau`. Done for Ninja on 2026-12-15 (`RogueNinja`, `PuppetWarrior`,
`ToadSummon`). The model tables are in "Enemy models and animation" below; this section is the checklist.

### 1. The files

| | Minions (chasers, shooter, miniboss) | Bosses |
|---|---|---|
| Folder | `src/ReplicatedStorage/Assets/Enemies/Minions/<Name>/` | `src/ReplicatedStorage/Assets/Enemies/Bosses/<Name>/` |
| Files | `<Name>Data.luau` and `<Name>Clips.luau` | `<Name>.rbxm` and `<Name>Clips.luau` |

- A minion's two files come from the model generator (`studlib.py`, `D:\CLAUDE\lihfolk-stud-voxel`). Rojo syncs a new
  folder by itself (`init.meta.json` keeps unknown children); there is no registration step.
- A boss is an imported rigged model: see "New boss" below (use the `_rig_srgb.glb`, not `_rig.glb`).
- The name of the folder, of both files and the model must be the same word, and is what the map row uses.

### 2. Which role a model can have

| Role in `Enemies` | Needs | Notes |
|---|---|---|
| `Chasers` (a list, at least one) | a `Walk` clip | the common enemy; `Speeds`, `Hp`, damage are in `Config.Enemy`, the same for every model |
| Miniboss | nothing to name | each one is a random model of the map's pool (the `Chasers` and the `Shooter`, if any), drawn `Config.Enemy.MiniScale` (3 times a chaser). A shooter miniboss (kind 7) shoots like the shooter, with the same `Config.Shooter` numbers |
| `Shooter` (optional) | an `Attack` clip and a bone for what flies | a map with no `Shooter` spawns no shooters. `ShotBone`, `ShotScale`, `ShooterWholeBones`; the clip is timed to `Config.Shooter.AttackSeconds` and `ReleaseSeconds`. Optional `ShotOrb = { Color, Size }` draws the shot as a glowing round orb with a trail (particles, `BulletController`) instead of the `ShotBone`; Mage uses it |

A model with only a `Walk` clip can be a chaser, not the shooter. A map has no boss of its own (Death, the only model in
`Bosses`, is the same on every map). The map row must name `ShotBone` and `ShotScale` when it has a `Shooter`; `Config` refuses to start without them, and
`Main.server` checks that every named model exists and that the shooter has a part on its shot bone. Until a map has its
own shooter, name the forest's as a stand-in and say so in a comment.

### 3. The map row

```lua
Enemies = {
	Chasers = { "RogueNinja", "PuppetWarrior", "ToadSummon" },
	ModelBoxes = 50, -- boxes drawn per minion, the shooter and the miniboss too
	Shooter = "GoblinArcher",
	ShooterWholeBones = { bow = true, arrow = true },
	ShotBone = "arrow",
	ShotScale = 1,
},
```

### 4. Boxes and speed

A minion is built from boxes (`Shared/ModelBuild`) and the biggest ones are kept: `Config.Enemy.ModelBoxes` (20), or the
map's `Enemies.ModelBoxes` for all its minions. At 200 enemies every box is a part (MISTAKE_INDEX.md 15), but too few boxes lose
limbs (MISTAKE_INDEX.md 32).

- Count a model's boxes: `grep -cE '^\s*\{ "[A-Za-z.]+", "[A-Za-z0-9]+", Vector3' <Name>Data.luau` (Ninja's three: 76 to
  89; the eyes, iris, mouth and teeth plates are always kept and not counted in the limit).
- Forest and Farm use 50. Raising it costs frames: measure with 200 enemies (`Config.Timeline.PeakCount`) before and after.
- A map can draw one chaser bigger or smaller with `Enemies.Sizes = { <Name> = 1.4 }` (a multiplier of
  `ModelScale`, default 1). It changes the picture only: the hit area and Hp are the same.
- Size: models are about 7 studs tall in the data and drawn at `Config.Enemy.ModelScale` (0.5); check a new one against a
  Goblin. Only the `Config.Enemy.AnimatedModels` nearest to a player animate every frame.

### 5. Check it

```sh
stylua src
selene src
```

Specs cannot see a model. In Studio (ask the user first, see DEVELOPMENT.md Testing): set `Config.Run.Map` to the map for
the test only (never commit it; `StudioMode` must be `Run` and is not yours to change), Play, and look at each model next to
the others: no lost limb, the right size, walking. Read the client console, then the FPS at 200 enemies. Record uploads
and the stand-ins in the map row's comments and in the map's row of [MAP_DESIGN.md](MAP_DESIGN.md).

## Enemy models and animation

Minions and bosses are built and animated in different ways. Both are drawn on the client only, by `EnemyRenderController`. They play a `Walk` clip, the shooter also an `Attack` clip, and a paused run stops them.

| | Minions | Bosses |
|---|---|---|
| Folder | `Assets/Enemies/Minions/<Name>/` | `Assets/Enemies/Bosses/<Name>/` |
| Files | `<Name>Data.luau`, `<Name>Clips.luau` | `<Name>.rbxm`, `<Name>Clips.luau` |
| Model | built from boxes by `Shared/ModelBuild` | MeshParts held by `Motor6D` |
| Animation | `Shared/ModelAnimator` | `Shared/BossAnimator` |
| Which models a map uses | `Enemies.Chasers`, `Shooter` (optional; the miniboss is drawn at random from these) in `Config/Maps/<Id>.luau` | none: only Death, the same on every map |
| Shared config | `Config.Enemy.ModelScale`, `ModelBoxes` (a map's `Enemies.ModelBoxes` overrides the box limit of all its minions); shooter: `ShooterBoxes` | `Config.Enemy.FinalLook`, `FinalScale` (Death, every map) |

A shooter model needs a bone for what flies (the map's `ShotBone`, drawn at `ShotScale`; `ShooterWholeBones` keeps all boxes of small bones) and an `Attack` clip timed to `Config.Shooter.AttackSeconds` and `ReleaseSeconds`. A map's `Power` (1 is normal) multiplies the damage of the enemies on it, and a smaller share of it (`Config.Enemy.HpShare`) their Hp: `Shared/Difficulty` (spec `tests/Difficulty.spec`).

- **New boss:** the model generator (`D:\CLAUDE\lihfolk-stud-voxel`) writes `<Name>_rig_srgb.glb` with every build. Use that file, not `<Name>_rig.glb` (it stores linear vertex colours and Studio shows them as they are, so the model comes out dark). In Studio use Import 3D on it (unit Stud, keep the pieces separate), then Save to File as `<Name>.rbxm` into the boss folder and delete the imported copy from Workspace. A `.obj` has no rig and Rojo does not sync it.
- **Boss animation:** a generated boss `<Name>Clips.luau` also has `Clips.Play(model, "Walk", speed)`, which returns `stop()`. It drives `Bone` objects. The Importer turns a rig with one piece per bone into `Motor6D` joints without those Bones, so the game does not call it. Use `BossAnimator.new(model, Clips.Walk, scale)` and call `:Step(dt)` each frame.
- A piece named `<bone>_glow<n>` is made Neon and moved onto `<bone>`, because the Importer hangs it on the root.
