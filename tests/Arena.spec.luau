local Arena = require("../src/ReplicatedStorage/Shared/Arena")

-- spawnOutside: an enemy appears in the trees, outside what the player can walk (limit 146 x 101)
local function spawn(x: number, z: number, depth: number)
	local sx, sz = Arena.spawnOutside(x, z, 146, 101, depth, 10)
	return sx, sz
end
local sx, sz = spawn(140, 0, 5)
assert(sx == 151 and sz == 0, "near the east wall: out through the east wall")
sx, sz = spawn(-140, 50, 5)
assert(sx == -151 and sz == 50, "near the west wall: out through the west wall")
sx, sz = spawn(0, -95, 5)
assert(sx == 0 and sz == -106, "near the north wall: out through the north wall")
sx, sz = spawn(10, 0, 5)
assert(sx == 10 and sz == 106, "in the middle the nearest wall is north or south: south on a tie")
sx, sz = spawn(150, 20, 5)
assert(sx == 150 and sz == 20, "already outside stays")
sx, sz = spawn(200, 20, 5)
assert(sx == 156 and sz == 20, "far outside is brought back to the deepest spawn row")
sx, sz = spawn(30, 400, 5)
assert(sx == 30 and sz == 111, "same on the other axis")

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

print("Arena ok")
