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

-- The slide covers exactly the distance, whatever the step size.
local sim = field({ 1, 10, 0 })
EnemySim.knock(sim, 1, 1, 0, 6, 0.25)
run(sim, 0.25, 0.07)
assert(
	math.abs(sim.xs[1] - 16) < 1e-9 and math.abs(sim.zs[1]) < 1e-9,
	"the slide covers exactly the distance whatever the step size"
)

-- A pushed enemy does not walk; afterwards it does.
sim = field({ 1, 10, 0 })
EnemySim.knock(sim, 1, 1, 0, 6, 0.25)
run(sim, 0.1, 0.01)
assert(sim.xs[1] > 10, "while pushed it moves away, it does not walk toward the target")
run(sim, 0.15, 0.01)
local after = sim.xs[1]
run(sim, 0.5, 0.05)
assert(sim.xs[1] < after, "after the slide it walks toward the target again")

-- A long dt ends the slide at the distance.
sim = field({ 1, 10, 0 })
EnemySim.knock(sim, 1, 1, 0, 6, 0.25)
EnemySim.step(sim, 5, { 0 }, { 0 }, 1, speeds, 0.5)
assert(math.abs(sim.xs[1] - 16) < 1e-9, "a long dt ends the slide at the distance, not past it")

-- knockAway: direction away from the point, bosses stay.
sim = field({ 1, 3, 4 }, { 2, 0, 5 })
local idx = { 1, 2 }
EnemySim.knockAway(sim, idx, 2, 0, 0, 5, 0.25, { [2] = true })
assert(sim.kbs[1] > 0 and sim.kbs[2] == 0, "bosses are not pushed")
EnemySim.step(sim, 0.25, { 100 }, { 100 }, 1, speeds, 0.5)
assert(
	math.abs(sim.xs[1] - 6) < 1e-9 and math.abs(sim.zs[1] - 8) < 1e-9,
	"pushed along the line from the point through the enemy: (3, 4) by 5 is (6, 8)"
)
assert(sim.xs[2] > 0, "the boss walked on toward the target, so it was not held")

-- Every kind of the immune set stays put: Death (4) is as heavy as a boss (2).
sim = field({ 1, 3, 0 }, { 2, 4, 0 }, { 4, 5, 0 })
EnemySim.knockAway(sim, { 1, 2, 3 }, 3, 0, 0, 5, 0.25, { [2] = true, [4] = true })
assert(sim.kbs[1] > 0 and sim.kbs[2] == 0 and sim.kbs[3] == 0, "bosses and Death are not pushed")

-- An enemy exactly on the point goes along +x, never NaN.
sim = field({ 1, 2, 2 })
EnemySim.knockAway(sim, { 1 }, 1, 2, 2, 5, 0.25, { [2] = true })
EnemySim.step(sim, 0.25, { 100 }, { 100 }, 1, speeds, 0.5)
assert(sim.xs[1] == sim.xs[1] and sim.zs[1] == sim.zs[1], "no NaN")
assert(math.abs(sim.xs[1] - 7) < 1e-9 and sim.zs[1] == 2, "an enemy on the point goes along +x")

-- A push of no distance changes nothing: the enemy keeps walking, it is not held for the push time.
sim = field({ 1, 10, 0 })
EnemySim.knock(sim, 1, 1, 0, 0, 0.25)
assert(sim.kbs[1] == 0, "knock with distance 0 starts no push")
EnemySim.knockAway(sim, { 1 }, 1, 0, 0, 0, 0.25, { [2] = true })
assert(sim.kbs[1] == 0, "knockAway with distance 0 starts no push")
run(sim, 0.25, 0.05)
assert(sim.xs[1] < 10, "so the enemy walks toward the target at once")

-- With no target the sim stands still, a push included: a paused run does not slide (MISTAKE.md 8).
sim = field({ 1, 10, 0 })
EnemySim.knock(sim, 1, 1, 0, 6, 0.25)
EnemySim.step(sim, 0.1, {}, {}, 0, speeds, 0.5)
assert(sim.xs[1] == 10 and sim.kbs[1] == 0.25, "no target: neither position nor push time moves")

-- A push beats an attack stand and a crowd hold: a shooter in its attack or a boxed-in enemy still slides.
sim = field({ 1, 10, 0 }, { 3, 20, 0 })
sim.holds[2] = 1
EnemySim.knock(sim, 1, 1, 0, 6, 0.25)
EnemySim.knock(sim, 2, 1, 0, 6, 0.25)
EnemySim.step(sim, 0.25, { 0 }, { 0 }, 1, speeds, 0.5, { 5, 0 }, 3)
assert(math.abs(sim.xs[1] - 16) < 1e-9, "a boxed-in enemy slides the whole distance")
assert(math.abs(sim.xs[2] - 26) < 1e-9 and sim.holds[2] == 1, "an attacking one slides too and keeps its stand time")

-- remove carries the push, spawn starts without one.
sim = field({ 1, 10, 0 }, { 1, 20, 0 })
EnemySim.knock(sim, 2, 1, 0, 6, 0.25)
EnemySim.remove(sim, 1)
assert(sim.count == 1 and sim.kbs[1] > 0, "the last enemy's push moved into the freed slot")
run(sim, 0.25, 0.05)
assert(math.abs(sim.xs[1] - 26) < 1e-9, "and it still slides the full distance")
EnemySim.spawn(sim, 1, 5, 0, 10)
assert(sim.kbs[2] == 0, "a new enemy starts without a push")

print("Knockback ok")
