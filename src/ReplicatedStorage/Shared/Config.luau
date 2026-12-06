-- Every tunable lives here. Values marked (proposal) in the plan are builder choices, not owner decisions.
local Config = {}

Config.Net = {
	TickRate = 15, -- server sim and snapshot rate, Hz
	PacketBytes = 800, -- UnreliableRemoteEvent drops payloads over 900 bytes
	PosScale = 8, -- position quantum is 1 / PosScale studs
	WorldHalfExtent = 4096,
	StaleSeconds = 1, -- an enemy unseen this long is removed on the client
}

-- Speeds and Colors are indexed by enemy kind.
Config.Enemy = {
	Capacity = 1024,
	PrototypeCount = 300,
	SpawnRingMin = 20,
	SpawnRingMax = 70,
	StopRadius = 2.5,
	Speeds = { 10 },
	Colors = { Color3.fromRGB(200, 70, 70) },
	Size = Vector3.new(2, 3, 2),
	Y = 1.5,
	Hp = { 20 }, -- by kind (proposal)
	GridCell = 4, -- SpatialGrid cell size, must be at least SeparationRadius
	SeparationRadius = 2, -- body width, Size.X
	SeparationMaxNeighbors = 6,
	CrowdLimit = 2, -- an enemy overlapped by this many others stops advancing (measured in tests/CrowdSim)
	TopUpPerTick = 30, -- prototype refill until the wave director in M5
	ContactDps = 1, -- damage per second to a player for each enemy touching them (proposal)
}

-- Weapons fire on the server by themselves. All numbers are proposals.
Config.Weapon = {
	Bolt = { Name = "Bolt", Damage = 15, Cooldown = 0.5, Range = 30, Targets = 3, FxSeconds = 0.1 },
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
