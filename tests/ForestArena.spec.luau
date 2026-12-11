local ForestArena = require("../src/ReplicatedStorage/Shared/ForestArena")

local cfg = { HalfX = 150, HalfZ = 105, Margin = 4, BandDepth = 40, Seed = 11 }

-- A seeded generator for the spec (Lune has no Random).
local function generator(seed: number): () -> number
	local state = seed
	return function()
		state = state * 16807 % 2147483647
		return state / 2147483647
	end
end

local trees = ForestArena.layout(cfg, generator(cfg.Seed))
assert(#trees > 200, `forest too sparse: {#trees} trees`)

local keepX, keepZ = cfg.HalfX - cfg.Margin + 10, cfg.HalfZ - cfg.Margin + 10
local outX, outZ = cfg.HalfX + cfg.BandDepth, cfg.HalfZ + cfg.BandDepth
for i, t in trees do
	assert(
		not (math.abs(t.x) < keepX and math.abs(t.z) < keepZ),
		`tree {i} stands in the arena or the enemy spawn strip`
	)
	assert(math.abs(t.x) <= outX and math.abs(t.z) <= outZ, `tree {i} is outside the band`)
	assert(t.kind >= 1 and t.kind <= 3, `tree {i} has kind {t.kind}`)
	assert(t.h >= 16 and t.h <= 34, `tree {i} has height {t.h}`)
end

local again = ForestArena.layout(cfg, generator(cfg.Seed))
assert(#again == #trees and again[1].x == trees[1].x and again[#again].z == trees[#trees].z, "same seed: same forest")

print("ForestArena.spec ok", #trees)
