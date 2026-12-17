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
	-- No Music: the run uses Config.Sound.Music until the owner gives a track for this map.
	HalfX = 150, -- the arena is 2 * HalfX by 2 * HalfZ studs, centred on the origin, the size of the forest
	HalfZ = 105,
	Margin = 4, -- players and enemies stop this far inside the edge
	BandDepth = 100, -- studs of ground (ruins, towers, spires) round the outside of the arena
	Seed = 21, -- the same seed gives the same map every run
	-- Survive this long on the map `After` to open this one (a solo run first, see MapUnlock). Proposal.
	Unlock = { After = "Ninja", Seconds = 1200 },
	-- Midnight over a world of magic: a cool moon, a violet haze and blue-violet ambient light, so the mana crystals and
	-- the rune circle are the light of the map. Proposals, judged on screen.
	Lighting = {
		Properties = {
			ClockTime = 0,
			Brightness = 1.2,
			Ambient = Color3.fromRGB(62, 52, 104),
			OutdoorAmbient = Color3.fromRGB(84, 74, 134),
			ColorShift_Top = Color3.fromRGB(70, 50, 140),
			EnvironmentDiffuseScale = 0.5,
			EnvironmentSpecularScale = 0.3,
		},
		Effects = {
			Atmosphere = {
				Density = 0.3,
				Offset = 0.25,
				Color = Color3.fromRGB(120, 100, 180),
				Decay = Color3.fromRGB(50, 36, 110),
				Glare = 0,
				Haze = 1.4,
			},
			ColorCorrectionEffect = {
				Saturation = 0.2,
				Contrast = 0.1,
				Brightness = 0.02,
				TintColor = Color3.fromRGB(228, 218, 255),
			},
			BloomEffect = { Intensity = 0.8, Size = 28, Threshold = 0.9 }, -- the Neon crystals and windows glow
			SunRaysEffect = { Intensity = 0, Spread = 0.6 },
		},
	},
}
