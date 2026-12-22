return {
	Name = "FrostNova",
	Title = "Frost Nova", -- shown to players
	Icon = "rbxassetid://77647311066845", -- ids: scripts/ASSETS.md
	Description = "A ring of frost hurts and freezes everything round you; then the ice shatters and hurts all near it. Bosses are not frozen.", -- what the weapon does, in a sentence
	Damage = 3, -- low, it is a crowd control weapon (owner, 2026-12-22)
	Cooldown = 3.5,
	Range = 0, -- it hits the circle round the player, like Blue
	Radius = 14, -- studs; the Reach item enlarges it
	Slow = 1, -- share of walking speed lost: 1 freezes (no walking, no contact damage, no shots)
	SlowSeconds = 1.2, -- how long the freeze lasts; Arcane Focus lengthens it
	Shatter = 1, -- when the freeze ends: times the damage to everything within ShardRadius of each frozen enemy, once
	ShardRadius = 4, -- studs
	PerLevel = { Damage = 1.5, Cooldown = -0.15, Radius = 1.5 },
	Fx = {
		Color = Color3.fromRGB(140, 210, 255),
		Ring = "rbxassetid://104081973168644", -- ui/vfx/MageRing_glow.png
		Seconds = 0.7, -- how long the nova takes to open and fade
		BlockSize = 3.6, -- studs across the ice block over each frozen enemy
		BlockColor = Color3.fromRGB(170, 225, 255),
		BlockAlpha = 0.35,
		MaxBlocks = 40, -- ice blocks and shatters drawn at most per nova
		MaxBursts = 8, -- shatters that also get a burst
		Pop = "rbxassetid://93573882547695", -- the burst where the ice shatters, ui/vfx/MageImpact_4x4.png
	},
	Sound = {
		Id = "rbxassetid://117099317902951", -- once per nova, only for the owner (frost_nova)
		Volume = 0.4, -- proposal
		PitchSpread = 0.08,
	},
}
