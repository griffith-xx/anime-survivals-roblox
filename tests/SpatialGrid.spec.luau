local SpatialGrid = require("../src/ReplicatedStorage/Shared/SpatialGrid")

local function pass(g, n, xs, zs)
	SpatialGrid.rebuild(g, n, xs, zs)
	SpatialGrid.separate(g, n, xs, zs, 2, 6)
end

local g = SpatialGrid.new(4)
local xs, zs = { 0, 1 }, { 0, 0 }
pass(g, 2, xs, zs)
assert(math.abs((xs[2] - xs[1]) - 2) < 1e-9 and zs[1] == 0) -- overlap of 1 is fully resolved in one pass

xs, zs = { 0, 5 }, { 0, 0 }
pass(g, 2, xs, zs)
assert(xs[1] == 0 and xs[2] == 5) -- far apart: untouched

xs, zs = { -1, 1 }, { -3, -3 }
pass(g, 2, xs, zs)
assert(xs[1] == -1 and xs[2] == 1) -- exactly radius apart (d == radius) does not move, across negative cells

-- 20 enemies stacked on one point (Review Focus 3): no NaN, and they spread
xs, zs = {}, {}
for i = 1, 20 do
	xs[i], zs[i] = 7, 7
end
for _ = 1, 40 do
	pass(g, 20, xs, zs)
end
local minD = math.huge
for i = 1, 20 do
	assert(xs[i] == xs[i] and zs[i] == zs[i])
	for j = i + 1, 20 do
		minD = math.min(minD, math.sqrt((xs[i] - xs[j]) ^ 2 + (zs[i] - zs[j]) ^ 2))
	end
end
assert(minD > 1, `stack did not spread: min distance {minD}`)

assert(not pcall(SpatialGrid.separate, g, 0, {}, {}, 5, 6)) -- radius larger than the cell

local big, bx, bz = SpatialGrid.new(4), {}, {}
for i = 1, 1000 do
	bx[i], bz[i] = (i % 40) * 1.2, (i // 40) * 1.2
end
local t0 = os.clock()
for _ = 1, 100 do
	SpatialGrid.rebuild(big, 1000, bx, bz)
	SpatialGrid.separate(big, 1000, bx, bz, 2, 6)
end
local ms = (os.clock() - t0) * 10 -- 100 passes: seconds * 1000 / 100
print(`SpatialGrid 1000 enemies: {ms} ms/pass`)
assert(ms < 4)
print("SpatialGrid ok")
