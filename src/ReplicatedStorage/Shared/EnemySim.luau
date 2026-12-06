--!strict

-- Enemies as parallel arrays. Live enemies occupy indices 1..count.

export type Sim = {
	count: number,
	capacity: number,
	ids: { number },
	kinds: { number },
	xs: { number },
	zs: { number },
	nextId: number,
}

local EnemySim = {}

function EnemySim.new(capacity: number): Sim
	assert(capacity <= 65535, "EnemySim capacity must fit a u16 id")
	return { count = 0, capacity = capacity, ids = {}, kinds = {}, xs = {}, zs = {}, nextId = 1 }
end

-- Returns the new enemy's id, or nil when the sim is full.
function EnemySim.spawn(sim: Sim, kind: number, x: number, z: number): number?
	if sim.count >= sim.capacity then
		return nil
	end
	local i = sim.count + 1
	local id = sim.nextId
	sim.count = i
	sim.nextId = id + 1
	sim.ids[i], sim.kinds[i], sim.xs[i], sim.zs[i] = id, kind, x, z
	return id
end

-- Each enemy walks toward its nearest target and never ends closer than stopRadius.
function EnemySim.step(
	sim: Sim,
	dt: number,
	tx: { number },
	tz: { number },
	targetCount: number,
	speeds: { number },
	stopRadius: number
)
	if targetCount == 0 then
		return
	end
	local xs, zs, kinds = sim.xs, sim.zs, sim.kinds
	local stopSq = stopRadius * stopRadius
	for i = 1, sim.count do
		local x, z = xs[i], zs[i]
		local bestDx, bestDz, bestSq = 0, 0, math.huge
		for t = 1, targetCount do
			local dx, dz = tx[t] - x, tz[t] - z
			local sq = dx * dx + dz * dz
			if sq < bestSq then
				bestDx, bestDz, bestSq = dx, dz, sq
			end
		end
		if bestSq > stopSq then
			local dist = math.sqrt(bestSq)
			local travel = math.min(speeds[kinds[i]] * dt, dist - stopRadius)
			xs[i], zs[i] = x + bestDx / dist * travel, z + bestDz / dist * travel
		end
	end
end

-- Enemies at distance <= radius from (x, z).
function EnemySim.countWithin(sim: Sim, x: number, z: number, radius: number): number
	local xs, zs = sim.xs, sim.zs
	local radiusSq = radius * radius
	local n = 0
	for i = 1, sim.count do
		local dx, dz = xs[i] - x, zs[i] - z
		if dx * dx + dz * dz <= radiusSq then
			n += 1
		end
	end
	return n
end

return EnemySim
