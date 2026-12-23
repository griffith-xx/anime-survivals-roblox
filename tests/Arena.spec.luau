local Arena = require("../src/ReplicatedStorage/Shared/Arena")

-- edgeSpawn: an enemy appears on the edge of what the player can walk (limit 146 x 101), in the trees, `depth` past it
local function edge(along: number, depth: number)
	return Arena.edgeSpawn(146, 101, along, depth)
end
local sx, sz = edge(0, 5)
assert(sx == 151 and sz == -101, "along 0: the north end of the east side, 5 past it")
sx, sz = edge(101 / 988, 5)
assert(sx == 151 and math.abs(sz) < 1e-9, "half way along the east side: the middle of it")
sx, sz = edge(202 / 988 + 0.0001, 5)
assert(sz == 106 and sx < 146 and sx > 145, "past the east side: the south side")
sx, sz = edge(0.999, 5)
assert(sz == -106 and sx > 144, "the end of the way round: the east end of the north side")

-- a uniform `along` spreads enemies over every side, by its length, however many are asked for
local counts = { E = 0, W = 0, S = 0, N = 0 }
for i = 0, 987 do
	sx, sz = edge((i + 0.5) / 988, 5)
	if sx > 146 then
		counts.E += 1
	elseif sx < -146 then
		counts.W += 1
	elseif sz > 101 then
		counts.S += 1
	else
		counts.N += 1
	end
end
assert(counts.E == 202 and counts.W == 202, "east and west: 202 of 988 each")
assert(counts.S == 292 and counts.N == 292, "south and north: 292 of 988 each")

local map = {
	HalfX = 150,
	HalfZ = 105,
	Margin = 4,
	Trees = { BandDepth = 40, Spacing = 7, Scatter = 60, ClearRadius = 15, Seed = 11 },
}
local trees = Arena.treePositions(map)

-- the same seed gives the same forest, another seed another one
local again = Arena.treePositions(map)
assert(#again == #trees, "same seed, same count")
assert(again[1].x == trees[1].x and again[1].z == trees[1].z, "same seed, same first tree")
assert(again[#again].x == trees[#trees].x and again[#again].z == trees[#trees].z, "same seed, same last tree")
map.Trees.Seed = 12
local other = Arena.treePositions(map)
assert(other[1].x ~= trees[1].x or other[1].z ~= trees[1].z, "another seed moves the first tree")
map.Trees.Seed = 11

local bandCount, scatterCount = 0, 0
for _, t in trees do
	if t.band then
		bandCount += 1
		assert(not (math.abs(t.x) <= 150 and math.abs(t.z) <= 105), "a band tree stands inside the arena")
		assert(math.abs(t.x) <= 150 + 40 + 7 and math.abs(t.z) <= 105 + 40 + 7, "a band tree is past the band")
	else
		scatterCount += 1
		assert(math.abs(t.x) <= 146 and math.abs(t.z) <= 101, "a scattered tree stands past the limit")
		assert(t.x * t.x + t.z * t.z >= 15 * 15, "a scattered tree stands on the spawn point")
	end
	assert(t.scale >= 0.8 and t.scale <= 1.3, "tree scale out of range")
end
assert(scatterCount == 60, "scatter count is Trees.Scatter")
assert(bandCount >= 150, "the band is dense enough")

-- the first layer has no hole: every point along it has a tree within two spacings
local function covered(px: number, pz: number)
	for _, t in trees do
		if t.band then
			local dx, dz = t.x - px, t.z - pz
			if dx * dx + dz * dz <= 14 * 14 then
				return true
			end
		end
	end
	return false
end
for z = -105, 105 do
	assert(covered(153.5, z), `hole in the east side at z={z}`)
	assert(covered(-153.5, z), `hole in the west side at z={z}`)
end
for x = -150, 150 do
	assert(covered(x, 108.5), `hole in the south side at x={x}`)
	assert(covered(x, -108.5), `hole in the north side at x={x}`)
end

-- A ring leaves out what falls past the wall instead of stacking it there.
assert(#Arena.ringSpots(0, 0, 10, 8, 100, 100) == 16, "a whole ring in the open")
local half = Arena.ringSpots(100, 0, 10, 8, 100, 100)
assert(#half == 10, "three of eight fall past the wall")
for k = 1, #half, 2 do
	assert(half[k] <= 100, "none past the wall")
end
-- A horde starts out at the angle asked for and runs back through the player; with no room there, from the middle.
local spots, ux, uz = Arena.rushSpots(0, 0, 0, 60, 12, 6, 3, 100, 100)
assert(#spots == 24 and ux == -1 and math.abs(uz) < 1e-9, "runs back the way it came")
assert(spots[1] == 60 and spots[13] == 63, "two rows, one spacing apart")
local corner, cx, cz = Arena.rushSpots(90, 90, 0, 60, 12, 6, 3, 100, 100)
assert(cx > 0 and cz > 0, "in a corner it comes from the middle, running into the corner")
for k = 1, #corner, 2 do
	assert(math.abs(corner[k]) <= 100 and math.abs(corner[k + 1]) <= 100, "it starts inside")
end

print("Arena ok")
