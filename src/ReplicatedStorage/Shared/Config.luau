-- Every tunable lives here. Values marked (proposal) in the plan are builder choices, not owner decisions.
local Config = {}

Config.Net = {
	TickRate = 15, -- server sim and snapshot rate, Hz
	PacketBytes = 800, -- UnreliableRemoteEvent drops payloads over 900 bytes
	PosScale = 8, -- position quantum is 1 / PosScale studs
	WorldHalfExtent = 4096,
	StaleSeconds = 1, -- an enemy unseen this long is removed on the client
}

-- Speeds, Colors, Sizes, Hp and ContactDps are indexed by enemy kind: 1 chaser, 2 boss.
Config.Enemy = {
	Capacity = 1024,
	SpawnRingMin = 20,
	SpawnRingMax = 70,
	StopRadius = 2.5,
	Speeds = { 10, 8 },
	Colors = { Color3.fromRGB(200, 70, 70), Color3.fromRGB(120, 40, 160) },
	Sizes = { Vector3.new(2, 3, 2), Vector3.new(6, 9, 6) },
	Y = 1.5, -- chaser centre height, used by weapon effects
	Hp = { 20, 1500 }, -- at the start of the run (proposal)
	Heavy = { [2] = true }, -- not pushed or held back by the crowd
	GridCell = 4, -- SpatialGrid cell size, must be at least SeparationRadius
	SeparationRadius = 2, -- chaser body width, Sizes[1].X
	SeparationMaxNeighbors = 6,
	CrowdLimit = 2, -- an enemy overlapped by this many others stops advancing (measured in tests/CrowdSim)
	ContactDps = { 1, 10 }, -- damage per second to a player for each enemy touching them (proposal)
}

-- The run clock: waves grow to PeakCount, a boss every BossEvery, the run is won at EndAt.
Config.Timeline = {
	StartCount = 60,
	PeakCount = 300, -- the count the gate has measured
	PeakAt = 1200,
	SpawnPerTick = 30,
	HpPerSecond = 1 / 600,
	DamagePerSecond = 1 / 900,
	BossEvery = 300, -- owner's decision
	EndAt = 1800, -- owner's decision
}

-- Weapons fire on the server by themselves. All hitscan: the nearest Targets enemies within Range.
-- Each level adds PerLevel. All numbers and the list itself are builder proposals.
Config.Weapons = {
	Bolt = {
		Name = "Bolt",
		Damage = 15,
		Cooldown = 0.5,
		Range = 30,
		Targets = 3,
		PerLevel = { Damage = 5, Cooldown = -0.03 },
	},
	Lance = {
		Name = "Lance",
		Damage = 40,
		Cooldown = 1.2,
		Range = 45,
		Targets = 1,
		PerLevel = { Damage = 10, Cooldown = -0.08 },
	},
	Burst = {
		Name = "Burst",
		Damage = 8,
		Cooldown = 0.7,
		Range = 14,
		Targets = 6,
		PerLevel = { Damage = 2, Cooldown = -0.04 },
	},
}
Config.WeaponFxSeconds = 0.1

-- Passive items. Stat is one of damage, cooldown, pickup; each level adds PerLevel to a multiplier that starts at 1.
Config.Items = {
	Might = { Name = "Might", Stat = "damage", PerLevel = 0.15 },
	Haste = { Name = "Haste", Stat = "cooldown", PerLevel = -0.08 },
	Magnet = { Name = "Magnet", Stat = "pickup", PerLevel = 0.4 },
}

-- Up to WeaponSlots weapons and ItemSlots items at once (owner's decision: 6 and 6, separate slots).
Config.Loadout = {
	WeaponSlots = 6,
	ItemSlots = 6,
	MaxLevel = 5,
	Start = { "Bolt" },
}

-- Stand-in for play-based unlocks (meta project): a weapon not listed here never appears in offers.
Config.Unlocked = {
	Weapons = { "Bolt", "Lance", "Burst" },
}

Config.LevelUp = {
	Offers = 3,
	ChooseSeconds = 30, -- owner's decision
}

Config.Gem = {
	Capacity = 512,
	PickupRadius = 4,
	Xp = 1,
	Y = 0.5,
	Size = Vector3.new(1, 1, 1),
	Color = Color3.fromRGB(80, 200, 255),
}

-- XP needed for a level is Base + Step * (level - 1) (proposal).
Config.Xp = {
	Base = 5,
	Step = 10,
}

-- A small Back keeps the view just off vertical so default controls still move W to screen-up.
Config.Camera = {
	Height = 80,
	Back = 12,
}

Config.Player = {
	MaxHp = 100,
	ContactRadius = 3,
}

return Config
