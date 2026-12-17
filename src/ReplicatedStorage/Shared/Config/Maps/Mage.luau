return {
	Name = "Mage",
	Builder = "MageArena", -- the module of Shared that builds it: build(map, parent)
	-- The enemies of this map: model names in Assets/Enemies. The chasers and the miniboss are the owner's mage models
	-- (2026-12-17). The shooter and boss are the forest's, a stand-in until the owner makes mage ones (ImpCaster is a
	-- concept only). Death is the same on every map (Config.Enemy.FinalLook).
	Enemies = {
		Chasers = { "HexWarlock", "ImpJester", "DemonBrute" },
		ModelBoxes = 50,
		Shooter = "GoblinArcher",
		ShooterWholeBones = { bow = true, arrow = true },
		ShotBone = "arrow",
		ShotScale = 1,
		Miniboss = "DemonBrute",
		Boss = "GoblinKing",
		BossScale = 0.42,
	},
	-- Enemy power (see Farm.luau): the hardest map so far. Proposal.
	Power = 1.7,
	-- The Gold of a run on this map, never less than its Power (a harder map pays more). Proposal.
	GoldMultiplier = 2.5,
	Music = "rbxassetid://129146312621669", -- the owner's mage track (2026-12-17)
	HalfX = 150, -- the arena is 2 * HalfX by 2 * HalfZ studs, centred on the origin, the size of the forest
	HalfZ = 105,
	Margin = 4, -- players and enemies stop this far inside the edge
	BandDepth = 100, -- studs of ground (ruins, towers, spires) round the outside of the arena
	Seed = 21, -- the same seed gives the same map every run
	-- Survive this long on the map `After` to open this one (a solo run first, see MapUnlock). Proposal.
	Unlock = { After = "Ninja", Seconds = 1200 },
	-- A violet twilight over a world of magic (the owner found midnight too dark, 2026-12-17): a low sun, a pink-violet haze
	-- and soft violet ambient light, so everything reads and the mana crystals and windows are an accent. Proposals, judged on screen.
	Lighting = {
		Properties = {
			ClockTime = 18.3,
			Brightness = 2,
			Ambient = Color3.fromRGB(100, 84, 146),
			OutdoorAmbient = Color3.fromRGB(132, 112, 180),
			ColorShift_Top = Color3.fromRGB(255, 150, 170),
			EnvironmentDiffuseScale = 0.5,
			EnvironmentSpecularScale = 0.3,
		},
		Effects = {
			Atmosphere = {
				Density = 0.28,
				Offset = 0.25,
				Color = Color3.fromRGB(196, 156, 210),
				Decay = Color3.fromRGB(112, 72, 156),
				Glare = 0,
				Haze = 1.2,
			},
			ColorCorrectionEffect = {
				Saturation = 0.18,
				Contrast = 0.08,
				Brightness = 0.02,
				TintColor = Color3.fromRGB(246, 232, 255),
			},
			BloomEffect = { Intensity = 0.6, Size = 24, Threshold = 0.95 }, -- under 1 so the Neon crystals and windows still glow
			SunRaysEffect = { Intensity = 0.1, Spread = 0.6 },
		},
	},
}
