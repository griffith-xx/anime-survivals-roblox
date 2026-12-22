return {
	Name = "Farm",
	Builder = "FarmArena", -- the module of Shared that builds it: build(map, parent)
	-- The enemies of this map: model names in Assets/Enemies (chasers, the shooter and the miniboss in Minions, the
	-- boss in Bosses). BossScale fits the boss model's own size. Death is the same on every map (Config.Enemy.FinalLook).
	Enemies = {
		Chasers = { "CarrotGrunt", "CabbageCrawler", "Skeleton" },
		Sizes = { Skeleton = 1.5 }, -- drawn 1.5 times the usual chaser size; the hit area is unchanged
		ModelBoxes = 50, -- boxes drawn per minion, the shooter and miniboss too (owner, for now)
		Shooter = "CornGunner",
		ShooterWholeBones = { sling = true, stone = true, ["band.L"] = true, ["band.R"] = true },
		ShotBone = "stone", -- the bone of the shooter's model that flies
		ShotScale = 2.5, -- the stone is 0.4 studs in the data, 1 stud in flight (proposal)
		Boss = "GoblinKing",
		BossScale = 0.42, -- 28.7 studs tall in the file, about 12 in game (proposal)
	},
	-- Enemy power (owner, 2026-12-15): enemies do this times the damage and get a smaller Hp bonus (Shared/Difficulty,
	-- Config.Enemy.HpShare); Death's Hp is not changed. Later maps are harder (owner). Proposal.
	Power = 1.2,
	-- Multiplies the Gold a run on this map pays (owner, 2026-12-15): a harder map pays more, never less than its Power.
	-- It adds to the Gold upgrade and the Fortune item by multiplying. Proposal.
	GoldMultiplier = 1.5,
	Music = "rbxassetid://93987057282859", -- loops during a run on this map (owner gave it, 2026-12-11)
	HalfX = 150, -- the arena is 2 * HalfX by 2 * HalfZ studs, centred on the origin, the size of the forest
	HalfZ = 105,
	Margin = 4, -- players and enemies stop this far inside the edge
	BandDepth = 40, -- studs of props (hay, corn, barn) round the outside of the arena
	Seed = 7, -- the same seed gives the same farm every run
	-- Survive this long on the map `After` to open this one (owner, 2026-12-11; a solo run first, see MapUnlock).
	Unlock = { After = "Forest", Seconds = 1200 },
	-- A warm late afternoon on a farm: low sun, golden light, a light dusty haze. Proposals, judged on screen.
	Lighting = {
		Properties = {
			ClockTime = 15.5,
			Brightness = 3,
			Ambient = Color3.fromRGB(110, 105, 90),
			OutdoorAmbient = Color3.fromRGB(135, 125, 100),
			ColorShift_Top = Color3.fromRGB(255, 225, 175),
			EnvironmentDiffuseScale = 0.5,
			EnvironmentSpecularScale = 0.3,
		},
		Effects = {
			Atmosphere = {
				Density = 0.25,
				Offset = 0.25,
				Color = Color3.fromRGB(215, 205, 180),
				Decay = Color3.fromRGB(150, 125, 95),
				Glare = 0,
				Haze = 1,
			},
			ColorCorrectionEffect = {
				Saturation = 0.15,
				Contrast = 0.08,
				Brightness = 0.02,
				TintColor = Color3.fromRGB(255, 245, 225),
			},
			BloomEffect = { Intensity = 0.4, Size = 24, Threshold = 1.2 },
			SunRaysEffect = { Intensity = 0.1, Spread = 0.6 },
		},
	},
}
