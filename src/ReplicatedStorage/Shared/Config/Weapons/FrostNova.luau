return {
	Name = "FrostNova",
	Title = "Frost Nova", -- shown to players
	Icon = "rbxassetid://77647311066845", -- ids: scripts/ASSETS.md
	Description = "A ring of frost hurts everything round you and slows it. Bosses are not slowed.", -- what the weapon does, in a sentence
	Damage = 8,
	Cooldown = 4,
	Range = 0, -- it hits the circle round the player, like Blue
	Radius = 14, -- studs; the Reach item enlarges it
	Slow = 0.5, -- share of walking speed lost
	SlowSeconds = 2, -- Arcane Focus lengthens it
	PerLevel = { Damage = 4, Cooldown = -0.2, Radius = 1.5, SlowSeconds = 0.3 },
	Fx = {
		Color = Color3.fromRGB(140, 210, 255),
		Ring = "rbxassetid://104081973168644", -- ui/vfx/MageRing_glow.png
		Seconds = 0.7, -- how long the nova takes to open and fade
		Floor = "rbxassetid://91300905143666", -- the ground frozen under it, ui/vfx/IceFloor.png
		FloorSeconds = 2, -- how long the ice lies there, melting away at the end
	},
	Sound = {
		Id = "rbxassetid://117099317902951", -- once per nova, only for the owner (frost_nova)
		Volume = 0.4, -- proposal
		PitchSpread = 0.08,
	},
}
