local EnemySim = require("../src/ReplicatedStorage/Shared/EnemySim")

local speeds = { 4, 4 }

local function field(...)
	local sim = EnemySim.new(8)
	for _, e in { ... } do
		EnemySim.spawn(sim, e[1], e[2], e[3], 10)
	end
	return sim
end

-- Walks the sim in dt chunks for `seconds`; the target stays at (0, 0).
local function run(sim, seconds: number, dt: number)
	local left = seconds
	while left > 1e-12 do
		local d = math.min(dt, left)
		EnemySim.step(sim, d, { 0 }, { 0 }, 1, speeds, 0.5)
		left -= d
	end
end

-- A slowed enemy walks at (1 - strength) of its speed, then at full speed once the time is over.
local sim = field({ 1, 100, 0 }, { 1, 100, 0 })
EnemySim.slow(sim, 1, 0.5, 1)
run(sim, 1, 0.1)
assert(math.abs(sim.xs[1] - 98) < 1e-9, "slowed 0.5 for 1 s: walked 2 studs, got " .. tostring(100 - sim.xs[1]))
assert(math.abs(sim.xs[2] - 96) < 1e-9, "an unslowed enemy walked 4 studs in the same second")
run(sim, 1, 0.1)
assert(math.abs(sim.xs[1] - 94) < 1e-9, "after the slow ended it walks at full speed")
assert(sim.slows[1] == 0 or sim.slows[1] < 1e-9, "the slow timer ran out")

-- The slow ages while the enemy is pushed, not only while it walks.
sim = field({ 1, 100, 0 })
EnemySim.slow(sim, 1, 0.5, 0.2)
EnemySim.knock(sim, 1, 1, 0, 2, 0.25)
run(sim, 0.25, 0.05)
assert(sim.slows[1] < 1e-9, "a pushed enemy's slow still ages")

-- Bosses, minibosses and Death (the immune kinds) are never slowed.
sim = field({ 1, 10, 0 }, { 2, 20, 0 })
EnemySim.slowAll(sim, { 1, 2 }, 2, 0.5, 2, { [2] = true })
assert(sim.slows[1] == 2 and sim.slow[1] == 0.5, "kind 1 is slowed")
assert(sim.slows[2] == 0 and sim.slow[2] == 0, "kind 2 is immune")

-- A new slow does not weaken or shorten one that is running.
sim = field({ 1, 10, 0 })
EnemySim.slow(sim, 1, 0.5, 2)
EnemySim.slow(sim, 1, 0.3, 5)
assert(sim.slow[1] == 0.5 and sim.slows[1] == 5, "weaker but longer: keeps the strength, takes the time")
EnemySim.slow(sim, 1, 0.8, 0.5)
assert(sim.slow[1] == 0.8 and sim.slows[1] == 5, "stronger but shorter: takes the strength, keeps the time")

-- Removing an enemy moves the last one into its place with its own slow.
sim = field({ 1, 10, 0 }, { 1, 20, 0 })
EnemySim.slow(sim, 2, 0.4, 3)
EnemySim.remove(sim, 1)
assert(sim.count == 1 and sim.slow[1] == 0.4 and sim.slows[1] == 3, "the moved enemy keeps its slow")
assert(sim.slow[2] == nil and sim.slows[2] == nil, "the freed slot is cleared")
EnemySim.spawn(sim, 1, 5, 5, 10)
assert(sim.slow[2] == 0 and sim.slows[2] == 0, "a new enemy starts unslowed")

-- farthest: farthest first among those in range; fewer than k when fewer are in range.
sim = field({ 1, 5, 0 }, { 1, 10, 0 }, { 1, 20, 0 }, { 1, 50, 0 })
local out = {}
local n = EnemySim.farthest(sim, 0, 0, 30, 2, out)
assert(n == 2 and sim.xs[out[1]] == 20 and sim.xs[out[2]] == 10, "the two farthest within 30 are 20 then 10")
out = {}
n = EnemySim.farthest(sim, 0, 0, 12, 5, out)
assert(n == 2 and sim.xs[out[1]] == 10 and sim.xs[out[2]] == 5, "only those in range, farthest first")
assert(EnemySim.farthest(sim, 0, 0, 1, 3, {}) == 0, "none in range gives 0")

