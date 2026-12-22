# VFX code

How weapon, hit and screen effects are made in this project. Part of [DEVELOPMENT.md](../DEVELOPMENT.md); each weapon's look in code is in [WEAPON_CODE.md](WEAPON_CODE.md).

Make every new weapon, hit or screen effect with the `roblox-vfx` skill (a personal skill in `~/.claude/skills/roblox-vfx`; owner, 2026-12-16). Load it before starting VFX work.

- Take textures from its library (`sim/textures/lib`, search with `python sim/tex/lib/find_tex.py <word> <look>`), upload the PNG with `scripts/upload_asset.py` as `Image`, keep a copy in `ui/vfx/` and record the id in `scripts/ASSETS.md`. The Whip's wind is the example: `Config.Weapons.Whip.Fx.Gust`, `WeaponFxController._lash`.
- The effect is drawn in code by `WeaponFxController` from the weapon's `Fx` table in `Config/Weapons/<Id>.luau`, as a look only: the server has already hit.
- Roblox's rules from the skill that matter here: `ParticleEmitter.Size` is half the drawn width, and `LightEmission` 1 adds colour to the ground behind it (see [MISTAKE_INDEX.md](../MISTAKE_INDEX.md) 22), so judge an effect in the game camera on the real ground.
- **Whip test plate (owner, 2026-12-16; Studio only, not in the repo):** `Workspace.WhipTestPlate` in the lobby, at x = 60, z = 40, away from the pads. A plate with a blue marker for the player, a yellow arrow for its facing (+X), red posts on the edge of the hit area (the plate was drawn for 180 degrees, the hit is 90 now) (radius `Config.Weapons.Whip.Range`) and the swing plane drawn as `WeaponFxController._lash` does, with `UP`, `RIGHT` and `DOWN` labels under it. It shows the effect in Edit mode: select `SwingPlane.SurfaceGui.Pic` and set `ImageRectOffset` to `256 * (frame % 4), 256 * (frame // 4)` to see another frame. It is only in the place file: save the place to keep it, and delete it before the release (it is in the lobby that players see).
- Use the skill's own checks that apply to code-built effects. Its browser sim and Studio kit export are not part of this project's flow: the result is still tested in Studio with the owner's OK (see Testing in [DEVELOPMENT.md](../DEVELOPMENT.md)).
