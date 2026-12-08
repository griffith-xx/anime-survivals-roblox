local EnemySim = require("../src/ReplicatedStorage/Shared/EnemySim")
local speeds = { 4 }

local function one(x: number, z: number)
	local s = EnemySim.new(4)
	EnemySim.spawn(s, 1, x, z, 10)
	return s
end

local sim = EnemySim.new(2)
assert(EnemySim.spawn(sim, 1, 0, 0, 10) == 1 and EnemySim.spawn(sim, 1, 5, 5, 10) == 2)
assert(sim.count == 2 and EnemySim.spawn(sim, 1, 0, 0, 10) == nil)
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

local big = EnemySim.new(200)
for i = 1, 200 do
	EnemySim.spawn(big, 1, i, -i, 10)
end
local t0 = os.clock()
for _ = 1, 1000 do
	EnemySim.step(big, 1 / 15, { 0, 50, -50 }, { 0, 0, 0 }, 3, speeds, 2.5)
end
local avgMs = os.clock() - t0 -- 1000 steps: seconds elapsed equals ms per step
print(`EnemySim 200 enemies: {avgMs} ms/step`)
assert(avgMs < 2)
local near = EnemySim.new(4)
EnemySim.spawn(near, 1, 0, 0, 10)
EnemySim.spawn(near, 1, 3, 0, 10)
EnemySim.spawn(near, 1, 3.01, 0, 10)
assert(EnemySim.countWithin(near, 0, 0, 3) == 2) -- boundary is inclusive
assert(EnemySim.countWithin(near, 100, 100, 3) == 0)

local r = EnemySim.new(4)
for k = 1, 4 do
	EnemySim.spawn(r, 1, k, 0, 10) -- ids 1..4
end
EnemySim.remove(r, 1)
assert(r.count == 3 and r.ids[1] == 4 and r.xs[1] == 4 and r.hps[1] == 10 and r.ids[4] == nil)

-- several kills from one shot: removing in descending index order keeps every survivor
r = EnemySim.new(6)
for k = 1, 6 do
	EnemySim.spawn(r, 1, k, 0, 10)
end
for _, i in { 5, 3, 1 } do
	EnemySim.remove(r, i)
end
local left = {}
for i = 1, r.count do
	left[r.ids[i]] = r.xs[i]
end
assert(r.count == 3 and left[2] == 2 and left[4] == 4 and left[6] == 6)

-- ids stay in u16, never collide with a live id, even past 65535 spawns
local w = EnemySim.new(3)
local live = {}
for _ = 1, 70000 do
	if w.count == 3 then
		live[w.ids[1]] = nil
		EnemySim.remove(w, 1)
	end
	local id = assert(EnemySim.spawn(w, 1, 0, 0, 1))
	assert(id >= 1 and id <= 65535 and not live[id])
	live[id] = true
end

local d = EnemySim.new(2)
EnemySim.spawn(d, 1, 0, 0, 10)
assert(EnemySim.damage(d, 1, 4) == false and d.hps[1] == 6)
assert(EnemySim.damage(d, 1, 6) == true)

local q = EnemySim.new(8)
for _, x in { 3, 1, 50, 2 } do
	EnemySim.spawn(q, 1, x, 0, 10)
end
local out = {}
assert(EnemySim.nearest(q, 0, 0, 10, 2, out) == 2 and out[1] == 2 and out[2] == 4) -- x=1 then x=2
assert(EnemySim.nearest(q, 0, 0, 10, 9, out) == 3) -- k larger than what is in range
assert(EnemySim.nearest(q, 0, 0, 3, 1, out) == 1 and out[1] == 2 and EnemySim.nearest(q, 999, 0, 10, 3, out) == 0)
assert(EnemySim.nearest(EnemySim.new(1), 0, 0, 10, 3, out) == 0) -- empty sim

-- an enemy overlapped by crowdLimit others cannot advance; a free one still does
s = EnemySim.new(4)
EnemySim.spawn(s, 1, 10, 0, 10)
EnemySim.spawn(s, 1, 20, 0, 10)
EnemySim.step(s, 0.5, { 0 }, { 0 }, 1, speeds, 0.5, { 2, 1 }, 2)
assert(s.xs[1] == 10 and s.xs[2] == 18)
local w2 = EnemySim.new(4)
EnemySim.spawn(w2, 1, 1, 0, 10)
EnemySim.spawn(w2, 2, 3, 0, 10)
EnemySim.spawn(w2, 2, 3.01, 0, 10)
assert(EnemySim.sumWithin(w2, 0, 0, 3, { 1, 10 }) == 11)
assert(EnemySim.sumWithin(w2, 100, 100, 3, { 1, 10 }) == 0)
assert(EnemySim.nearAny(0, 0, { 100, 100, 3, 0 }, 3) and not EnemySim.nearAny(0, 0, { 4, 0 }, 3))
assert(not EnemySim.nearAny(0, 0, {}, 3))
-- w2: kind 1 at x=1, kind 2 at x=3
assert(EnemySim.sumWithin(w2, 0, 0, 3, { 1, 10 }, { -2, 0 }, 3, 2) == 12) -- only the one at x=1 is buffed
print("EnemySim ok")
