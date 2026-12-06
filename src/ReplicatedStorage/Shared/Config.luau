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
	ContactDps = 5, -- damage per second to a player for each enemy touching them (proposal, tuned in M3)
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
