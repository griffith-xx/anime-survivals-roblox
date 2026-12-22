return {
	Name = "MeteorStaff",
	Title = "Meteor Staff", -- shown to players
	Icon = "rbxassetid://128531220500440", -- ids: scripts/ASSETS.md
	Description = "Calls meteors down on the thickest crowds. Each lands a moment after its ring appears.", -- what the weapon does, in a sentence
	Tag = true, -- like Blast Tag: put down on a spot, blasts after Delay (see WeaponService:_stepTags)
	Dense = 8, -- enemies tried as the spot: the one with the most enemies round it is hit (a lone enemy if none is in a crowd)
	Damage = 45, -- one blast
	Cooldown = 6,
	Range = 45, -- studs: how far from the player the meteor may land
	Radius = 12, -- studs; the Reach item enlarges it
	Delay = 1, -- seconds, in run time, from the ring to the blast
	Count = 1, -- meteors a use, each on another crowd when it can; a second at the top level, Clone Scroll adds one a level
	Stagger = 0.2, -- seconds between the landings of the meteors of one use
	PerLevel = { Damage = 15, Cooldown = -0.3, Radius = 1, Count = 0.25 },
	Fx = {
		Color = Color3.fromRGB(255, 90, 60),
		Height = 70, -- studs the meteor falls from
		CrackSeconds = 1, -- how long the fire burns where it lands
		Ring = "rbxassetid://104081973168644", -- closes on the spot while the meteor falls
	},
	Sound = {
		Id = "rbxassetid://93717660416009", -- the fall, when the ring appears (flaming_boulder_fall)
		Volume = 0.4, -- proposal
		PitchSpread = 0.05,
		EndId = "rbxassetid://88445608296039", -- the blast when it lands (meteor_impact)
	},
}
