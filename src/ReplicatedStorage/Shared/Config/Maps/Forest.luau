return {
	Name = "Forest",
	Builder = "ForestArena", -- the module of Shared that builds it: build(map, parent)
	Music = "rbxassetid://71955604916604", -- loops during a run on this map (owner gave it, 2026-12-11)
	HalfX = 150, -- the arena is 2 * HalfX by 2 * HalfZ studs, centred on the origin
	HalfZ = 105,
	Margin = 4, -- players and enemies stop this far inside the edge
	Floor = { Color = Color3.fromRGB(70, 130, 50), Material = Enum.Material.Grass }, -- the arena and the tree band
	Outside = Color3.fromRGB(28, 60, 28), -- the ground past the band, so no grey plate or void shows
	-- The light of the map, set once when a run starts (MapService); the lobby keeps the place's own. Properties are
	-- those of Lighting; Effects maps a class name to the properties of the one effect of that class (made if missing).
	-- A warm afternoon in a forest: lit ground, a light green haze, soft glow. Proposals, judged on screen.
	Lighting = {
		Properties = {
			ClockTime = 14,
			Brightness = 3,
			Ambient = Color3.fromRGB(95, 105, 90),
			OutdoorAmbient = Color3.fromRGB(115, 130, 105),
			ColorShift_Top = Color3.fromRGB(255, 240, 205),
			EnvironmentDiffuseScale = 0.5,
			EnvironmentSpecularScale = 0.3,
		},
		Effects = {
			Atmosphere = {
				Density = 0.3,
				Offset = 0.25,
				Color = Color3.fromRGB(190, 215, 190),
				Decay = Color3.fromRGB(110, 140, 110),
				Glare = 0,
				Haze = 1.2,
			},
			ColorCorrectionEffect = {
				Saturation = 0.15,
				Contrast = 0.08,
				Brightness = 0.02,
				TintColor = Color3.fromRGB(255, 250, 235),
			},
			BloomEffect = { Intensity = 0.4, Size = 24, Threshold = 1.2 }, -- high threshold: the orbs and sparks glow, the ground does not
			SunRaysEffect = { Intensity = 0.08, Spread = 0.6 },
		},
	},
	Trees = {
		BandDepth = 40, -- studs of trees round the outside of the arena; more hides more of the view, and costs parts
		Spacing = 7, -- studs between the trees of the band
		Scatter = 0, -- trees standing in the arena itself, for looks only; none: the fighting ground is clear (owner, 2026-12-11)
		ClearRadius = 15, -- none of those within this of the spawn point
		Seed = 11, -- the same seed gives the same forest every run
		Trunk = Color3.fromRGB(100, 68, 40),
		Leaves = { Color3.fromRGB(46, 110, 40), Color3.fromRGB(60, 130, 48) }, -- the lower and the upper crown
	},
}