-- drag moves an enemy inward by pull and round by spin, never past the point; an immune kind stays.
sim = field({ 1, 10, 0 }, { 1, 2, 0 }, { 2, 8, 0 }, { 1, 0, 0 })
EnemySim.drag(sim, { 1, 2, 3, 4 }, 4, 0, 0, 3, 1, { [2] = true })
assert(math.abs(sim.xs[1] - 7) < 1e-9 and math.abs(sim.zs[1] + 1) < 1e-9, "from (10, 0): 3 in, 1 round, at (7, -1)")
assert(math.abs(sim.xs[2]) < 1e-9 and math.abs(sim.zs[2] + 1) < 1e-9, "from 2 away a pull of 3 stops at the middle")
assert(sim.xs[3] == 8 and sim.zs[3] == 0, "an immune kind is not dragged")
assert(sim.xs[4] == 0 and sim.zs[4] == 0, "an enemy on the point stays")

-- densest: a member of the thickest group; nil when nothing is in range.
sim = field({ 1, 30, 0 }, { 1, 31, 0 }, { 1, 32, 1 }, { 1, -30, 0 })
local x, z = EnemySim.densest(sim, 0, 0, 40, 5, 8, function(a)
	return a
end)
assert(x ~= nil and x > 0, "picks a member of the cluster at +x")
x, z = EnemySim.densest(sim, 200, 0, 10, 5, 8, function(a)
	return a
end)
assert(x == nil and z == nil, "nothing in range gives nil, nil")
-- with the cluster's spot to avoid it takes the lone enemy; with every sample near an avoided spot, the best of them
local first = function(a)
	return a
end
x = EnemySim.densest(sim, 0, 0, 40, 5, 8, first, { 31, 0 })
assert(x == -30, "avoiding the cluster it picks the lone enemy at -30, got " .. tostring(x))
x = EnemySim.densest(sim, 0, 0, 40, 5, 8, first, { 31, 0, -30, 0 })
assert(x ~= nil and x > 0, "all near an avoided spot: still the cluster, got " .. tostring(x))

-- A freeze (strength 1, Frost Nova) stops the enemy for exactly its time, then it walks again.
sim = field({ 1, 100, 0 }, { 1, 100, 0 })
EnemySim.slow(sim, 1, 1, 1)
assert(EnemySim.frozen(sim, 1) and not EnemySim.frozen(sim, 2), "only the frozen one is frozen")
run(sim, 1, 0.1)
assert(sim.xs[1] == 100, "a frozen enemy does not walk")
assert(not EnemySim.frozen(sim, 1), "the freeze ended on time")
run(sim, 1, 0.1)
assert(math.abs(sim.xs[1] - 96) < 1e-9, "after the freeze it walks at full speed")

-- A freeze replaces a weaker, longer slow and its time; a weaker slow on a frozen enemy changes nothing.
sim = field({ 1, 10, 0 })
EnemySim.slow(sim, 1, 0.3, 5)
EnemySim.slow(sim, 1, 1, 1.2)
assert(sim.slow[1] == 1 and sim.slows[1] == 1.2, "the freeze keeps its own time, not the slow's 5 s")
EnemySim.slow(sim, 1, 0.3, 2)
assert(sim.slow[1] == 1 and sim.slows[1] == 1.2, "a Frost Amulet slow does not lengthen a freeze")
EnemySim.slow(sim, 1, 1, 2)
assert(sim.slows[1] == 2, "a second, longer freeze lengthens it")

-- A frozen enemy hurts no one on contact.
sim = field({ 1, 1, 0 }, { 1, 2, 0 })
EnemySim.slow(sim, 1, 1, 1)
assert(EnemySim.sumWithin(sim, 0, 0, 3, { 5 }) == 5, "only the unfrozen enemy counts for contact damage")

-- A frozen shooter starts no attack, and one already drawing holds its draw until the freeze ends.
sim = field({ 3, 10, 0 }, { 3, 20, 0 })
local always = function()
	return 0
end
EnemySim.slow(sim, 1, 1, 1)
local began = EnemySim.attack(sim, 3, 0.1, 1, 1.6, 1.1, always, { 0 }, { 0 }, 1, 100)
assert(#began == 2 and began[1] == sim.ids[2], "the frozen shooter starts no attack")
EnemySim.slow(sim, 2, 1, 1)
local holdBefore = sim.holds[2]
local _, arrows = EnemySim.attack(sim, 3, 1, 1, 1.6, 1.1, always, { 0 }, { 0 }, 1, 100)
assert(sim.holds[2] == holdBefore and #arrows == 0, "a frozen draw does not go on and lets no arrow go")
