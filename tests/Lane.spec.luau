local EnemySim = require("../src/ReplicatedStorage/Shared/EnemySim")

-- kind, x, z
local function field(...)
	local sim = EnemySim.new(8)
	for _, e in { ... } do
		EnemySim.spawn(sim, e[1], e[2], e[3], 10)
	end
	return sim
end

local function lane(sim, x, z, dx, dz, length, halfWidth)
	local out = {}
	local n = EnemySim.addInLane(sim, x, z, dx, dz, length, halfWidth, out, 0, {})
	table.sort(out)
	return n, out
end

-- a lane along +x from the origin, 10 long and 2 wide (half width 1)
local sim = field({ 1, 5, 0 }, { 1, 5, 2 }, { 1, 12, 0 }, { 1, -3, 0 }, { 1, 10, 1 }, { 1, 5, -0.9 })
local n, got = lane(sim, 0, 0, 1, 0, 10, 1)
assert(
	n == 3 and got[1] == 1 and got[2] == 5 and got[3] == 6,
	"in the lane: ahead, within the width, up to the very end"
)

-- aimed along a diagonal, the lane is measured along that direction
sim = field({ 1, 6, 8 }, { 1, 8, 6 }, { 1, 0, 11 })
n, got = lane(sim, 0, 0, 0.6, 0.8, 10, 0.5)
assert(
	n == 1 and got[1] == 1,
	"(6, 8) lies 10 along (0.6, 0.8) and on its line; (8, 6) is 2.8 off it; (0, 11) is too far"
)

-- an origin that is not (0, 0)
sim = field({ 1, 12, 7 }, { 1, 12, 9 })
n, got = lane(sim, 10, 7, 1, 0, 5, 1)
assert(n == 1 and got[1] == 1, "the lane starts at the given point")

-- seen: one already counted is skipped, new ones are marked
sim = field({ 1, 3, 0 }, { 1, 4, 0 })
local out, seen = {}, { [1] = true }
n = EnemySim.addInLane(sim, 0, 0, 1, 0, 10, 1, out, 0, seen)
assert(n == 1 and out[1] == 2 and seen[2], "an enemy already seen is not added twice")

-- carryAlong: each enemy is carried along the shot to the end of the lane, keeping its side; bosses stay
sim = field({ 1, 5, 1 }, { 2, 6, 1 }, { 1, 12, 0 }, { 1, 3, -1 })
EnemySim.carryAlong(sim, { 1, 2, 3, 4 }, 4, 0, 0, 1, 0, 12, 0.25, { [2] = true })
assert(sim.kbs[1] > 0 and sim.kbs[2] == 0, "bosses are not carried")
assert(sim.kbs[3] == 0, "one already at the end of the lane has no distance to go, so no push")
EnemySim.step(sim, 0.25, { 100 }, { 100 }, 1, { 4, 4 }, 0.5)
assert(math.abs(sim.xs[1] - 12) < 1e-9 and math.abs(sim.zs[1] - 1) < 1e-9, "(5, 1) ends at the end of the lane (12, 1)")
assert(math.abs(sim.xs[4] - 12) < 1e-9 and math.abs(sim.zs[4] + 1) < 1e-9, "a nearer one goes farther, to the same end")

-- the same along a diagonal: the end is measured along the shot from the shot's origin
sim = field({ 1, 6, 8 })
EnemySim.carryAlong(sim, { 1 }, 1, 0, 0, 0.6, 0.8, 20, 0.25, { [2] = true })
EnemySim.step(sim, 0.25, { 100 }, { 100 }, 1, { 4, 4 }, 0.5)
assert(
	math.abs(sim.xs[1] - 12) < 1e-9 and math.abs(sim.zs[1] - 16) < 1e-9,
	"(6, 8) is 10 along (0.6, 0.8); to 20 along is (12, 16)"
)

print("Lane ok")
