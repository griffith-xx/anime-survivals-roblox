return {
	Name = "Seal",
	Icon = "rbxassetid://132304314400075", -- ids: scripts/ASSETS.md
	Description = "Lays a talisman circle under you that keeps burning whatever stands in it.", -- what the weapon does, in a sentence
	Zone = true, -- a circle left on the ground that hits every Tick seconds while it lasts
	Damage = 6, -- per tick
	Cooldown = 5,
	Range = 0, -- not used
	Radius = 9, -- studs; the Reach item enlarges it
	Duration = 3, -- seconds the circle lasts, in run time
	Tick = 0.5,
	PerLevel = { Damage = 3, Cooldown = -0.3, Radius = 1 },
	-- The model in Assets/Weapons/Seal, drawn as wide as the circle that hits and Height studs thick, turning, with gold
	-- motes rising off it and a pulse of light when it lands and each time it hits.
	Fx = {
		Height = 0.3,
		Transparency = 0.2,
		Spin = 0.8, -- radians a second
		Color = Color3.fromRGB(255, 205, 60),
		Accent = Color3.fromRGB(170, 80, 255),
		Motes = 30, -- a second
	},
	Sound = {
		Id = "rbxassetid://111199606934773", -- once per circle, only for the owner
		PitchSpread = 0.1,
	},
}
