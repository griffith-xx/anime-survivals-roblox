local ForestArena = require("../src/ReplicatedStorage/Shared/ForestArena")

local cfg = {
	HalfX = 150,
	HalfZ = 105,
	Margin = 4,
	BandDepth = 100,
	Rows = {
		{ off = 16, step = 24, hMin = 16, hMax = 26, pine = false },
		{ off = 45, step = 13, hMin = 28, hMax = 42, pine = true },
		{ off = 80, step = 20, hMin = 50, hMax = 72, pine = true },
	},
	DecorStep = 14,
	DecorSpawnClear = 10,
}

-- A seeded generator for the spec (Lune has no Random).
local function generator(seed: number): () -> number
	local state = seed
	return function()
		state = state * 16807 % 2147483647
		return state / 2147483647
	end
end

local trees = ForestArena.layout(cfg, generator(1337))
assert(#trees > 150, `backdrop too sparse: {#trees} trees`)

local walkX, walkZ = cfg.HalfX - cfg.Margin, cfg.HalfZ - cfg.Margin
local pines = 0
for i, t in trees do
	assert(
		not (math.abs(t.x) < walkX + 10 and math.abs(t.z) < walkZ + 10),
		`tree {i} stands in the arena or the enemy spawn strip`
	)
	assert(
		math.abs(t.x) <= cfg.HalfX + cfg.BandDepth and math.abs(t.z) <= cfg.HalfZ + cfg.BandDepth,
		`tree {i} is outside the band`
	)
	assert(t.kind >= 1 and t.kind <= 3, `tree {i} has kind {t.kind}`)
	assert(t.h >= (if t.pine then 28 else 16) and t.h <= (if t.pine then 72 else 26), `tree {i} has height {t.h}`)
	pines += if t.pine then 1 else 0
end
assert(pines > 0 and pines < #trees, "round trees in front, pines behind")

local again = ForestArena.layout(cfg, generator(1337))
assert(#again == #trees and again[1].x == trees[1].x and again[#again].z == trees[#trees].z, "same seed: same forest")

local patches = ForestArena.decorLayout(cfg, generator(1338))
assert(#patches > 100, `floor too bare: {#patches} patches`)
local kinds = {}
for i, p in patches do
	assert(math.abs(p.x) < walkX and math.abs(p.z) < walkZ, `patch {i} is outside the arena`)
	assert(p.x * p.x + p.z * p.z > cfg.DecorSpawnClear ^ 2, `patch {i} is on the spawn point`)
	kinds[p.kind] = true
end
assert(kinds.grass and kinds.flower and kinds.rock, "grass, flowers and rocks")

local lights, heads = ForestArena.lights(cfg, generator(1339)), 0
for i, pc in lights do
	assert(pc.c[1] and pc.sx > 0 and pc.sy > 0 and pc.sz > 0, `light piece {i} has no size or colour`)
	assert(math.abs(pc.x) < walkX and math.abs(pc.z) < walkZ, `light piece {i} is outside the arena`)
	assert(pc.x * pc.x + pc.z * pc.z > cfg.DecorSpawnClear ^ 2, `light piece {i} is on the spawn point`)
	heads += if pc.n == "StoneGlow" then 1 else 0
end
assert(heads >= 10 and heads <= 30, `too few glow stones: {heads}`)

print("ForestArena.spec ok", #trees, #patches, #lights)
