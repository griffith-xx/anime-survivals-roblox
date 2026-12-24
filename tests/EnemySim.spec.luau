local EnemySim = require("../src/ReplicatedStorage/Shared/EnemySim")
local speeds = { 4 }

local function one(x: number, z: number)
	local s = EnemySim.new(4)
	EnemySim.spawn(s, 1, x, z, 10)
	return s
end

local strong = EnemySim.new(4)
EnemySim.spawn(strong, 1, 2, 0, 10)
EnemySim.spawn(strong, 1, 8, 0, 90)
EnemySim.spawn(strong, 5, 1, 0, 500) -- a kind to leave out
EnemySim.spawn(strong, 1, 60, 0, 999) -- out of range
assert(EnemySim.toughest(strong, 0, 0, 20, 5) == 2, "the most Hp in range, the skipped kind left out")
assert(EnemySim.toughest(strong, 200, 0, 20) == nil, "none in range")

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
-- a shooter stands still for the whole attack and lets go of its arrow once, at the release time
local sh = EnemySim.new(4)
EnemySim.spawn(sh, 3, 10, 0, 10)
EnemySim.spawn(sh, 1, 10, 5, 10)
local rolls = { 0 } -- the start; the aim is the nearest target, not a roll
local function random(): number
	return table.remove(rolls, 1) or 1
