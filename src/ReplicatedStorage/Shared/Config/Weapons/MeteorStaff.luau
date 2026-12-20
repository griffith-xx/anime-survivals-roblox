return {
	Name = "MeteorStaff",
	Title = "Meteor Staff", -- shown to players
	Icon = "rbxassetid://128531220500440", -- ids: scripts/ASSETS.md
	Description = "Calls a meteor down on the thickest crowd. It lands a moment after the ring appears.", -- what the weapon does, in a sentence
	Tag = true, -- like Blast Tag: put down on a spot, blasts after Delay (see WeaponService:_stepTags)
	Dense = 8, -- enemies tried as the spot: the one with the most enemies round it is hit (a lone enemy if none is in a crowd)
	Damage = 45, -- one blast
	Cooldown = 6,
	Range = 45, -- studs: how far from the player the meteor may land
	Radius = 12, -- studs; the Reach item enlarges it
	Delay = 1, -- seconds, in run time, from the ring to the blast
	PerLevel = { Damage = 15, Cooldown = -0.3, Radius = 1 },
	Fx = {
		Color = Color3.fromRGB(255, 90, 60),
		Height = 70, -- studs the rock falls from
		Size = 4, -- studs, the rock
		Sigil = "rbxassetid://101306042975221", -- the circle that marks the spot, ui/vfx/MageSigil_glow.png
		Ring = "rbxassetid://104081973168644", -- closes on the spot while the rock falls
		Fire = "rbxassetid://70805990279407", -- 4 x 4 flipbook round the falling rock, ui/vfx/MeteorFire_4x4.png
		Pop = "rbxassetid://93573882547695",
	},
	Sound = {
		Id = "rbxassetid://81275233045132", -- the fall, when the ring appears (meteor_fall)
		Volume = 0.4, -- proposal
		PitchSpread = 0.05,
		EndId = "rbxassetid://88445608296039", -- the blast when it lands (meteor_impact)
	},
}
