return {
	Name = "Ninja",
	Builder = "NinjaArena", -- the module of Shared that builds it: build(map, parent)
	-- The enemies of this map: model names in Assets/Enemies. These are the forest's, a stand-in until the ninja
	-- enemies are made (owner, 2026-12-15). Death is the same on every map (Config.Enemy.FinalLook).
	Enemies = {
		Chasers = { "Goblin", "CaveBat", "RockBeetle" },
		ModelBoxes = 50,
		Shooter = "GoblinArcher",
		ShooterWholeBones = { bow = true, arrow = true },
		ShotBone = "arrow",
		ShotScale = 1,
		Miniboss = "CaveBat",
		Boss = "GoblinKing",
		BossScale = 0.42,
	},
	-- Enemy power (see Farm.luau): later maps are harder. Proposal.
	Power = 1.4,
	-- The Gold of a run on this map, never less than its Power (a harder map pays more). Proposal.
	GoldMultiplier = 2,
	Music = "rbxassetid://93987057282859", -- the farm's track, a stand-in until this map has its own
	HalfX = 150, -- the arena is 2 * HalfX by 2 * HalfZ studs, centred on the origin, the size of the forest
	HalfZ = 105,
	Margin = 4, -- players and enemies stop this far inside the edge
	BandDepth = 32, -- studs of village ground (houses, outer wall, towers) round the outside of the arena
	Seed = 11, -- the same seed gives the same village every run
	-- Survive this long on the map `After` to open this one (a solo run first, see MapUnlock). Proposal.
	Unlock = { After = "Farm", Seconds = 1200 },
	-- A warm dusk over a village: low orange sun, a soft haze. Proposals, judged on screen.
	Lighting = {
		Properties = {
			ClockTime = 17.2,
			Brightness = 2.6,
			Ambient = Color3.fromRGB(105, 95, 100),
			OutdoorAmbient = Color3.fromRGB(130, 112, 110),
			ColorShift_Top = Color3.fromRGB(255, 205, 150),
			EnvironmentDiffuseScale = 0.5,
			EnvironmentSpecularScale = 0.3,
		},
		Effects = {
			Atmosphere = {
				Density = 0.28,
				Offset = 0.25,
				Color = Color3.fromRGB(225, 200, 185),
				Decay = Color3.fromRGB(160, 110, 95),
				Glare = 0,
				Haze = 1,
			},
			ColorCorrectionEffect = {
				Saturation = 0.12,
				Contrast = 0.08,
				Brightness = 0.02,
				TintColor = Color3.fromRGB(255, 238, 220),
			},
			BloomEffect = { Intensity = 0.4, Size = 24, Threshold = 1.2 },
			SunRaysEffect = { Intensity = 0.12, Spread = 0.6 },
		},
	},
}