end
local started, shots = EnemySim.attack(sh, 3, 0.1, 0.5, 1.6, 1.1, random, { 0 }, { 0 }, 1, 100)
assert(#started == 2 and started[1] == sh.ids[1], "only the shooter starts an attack")
assert(math.abs(started[2] - math.pi) < 1e-9 and #shots == 0, "it aims at the target first and does not shoot yet")
EnemySim.step(sh, 0.5, { 0 }, { 0 }, 1, { 4, 4, 4 }, 0.5)
assert(sh.xs[1] == 10 and sh.xs[2] < 10, "an attacking shooter stands still while a chaser walks")

local count, firedAt = 0, 0
for tick = 1, 20 do
	local _, arrows = EnemySim.attack(sh, 3, 0.1, 0.5, 1.6, 1.1, random, { 0 }, { 0 }, 1, 100)
	if #arrows > 0 then
		count += 1
		firedAt = tick
		assert(
			arrows[1] == 10 and arrows[2] == 0 and arrows[3] == started[2],
			"the arrow leaves where and how it aimed"
		)
	end
end
assert(count == 1 and (firedAt == 11 or firedAt == 12), "one arrow, 1.1 s into the attack")
EnemySim.step(sh, 0.5, { 0 }, { 0 }, 1, { 4, 4, 4 }, 0.5)
assert(sh.xs[1] < 10, "it walks again after the attack")

-- the aim is the target nearest to that shooter, and nothing starts without a target
local aimSim = EnemySim.new(2)
EnemySim.spawn(aimSim, 3, 10, 0, 10)
local aimStarted = EnemySim.attack(aimSim, 3, 0.1, 0.5, 1.6, 1.1, function()
	return 0
end, { 30, 12 }, { 0, 10 }, 2, 100)
assert(math.abs(aimStarted[2] - math.atan2(10, 2)) < 1e-9, "it aims at the nearer of two targets, not the first")
local idleSim = EnemySim.new(2)
EnemySim.spawn(idleSim, 3, 10, 0, 10)
local idleStarted = EnemySim.attack(idleSim, 3, 0.1, 0.5, 1.6, 1.1, function()
	return 0
end, {}, {}, 0, 100)
assert(#idleStarted == 0, "no attack starts when there is no target")
local onSim = EnemySim.new(2)
EnemySim.spawn(onSim, 3, 5, 5, 10)
local onStarted = EnemySim.attack(onSim, 3, 0.1, 0.5, 1.6, 1.1, function()
	return 0
end, { 5 }, { 5 }, 1, 100)
assert(onStarted[2] == onStarted[2], "a target on the shooter still gives a real angle, not NaN")

-- an attack starts only when the nearest target is within reach: the arrow would fall short of a farther one
local reachSim = EnemySim.new(2)
EnemySim.spawn(reachSim, 3, 40, 0, 10)
local function reachStart(reach: number): number
	local list = EnemySim.attack(reachSim, 3, 0.1, 0.5, 1.6, 1.1, function()
		return 0
	end, { 0, 200 }, { 0, 0 }, 2, reach)
	return #list
end
assert(reachStart(30) == 0, "a target 40 studs off is out of a reach of 30: no attack starts")
assert(reachSim.holds[1] == 0, "and the shooter is not held")
assert(reachStart(40) == 2, "a target exactly at the reach is in reach")

local mv = EnemySim.new(4)
EnemySim.spawn(mv, 3, 0, 0, 1)
EnemySim.spawn(mv, 3, 5, 0, 1)
mv.holds[2], mv.aims[2] = 1, 2
EnemySim.remove(mv, 1)
assert(mv.holds[1] == 1 and mv.aims[1] == 2, "swap-remove moves the attack with its enemy")

-- a swing hits everything in range inside the arc, centred on its angle
local arc = EnemySim.new(8)
for _, p in { { 5, 0 }, { 0, 5 }, { -5, 0 }, { 4, 3 }, { 20, 0 }, { 0, -5 } } do
	EnemySim.spawn(arc, 1, p[1], p[2], 10)
end
local function inArc(angle: number, degrees: number): string
	local found = {}
	local n = EnemySim.inArc(arc, 0, 0, 10, angle, math.rad(degrees) / 2, found)
	return table.concat(found, " ", 1, n)
end
assert(inArc(0, 120) == "1 4", "only the enemies ahead and in range, none behind or to the side")
assert(inArc(0, 200) == "1 2 4 6", "an arc past 180 degrees reaches a little behind the sides")
assert(inArc(math.pi, 120) == "3", "the arc turns with the angle, also across -pi and pi")

-- addInCircle: everyone within the radius, appended after what is already there, none twice.
local circle = EnemySim.new(8)
for _, x in { 0, 1, 2, 5 } do
	EnemySim.spawn(circle, 1, x, 0, 10)
end
local seen = { [1] = true }
local found2: { number } = { 1 }
local n2 = EnemySim.addInCircle(circle, 1, 0, 1.5, found2, 1, seen)
assert(
	n2 == 3 and found2[2] == 2 and found2[3] == 3,
	"indices 2 and 3 are within 1.5 of x = 1, index 1 was already seen"
)
assert(EnemySim.addInCircle(circle, 1, 0, 1.5, found2, n2, seen) == n2, "a second call adds nobody again")

-- clamp: everyone ends inside the arena limit, a push in progress is left alone
local edge = EnemySim.new(8)
for _, p in { { 200, 0 }, { -300, 50 }, { 10, -400 }, { 5, 5 } } do
	EnemySim.spawn(edge, 1, p[1], p[2], 10)
end
EnemySim.knock(edge, 1, 1, 0, 10, 1)
local pushSpeed, pushSeconds = edge.kvx[1], edge.kbs[1]
EnemySim.clamp(edge, 146, 101)
assert(edge.xs[1] == 146 and edge.zs[1] == 0, "east past the limit")
assert(edge.xs[2] == -146 and edge.zs[2] == 50, "west past the limit")
assert(edge.xs[3] == 10 and edge.zs[3] == -101, "south past the limit")
assert(edge.xs[4] == 5 and edge.zs[4] == 5, "inside stays")
assert(edge.kvx[1] == pushSpeed and edge.kbs[1] == pushSeconds, "clamp does not touch a push")

-- addChain: each jump goes to the nearest enemy not yet hit, within range of the last one.
do
	local s = EnemySim.new(8)
	for _, x in { 0, 3, 5, 12, 40 } do
		EnemySim.spawn(s, 1, x, 0, 10)
	end
	local out, hit = { 1 }, { [1] = true }
	local n = EnemySim.addChain(s, 1, 6, 8, out, 1, hit)
	assert(n == 4 and table.concat(out, " ") == "1 2 3 4", "3 then 5 then 12; 40 is too far to jump to")
	out, hit = { 1 }, { [1] = true, [2] = true }
	n = EnemySim.addChain(s, 1, 1, 8, out, 1, hit)
	assert(n == 2 and out[2] == 3, "an enemy already hit is jumped over, and jumps are limited")
end

-- A runner goes straight past its target, a freeze holds it without using up its run, and it is spent at the end.
local run = EnemySim.new(8)
EnemySim.spawn(run, 1, -10, 0, 5)
EnemySim.rush(run, 1, 20, 0, 1)
EnemySim.step(run, 0.5, { -10 }, { 5 }, 1, { 4 }, 0.5)
assert(run.xs[1] == 0 and run.zs[1] == 0, "a runner does not turn to its target")
EnemySim.slow(run, 1, 1, 1)
EnemySim.step(run, 1, { -10 }, { 5 }, 1, { 4 }, 0.5)
assert(run.xs[1] == 0 and run.rleft[1] == 0.5, "a frozen runner keeps its run")
assert(#EnemySim.removeSpent(run, 100, 100) == 0, "still running")
EnemySim.step(run, 0.5, { -10 }, { 5 }, 1, { 4 }, 0.5)
assert(run.xs[1] == 10 and #EnemySim.removeSpent(run, 100, 100) == 1 and run.count == 0, "spent at the end of its run")
EnemySim.spawn(run, 1, 100, 0, 5)
EnemySim.rush(run, 1, 20, 0, 9)
assert(#EnemySim.removeSpent(run, 100, 100) == 1, "a runner at the edge is spent")

-- Room for a set piece: the farthest of the kinds that may go, and no other.
local room = EnemySim.new(8)
local near = EnemySim.spawn(room, 1, 1, 0, 5)
EnemySim.spawn(room, 1, 50, 0, 5)
local boss = EnemySim.spawn(room, 6, 90, 0, 5)
EnemySim.spawn(room, 1, -80, 0, 5)
assert(#EnemySim.removeFarthest(room, { 0 }, { 0 }, 1, 2, { [1] = true }) == 2, "two taken")
assert(room.count == 2, "two left")
assert(room.ids[1] == near and room.ids[2] == boss, "the near one and the miniboss stay")

print("EnemySim ok")

-- pickRandom: k distinct entries of the first n come to the front, never more than n, none from past n
do
	local rng = math.random
	for _ = 1, 200 do
		local idx = { 1, 2, 3, 4, 5, 99 }
		local k = EnemySim.pickRandom(idx, 5, 3, rng)
		assert(k == 3, "picks the count asked for")
		assert(idx[1] ~= idx[2] and idx[2] ~= idx[3] and idx[1] ~= idx[3], "picks are distinct")
		for i = 1, 3 do
			assert(idx[i] >= 1 and idx[i] <= 5, "never picks past n")
		end
	end
	assert(EnemySim.pickRandom({ 7, 8 }, 2, 5, rng) == 2, "fewer than asked returns all of them")
	assert(EnemySim.pickRandom({}, 0, 3, rng) == 0, "nothing to pick")
end

-- aimAhead: the nearest enemy inside the cone ahead; one behind is never chosen
do
	local s2 = EnemySim.new(8)
	EnemySim.spawn(s2, 1, -2, 0, 10) -- nearer, but behind
	EnemySim.spawn(s2, 1, 10, 3, 10)
	EnemySim.spawn(s2, 1, 4, 0, 10)
	local dx, dz = EnemySim.aimAhead(s2, 0, 0, 20, 1, 0, math.rad(90))
	assert(dx and math.abs(dx - 1) < 1e-9 and math.abs(dz) < 1e-9, "the nearest ahead is at (4, 0)")
	local s3 = EnemySim.new(4)
	EnemySim.spawn(s3, 1, -3, 0, 10) -- directly behind
	assert(EnemySim.aimAhead(s3, 0, 0, 20, 1, 0, math.rad(90)) == nil, "never locks onto one behind")
	local s4 = EnemySim.new(4)
	EnemySim.spawn(s4, 1, 30, 0, 10)
	assert(EnemySim.aimAhead(s4, 0, 0, 20, 1, 0, math.rad(90)) == nil, "out of range is not locked")
	local s5 = EnemySim.new(4)
	EnemySim.spawn(s5, 1, 3, 4, 10) -- 53 degrees off
	assert(EnemySim.aimAhead(s5, 0, 0, 20, 1, 0, math.rad(45)) == nil, "outside a narrow cone")
	local ux, uz = EnemySim.aimAhead(s5, 0, 0, 20, 1, 0, math.rad(60))
	assert(ux and math.abs(ux - 0.6) < 1e-9 and math.abs(uz - 0.8) < 1e-9, "inside a wider cone, unit vector to it")
end
