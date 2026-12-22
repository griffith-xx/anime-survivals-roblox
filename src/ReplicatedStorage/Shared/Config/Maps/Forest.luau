return {
	Name = "Forest",
	Builder = "ForestArena", -- the module of Shared that builds it: build(map, parent)
	-- The enemies of this map: model names in Assets/Enemies (chasers, the shooter and the miniboss in Minions, the
	-- boss in Bosses). BossScale fits the boss model's own size. Death is the same on every map (Config.Enemy.FinalLook).
	Enemies = {
		Chasers = { "Goblin", "CaveBat", "RockBeetle", "Skeleton" },
		Sizes = { Skeleton = 1.5 }, -- drawn 1.5 times the usual chaser size; the hit area is unchanged
		ModelBoxes = 50, -- boxes drawn per minion, the shooter and miniboss too (owner, for now)
		Shooter = "GoblinArcher",
		ShooterWholeBones = { bow = true, arrow = true }, -- bones that keep all their boxes (ModelBoxes would cut them)
		ShotBone = "arrow", -- the bone of the shooter's model that flies
		ShotScale = 1, -- at the data's own size: smaller was too thin to see
		Boss = "GoblinKing",
		BossScale = 0.42, -- 28.7 studs tall in the file, about 12 in game (proposal)
	},
	-- Multiplies enemy Hp (not Death's) and the damage enemies do, on top of the growth over the run. The first map.
	Power = 1, -- enemy power, 1 is normal (see Farm.luau)
	GoldMultiplier = 1, -- the Gold of a run on this map, 1 is normal
	Music = "rbxassetid://71955604916604", -- loops during a run on this map (owner gave it, 2026-12-11)
	HalfX = 150, -- the arena is 2 * HalfX by 2 * HalfZ studs, centred on the origin
	HalfZ = 105,
	Margin = 4, -- players and enemies stop this far inside the edge
	Floor = { Color = Color3.fromRGB(70, 130, 50), Material = Enum.Material.Grass }, -- the arena and the tree band
	Outside = Color3.fromRGB(28, 60, 28), -- the ground past the band, so no grey plate or void shows
	-- The light of the map, set once when a run starts (MapService); the lobby keeps the place's own. Properties are
	-- those of Lighting; Effects maps a class name to the properties of the one effect of that class (made if missing).
	-- Six in the evening, getting dark: a low red sun, a blue-grey haze and cool ambient light, so the blue glow stones
	-- are the light of the map. Proposals, judged on screen.
	Lighting = {
		Properties = {
			ClockTime = 18,
			Brightness = 1.6,
			Ambient = Color3.fromRGB(58, 68, 88),
			OutdoorAmbient = Color3.fromRGB(78, 92, 116),
			ColorShift_Top = Color3.fromRGB(255, 160, 110),
			EnvironmentDiffuseScale = 0.5,
			EnvironmentSpecularScale = 0.3,
		},
		Effects = {
			Atmosphere = {
				Density = 0.3,
				Offset = 0.25,
				Color = Color3.fromRGB(150, 165, 190),
				Decay = Color3.fromRGB(80, 78, 100),
				Glare = 0,
				Haze = 1.2,
			},
			ColorCorrectionEffect = {
				Saturation = 0.15,
				Contrast = 0.08,
				Brightness = 0.02,
				TintColor = Color3.fromRGB(232, 238, 255),
			},
			BloomEffect = { Intensity = 0.55, Size = 24, Threshold = 0.95 }, -- threshold under 1 so the blue stones glow in the dusk; the sunlit ground stays under it
			SunRaysEffect = { Intensity = 0.1, Spread = 0.6 },
		},
	},
	Trees = {
		BandDepth = 100, -- forest floor round the outside of the arena; the tree rows are in Shared/ForestArena
		Seed = 1337, -- the same seed gives the same forest every run
	},
}
