local EnemySim = require("../src/ReplicatedStorage/Shared/EnemySim")
local speeds = { 4 }

local function one(x: number, z: number)
	local s = EnemySim.new(4)
	EnemySim.spawn(s, 1, x, z)
	return s
end

local sim = EnemySim.new(2)
assert(EnemySim.spawn(sim, 1, 0, 0) == 1 and EnemySim.spawn(sim, 1, 5, 5) == 2)
assert(sim.count == 2 and EnemySim.spawn(sim, 1, 0, 0) == nil)
assert(not pcall(EnemySim.new, 70000))

local s = one(10, 0)
EnemySim.step(s, 0.5, { 0 }, { 0 }, 1, speeds, 0.5)
assert(s.xs[1] == 8 and s.zs[1] == 0) -- speed * dt toward the target

s = one(0, 0)
EnemySim.step(s, 0.5, { 10, -3 }, { 0, 0 }, 2, speeds, 0.5)
assert(s.xs[1] == -2) -- nearest of two targets

s = one(1, 0)
EnemySim.step(s, 1, { 0 }, { 0 }, 1, { 100 }, 0.5)
assert(math.abs(s.xs[1] - 0.5) < 1e-9) -- stops at stopRadius, no overshoot

s = one(10, 5)
EnemySim.step(s, 1, {}, {}, 0, speeds, 0.5)
assert(s.xs[1] == 10 and s.zs[1] == 5) -- no targets (Review Focus 1)

s = one(0, 0)
EnemySim.step(s, 1, { 0 }, { 0 }, 1, speeds, 0.5)
assert(s.xs[1] == 0 and s.zs[1] == 0) -- standing on the target: no NaN

local big = EnemySim.new(300)
for i = 1, 300 do
	EnemySim.spawn(big, 1, i, -i)
end
local t0 = os.clock()
for _ = 1, 1000 do
	EnemySim.step(big, 1 / 15, { 0, 50, -50 }, { 0, 0, 0 }, 3, speeds, 2.5)
end
local avgMs = os.clock() - t0 -- 1000 steps: seconds elapsed equals ms per step
print(`EnemySim 300 enemies: {avgMs} ms/step`)
assert(avgMs < 2)
local near = EnemySim.new(4)
EnemySim.spawn(near, 1, 0, 0)
EnemySim.spawn(near, 1, 3, 0)
EnemySim.spawn(near, 1, 3.01, 0)
assert(EnemySim.countWithin(near, 0, 0, 3) == 2) -- boundary is inclusive
assert(EnemySim.countWithin(near, 100, 100, 3) == 0)
print("EnemySim ok")
