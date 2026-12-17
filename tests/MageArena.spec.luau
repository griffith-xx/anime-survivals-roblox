local MageArena = require("../src/ReplicatedStorage/Shared/MageArena")

local cfg = { HalfX = 150, HalfZ = 105, Margin = 4 }
local BAND = 100 -- the ground (the band) round the arena that props must stay inside, except the sky islands
local walkX, walkZ = cfg.HalfX - cfg.Margin, cfg.HalfZ - cfg.Margin

-- A seeded generator for the spec (Lune has no Random).
local function generator(seed: number): () -> number
	local state = seed
	return function()
		state = state * 16807 % 2147483647
		return state / 2147483647
	end
end

local function sameMap(a, b): boolean
	return #a == #b and a[1].x == b[1].x and a[#a].z == b[#b].z
end

-- A piece reaches about this far from its centre on the ground plane (a wedge or block turned any way: its diagonal).
local function reach(p): number
	return math.sqrt(p.sx * p.sx + p.sz * p.sz) / 2
end

for i, p in MageArena.runes() do
	assert(p.x * p.x + p.z * p.z <= 31 ^ 2, `rune piece {i} is outside the circle`)
end

local props = MageArena.layout(cfg, generator(11))
assert(#props > 400, `backdrop too sparse: {#props} pieces`)
local names = {}
for i, p in props do
	assert(
		not (
				math.abs(p.x) - reach(p) < walkX + MageArena.SPAWN_STRIP
				and math.abs(p.z) - reach(p) < walkZ + MageArena.SPAWN_STRIP
			),
		`prop piece {i} ({p.n}) is in the arena or the enemy spawn strip`
	)
	assert(
		math.abs(p.x) <= cfg.HalfX + BAND and math.abs(p.z) <= cfg.HalfZ + BAND,
		`prop piece {i} ({p.n}) is outside the band`
	)
	assert(p.c[1] and p.sx > 0 and p.sy > 0 and p.sz > 0, `prop piece {i} has no size or colour`)
	names[p.n] = true
end
for _, n in { "Body", "Roof", "Shaft", "Lintel", "Stone", "Spire", "Window" } do
	assert(names[n], `no {n} in the rows: a kind of prop is missing`)
end
assert(sameMap(props, MageArena.layout(cfg, generator(11))), "same seed: same props")

local decor = MageArena.decorLayout(cfg, generator(12))
assert(#decor > 600, `floor too bare: {#decor} pieces`)
local kinds = {}
for i, p in decor do
	assert(math.abs(p.x) < walkX and math.abs(p.z) < walkZ, `decor piece {i} is outside the arena`)
	assert(p.x * p.x + p.z * p.z > 31 ^ 2, `decor piece {i} is on the rune circle`)
	kinds[p.n] = true
end
assert(kinds.Cap and kinds.Shard and kinds.RuneStone, "mushrooms, shards and rune stones")

local lights, heads = MageArena.lights(cfg, generator(13)), 0
for i, p in lights do
	assert(math.abs(p.x) < walkX and math.abs(p.z) < walkZ, `light piece {i} is outside the arena`)
	assert(p.x * p.x + p.z * p.z > 31 ^ 2, `light piece {i} is on the rune circle`)
	heads += if p.glow then 1 else 0
end
assert(heads >= 4 and heads <= 10, `wrong number of mana crystals: {heads}`)

local islands = MageArena.islands(cfg, generator(14))
for i, p in islands do
	assert(p.y > 40 or p.n == "Spire", `island piece {i} is not in the sky`)
	if p.n == "IsleTop" then
		assert(math.abs(p.x) > walkX + p.sx / 2 or math.abs(p.z) > walkZ + p.sx / 2, `island {i} floats over the arena`)
	end
end

print("MageArena.spec ok", #props, #decor, #lights, #islands)
