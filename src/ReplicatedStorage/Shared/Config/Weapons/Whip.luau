return {
	Name = "Whip",
	Icon = "rbxassetid://92422936222121", -- ids: scripts/ASSETS.md
	Description = "Swings a wind lash across everything in front of you, hurting it and blowing it back.", -- what the weapon does, in a sentence
	Damage = 14,
	Cooldown = 1.1,
	Range = 16, -- studs: how far the swing reaches; the Reach item lengthens it
	Arc = 180, -- degrees: the whole half in front of the player (owner, 2026-12-16; no more front and back in turn)
	Facing = true, -- it swings the way the player faces, whether or not an enemy stands there (the Katana aims at the nearest)
	Knockback = 6, -- studs a hit enemy is blown away from the player; bosses are not pushed (owner, 2026-12-16: a wind that hurts and pushes)
	PerLevel = { Damage = 6, Cooldown = -0.06, Range = 1.5 },
	-- How the swing is drawn (owner, 2026-12-16; the Whip model is not used; made with the roblox-vfx skill): a flipbook
	-- (ui/vfx/WhipSwing180_4x4.png, drawn by scripts/make_whip_swing.py) of the whole half circle in front: a crescent whose
	-- bright head sweeps across it and then it fades, on a flat plane with the player at its centre. A look only; the hit
	-- is already done on the server. Numbers are proposals.
	Fx = {
		Swing = {
			Texture = "rbxassetid://70827306314268", -- 4 x 4 frames, scripts/ASSETS.md
			Grid = 4,
			Frames = 16,
			Seconds = 0.35, -- the whole flipbook
			Height = 0.6, -- studs above the ground
			Color = Color3.fromRGB(235, 250, 255),
			Reach = 1.1, -- drawn this much farther out than the hit reaches, so the arc is not hugging the player
			Radius = 0.45, -- the arc's outer radius as a share of the picture's cell (make_whip_swing.py OUTER)
		},
	},
	Sound = {
		Id = "rbxassetid://127377391577212", -- once per swing, only for the owner
		PitchSpread = 0.1, -- each swing plays at 1 plus or minus this PlaybackSpeed
	},
}
