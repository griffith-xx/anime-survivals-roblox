return {
	Name = "Red",
	Icon = "rbxassetid://125193042584683", -- ids: scripts/ASSETS.md
	Description = "Fires a bolt the way you face that hits everything in its lane and carries it to the end.", -- what the weapon does, in a sentence
	Damage = 8,
	Cooldown = 2,
	Range = 30, -- studs: how far in front of the player the bolt reaches; the Reach item lengthens it
	Width = 8, -- studs across; the Reach item widens it; a hit enemy is carried to the end of the lane
	PerLevel = { Damage = 4, Cooldown = -0.2, Range = 1.5 },
	-- How Red's bolt is drawn: one orb (the part in RedVFX.rbxm, see WeaponFxController) flying from the player along the
	-- shot at Speed studs a second.
	Fx = {
		Speed = 240,
		Scale = 0.5, -- size of the orb against the part as saved in RedVFX.rbxm; 2 doubles it, emitters and light too
		Trail = {
			Color = Color3.fromRGB(255, 0, 0),
			LightEmission = 0.3, -- 1 turns red into cream over the green ground, which adds red and green to yellow
			Width = 1, -- studs across at Scale 1; it grows and shrinks with Scale
			Seconds = 0.4, -- how long a bit of the trail lasts
		},
	},
	Sound = {
		Id = "rbxassetid://76669810270235", -- once per bolt, only for Red's owner
		PitchSpread = 0.1, -- each bolt plays at 1 plus or minus this PlaybackSpeed
	},
}
