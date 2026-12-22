return {
	Name = "Whip",
	Icon = "rbxassetid://92422936222121", -- ids: scripts/ASSETS.md
	Description = "Swings a wind lash across everything in front of you, hurting it and blowing it back.", -- what the weapon does, in a sentence
	Damage = 14,
	Cooldown = 1.1,
	Range = 16, -- studs: how far the swing reaches; the Reach item lengthens it
	Arc = 90, -- degrees in total, in front of the player (owner confirmed 90, 2026-12-18; no more front and back in turn)
	Knockback = 4, -- studs a hit enemy is blown away from the player; bosses are not pushed (owner, 2026-12-16: a wind that hurts and pushes)
	PerLevel = { Damage = 5, Cooldown = -0.06, Range = 1.5 }, -- owner, 2026-12-22: Damage was 6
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
			Color = Color3.fromRGB(122, 237, 250),
			Reach = 1.1, -- drawn this much farther out than the hit reaches, so the arc is not hugging the player
			Radius = 0.9, -- the arc's outer radius as a share of the picture's cell (make_whip_swing.py OUTER)
		},
	},
	Sound = {
		Id = "rbxassetid://127377391577212", -- once per swing, only for the owner
		Volume = 0.25, -- half of Config.Sound.Volume (owner, 2026-12-16: too loud)
		PitchSpread = 0.1, -- each swing plays at 1 plus or minus this PlaybackSpeed
	},
}
