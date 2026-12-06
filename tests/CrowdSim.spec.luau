local EnemySim = require("../src/ReplicatedStorage/Shared/EnemySim")
local SpatialGrid = require("../src/ReplicatedStorage/Shared/SpatialGrid")

-- Same numbers as Config (EnemySim.step, then SpatialGrid separation, every 1/15 s), no Roblox.
local STOP, SEP, MAXN, CELL, SPEED, DT, CROWD = 2.5, 2, 6, 4, 10, 1 / 15, 2

local function run(seconds: number): (number, number, number)
	local sim = EnemySim.new(1024)
	math.randomseed(1)
	for _ = 1, 300 do
		local a, r = math.random() * math.pi * 2, 20 + math.random() * 50
		EnemySim.spawn(sim, 1, math.cos(a) * r, math.sin(a) * r, 20)
	end
	local grid = SpatialGrid.new(CELL)
	local tx, tz = { 0 }, { 0 }
	local msMax = 0
	for _ = 1, math.floor(seconds / DT) do
		local t0 = os.clock()
		EnemySim.step(sim, DT, tx, tz, 1, { SPEED }, STOP, grid.crowd, CROWD)
		SpatialGrid.rebuild(grid, sim.count, sim.xs, sim.zs)
		SpatialGrid.separate(grid, sim.count, sim.xs, sim.zs, SEP, MAXN)
		msMax = math.max(msMax, (os.clock() - t0) * 1000)
	end
	local overlapping = 0
	for i = 1, sim.count do
		for j = i + 1, sim.count do
			if (sim.xs[i] - sim.xs[j]) ^ 2 + (sim.zs[i] - sim.zs[j]) ^ 2 < (SEP * 0.5) ^ 2 then
				overlapping += 1
			end
		end
	end
	return EnemySim.countWithin(sim, 0, 0, 3), overlapping, msMax
end

local near, overlapping, msMax = run(10)
print(`CrowdSim 300 chasers, 10 s: near={near} overlapping pairs={overlapping} tick max={msMax} ms`)
assert(near <= 12, `{near} enemies within 3 studs of the target`)
assert(overlapping == 0, `{overlapping} pairs closer than half a body`)
assert(msMax < 2, `tick took {msMax} ms`)
print("CrowdSim ok")
