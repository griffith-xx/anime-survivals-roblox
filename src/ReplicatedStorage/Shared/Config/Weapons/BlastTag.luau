return {
	Name = "BlastTag",
	Title = "Blast Tag", -- shown to players
	Icon = "rbxassetid://139714700346533", -- ids: scripts/ASSETS.md
	Description = "Sticks a talisman on the nearest enemy's spot; a moment later it blasts a circle.", -- what the weapon does, in a sentence
	Tag = true, -- put down where the nearest enemy in Range stands, blasts after Delay (see WeaponService:_stepTags)
	Damage = 24, -- one blast
	Cooldown = 2.5,
	Range = 26, -- studs: how far from the player an enemy can be tagged
	Radius = 9, -- studs; the Reach item enlarges it
	Delay = 1.2, -- seconds, in run time, from the tag to the blast
	PerLevel = { Damage = 10, Cooldown = -0.2, Radius = 0.8 },
	Sound = {
		Id = "rbxassetid://101241440614622", -- once per blast, only for the owner
		PitchSpread = 0.1,
		Volume = 0.1,
	},
	-- The model in Assets/Weapons/BlastTag lies on the ground, Length studs long, until it blasts.
	Fx = {
		Length = 5,
		Color = Color3.fromRGB(255, 150, 40),
		-- The blast (WeaponFxController:_tagBlast): a fireball, fire, sparks and smoke over the ring.
		Core = Color3.fromRGB(255, 220, 120), -- the hot middle of the fireball and the fire
		Smoke = Color3.fromRGB(70, 60, 55),
		BlastSeconds = 0.45, -- how long the fireball takes to grow and fade
	},
}
