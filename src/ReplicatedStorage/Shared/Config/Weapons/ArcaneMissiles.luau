return {
	Name = "ArcaneMissiles",
	Title = "Arcane Missiles", -- shown to players
	Icon = "rbxassetid://78426488386870", -- ids: scripts/ASSETS.md
	Description = "Fires violet missiles at several different enemies at once.", -- what the weapon does, in a sentence
	Damage = 10,
	Cooldown = 1.2,
	Range = 40,
	Targets = 3, -- missiles; Clone Scroll adds more. Each goes to a different enemy (the nearest ones)
	PerLevel = { Damage = 4, Cooldown = -0.05, Targets = 0.5 },
	-- Only how a missile looks: the hit is already done on the server. Numbers are proposals.
	Fx = {
		Color = Color3.fromRGB(190, 120, 255),
		Brightness = 3, -- of the streak and the sparks, 1 is Roblox's own
		Speed = 70, -- studs per second along the curve
		Size = 0.9,
		Bend = 6, -- studs the path bulges up and sideways
		ModelSize = 2.6, -- studs across the missile model (Assets/Weapons/ArcaneMissiles)
		Trail = "rbxassetid://82126584600283", -- ui/vfx/MissileStreak_beam.png
		TrailWidth = 1.4,
		Pop = "rbxassetid://93573882547695", -- 4 x 4 flipbook where a missile lands, ui/vfx/MageImpact_4x4.png
		PopSize = 4,
	},
	Sound = {
		Id = "rbxassetid://79183374597082", -- once per volley, only for the owner (arcane_missiles)
		Volume = 0.25, -- proposal
		PitchSpread = 0.1,
	},
}
