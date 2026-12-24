--!strict

-- Enemies as parallel arrays. Live enemies occupy indices 1..count.

export type Sim = {
	count: number,
	capacity: number,
	ids: { number },
	kinds: { number },
	xs: { number },
	zs: { number },
	hps: { number },
	holds: { number }, -- seconds an attacking enemy still stands
	aims: { number }, -- the angle that attack shoots at
	kvx: { number }, -- push velocity now, studs per second; the push fades to 0 as kbs runs out
	kvz: { number },
	kbs: { number }, -- seconds of push left, 0 for none
	slow: { number }, -- share of walking speed lost while slows > 0 (0 to 1)
	slows: { number }, -- seconds of slow left, 0 for none
	rvx: { number },
	rvz: { number },
	rleft: { number }, -- seconds left of a run in a straight line (rush): 0 walks, under 0 is spent
	nextId: number,
	used: { [number]: boolean },
}

local EnemySim = {}

function EnemySim.new(capacity: number): Sim
	assert(capacity <= 65535, "EnemySim capacity must fit a u16 id")
	return {
		count = 0,
		capacity = capacity,
		ids = {},
		kinds = {},
		xs = {},
		zs = {},
		hps = {},
		holds = {},
		aims = {},
		kvx = {},
		kvz = {},
		kbs = {},
		slow = {},
		slows = {},
		rvx = {},
		rvz = {},
		rleft = {},
		nextId = 1,
		used = {},
	}
end

-- Returns the new enemy's id, or nil when the sim is full. Ids walk a ring 1..65535 and skip live
-- ones, so a freed id comes back only after about 65000 other spawns.
function EnemySim.spawn(sim: Sim, kind: number, x: number, z: number, hp: number): number?
	if sim.count >= sim.capacity then
		return nil
	end
	local id = sim.nextId
	while sim.used[id] do
		id = id % 65535 + 1
	end
	sim.nextId = id % 65535 + 1
	sim.used[id] = true
	local i = sim.count + 1
	sim.count = i
	sim.ids[i], sim.kinds[i], sim.xs[i], sim.zs[i], sim.hps[i] = id, kind, x, z, hp
	sim.holds[i], sim.aims[i] = 0, 0
	sim.kvx[i], sim.kvz[i], sim.kbs[i] = 0, 0, 0
	sim.slow[i], sim.slows[i] = 0, 0
	sim.rvx[i], sim.rvz[i], sim.rleft[i] = 0, 0, 0
	return id
end

-- Swap-remove: the last enemy takes index i. Indices above i are not stable afterwards, so callers
-- removing several enemies go from the highest index down.
function EnemySim.remove(sim: Sim, i: number)
	local last = sim.count
	sim.used[sim.ids[i]] = nil
	sim.ids[i], sim.kinds[i], sim.xs[i], sim.zs[i], sim.hps[i] =
		sim.ids[last], sim.kinds[last], sim.xs[last], sim.zs[last], sim.hps[last]
	sim.ids[last], sim.kinds[last], sim.xs[last], sim.zs[last], sim.hps[last] = nil, nil, nil, nil, nil
	sim.holds[i], sim.aims[i] = sim.holds[last], sim.aims[last]
	sim.holds[last], sim.aims[last] = nil, nil
	sim.kvx[i], sim.kvz[i], sim.kbs[i] = sim.kvx[last], sim.kvz[last], sim.kbs[last]
	sim.kvx[last], sim.kvz[last], sim.kbs[last] = nil, nil, nil
	sim.slow[i], sim.slows[i] = sim.slow[last], sim.slows[last]
	sim.slow[last], sim.slows[last] = nil, nil
	sim.rvx[i], sim.rvz[i], sim.rleft[i] = sim.rvx[last], sim.rvz[last], sim.rleft[last]
	sim.rvx[last], sim.rvz[last], sim.rleft[last] = nil, nil, nil
	sim.count = last - 1
end

-- Lowers HP; true when the enemy is dead. Does not remove it.
function EnemySim.damage(sim: Sim, i: number, amount: number): boolean
	local hp = sim.hps[i] - amount
	sim.hps[i] = hp
	return hp <= 0
end

-- Writes up to k indices of enemies within range of (x, z), nearest first, into out. Returns how many.
function EnemySim.nearest(sim: Sim, x: number, z: number, range: number, k: number, out: { number }): number
	local xs, zs = sim.xs, sim.zs
	local rangeSq = range * range
	local best: { number } = {} -- squared distances, parallel to out
	local n = 0
	for i = 1, sim.count do
		local dx, dz = xs[i] - x, zs[i] - z
		local sq = dx * dx + dz * dz
		if sq <= rangeSq and (n < k or sq < best[n]) then
			local pos = if n < k then n + 1 else n
			while pos > 1 and best[pos - 1] > sq do
				best[pos], out[pos] = best[pos - 1], out[pos - 1]
				pos -= 1
			end
			best[pos], out[pos] = sq, i
			n = math.min(n + 1, k)
		end
	end
	return n
end

-- The index of the enemy with the most Hp within `range` of (x, z), leaving out the kind `skip`; nil when none is.
function EnemySim.toughest(sim: Sim, x: number, z: number, range: number, skip: number?): number?
	local xs, zs, hps = sim.xs, sim.zs, sim.hps
	local rangeSq = range * range
	local best: number? = nil
	for i = 1, sim.count do
		local dx, dz = xs[i] - x, zs[i] - z
		if sim.kinds[i] ~= skip and dx * dx + dz * dz <= rangeSq and (not best or hps[i] > hps[best]) then
			best = i
		end
	end
	return best
end

-- Moves k randomly chosen entries of the first n of idx to the front of idx and returns how many (at most n).
function EnemySim.pickRandom(idx: { number }, n: number, k: number, randomInt: (number, number) -> number): number
	k = math.min(k, n)
	for i = 1, k do
		local j = randomInt(i, n)
		idx[i], idx[j] = idx[j], idx[i]
	end
	return k
end

-- Appends the indices of enemies within radius of (x, z) to out after its first `n` entries, skipping any already in
-- `seen` (index -> true), and marks them seen. Returns the new count.
function EnemySim.addInCircle(
	sim: Sim,
	x: number,
	z: number,
	radius: number,
	out: { number },
	n: number,
	seen: { [number]: boolean }
): number
	local xs, zs = sim.xs, sim.zs
	local radiusSq = radius * radius
	for i = 1, sim.count do
		local dx, dz = xs[i] - x, zs[i] - z
		if dx * dx + dz * dz <= radiusSq and not seen[i] then
			seen[i] = true
			n += 1
			out[n] = i
		end
	end
	return n
end

-- A bolt that jumps (Chain Storm): from enemy `from` (already in out), to the nearest enemy not in `seen` within `range`
-- of the last one, up to `jumps` times. Appends each to out after its first `n` entries, marks it, and returns the new
-- count.
function EnemySim.addChain(
	sim: Sim,
	from: number,
	jumps: number,
	range: number,
	out: { number },
	n: number,
	seen: { [number]: boolean }
): number
	local xs, zs = sim.xs, sim.zs
	for _ = 1, jumps do
		local x, z, bestSq, best = xs[from], zs[from], range * range, nil
		for i = 1, sim.count do
			local dx, dz = xs[i] - x, zs[i] - z
			local sq = dx * dx + dz * dz
			if sq <= bestSq and not seen[i] then
				bestSq, best = sq, i
			end
		end
		if not best then
			break
		end
		from = best
		seen[best] = true
		n += 1
		out[n] = best
	end
	return n
end

-- Like addInCircle for a lane: enemies from (x, z) forward along the unit vector (dx, dz) up to `length`, and no
-- more than `halfWidth` off its line.
function EnemySim.addInLane(
	sim: Sim,
	x: number,
	z: number,
	dx: number,
	dz: number,
	length: number,
	halfWidth: number,
	out: { number },
	n: number,
	seen: { [number]: boolean }
): number
	local xs, zs = sim.xs, sim.zs
	for i = 1, sim.count do
		local rx, rz = xs[i] - x, zs[i] - z
		local along, side = rx * dx + rz * dz, rx * dz - rz * dx
		if along >= 0 and along <= length and math.abs(side) <= halfWidth and not seen[i] then
			seen[i] = true
			n += 1
			out[n] = i
		end
	end
	return n
end

-- The unit direction from (x, z) to the nearest enemy within `range` that is ahead: within `halfAngle` radians of the unit
-- vector (dx, dz). Nothing behind that cone is chosen. Returns nil when there is none.
function EnemySim.aimAhead(sim: Sim, x: number, z: number, range: number, dx: number, dz: number, halfAngle: number)
	local xs, zs = sim.xs, sim.zs
	local cosLimit = math.cos(halfAngle)
	local bestSq, bx, bz = range * range, nil, nil
	for i = 1, sim.count do
		local rx, rz = xs[i] - x, zs[i] - z
		local sq = rx * rx + rz * rz
		if sq > 0 and sq <= bestSq and (rx * dx + rz * dz) / math.sqrt(sq) >= cosLimit then
			bestSq, bx, bz = sq, rx, rz
		end
	end
	if not bx then
		return nil
	end
	local len = math.sqrt(bestSq)
	return bx / len, bz / len
end

-- Writes the indices of enemies within range of (x, z) and within halfAngle radians of angle into out, lowest
-- first. Returns how many.
function EnemySim.inArc(
	sim: Sim,
	x: number,
	z: number,
	range: number,
	angle: number,
	halfAngle: number,
	out: { number }
): number
	local xs, zs = sim.xs, sim.zs
	local rangeSq = range * range
	local ax, az = math.cos(angle), math.sin(angle)
	local minCos = math.cos(halfAngle)
	local n = 0
	for i = 1, sim.count do
		local dx, dz = xs[i] - x, zs[i] - z
		local sq = dx * dx + dz * dz
		if sq <= rangeSq and dx * ax + dz * az >= minCos * math.sqrt(sq) then
			n += 1
			out[n] = i
		end
	end
	return n
end

-- Pushes enemy i along the unit vector (ux, uz): it slides `distance` studs in `seconds`, its speed falling evenly
-- to 0, so it starts at 2 * distance / seconds. EnemySim.step does the sliding. No distance, no push (it would only
-- hold the enemy still for `seconds`).
function EnemySim.knock(sim: Sim, i: number, ux: number, uz: number, distance: number, seconds: number)
	if distance <= 0 then
		return
	end
	local speed = 2 * distance / seconds
	sim.kvx[i], sim.kvz[i], sim.kbs[i] = ux * speed, uz * speed, seconds
end

-- Pushes the first n enemies of idx whose kind is not in `immune` (a set of kinds) away from (x, z). One on the point
-- itself goes along +x.
function EnemySim.knockAway(
	sim: Sim,
	idx: { number },
	n: number,
	x: number,
	z: number,
	distance: number,
	seconds: number,
	immune: { [number]: boolean }
)
	for k = 1, n do
		local i = idx[k]
		if not immune[sim.kinds[i]] then
			local dx, dz = sim.xs[i] - x, sim.zs[i] - z
			local len = math.sqrt(dx * dx + dz * dz)
			if len > 0 then
				EnemySim.knock(sim, i, dx / len, dz / len, distance, seconds)
			else
				EnemySim.knock(sim, i, 1, 0, distance, seconds)
			end
		end
	end
end

-- Drags the first n enemies of idx whose kind is not in `immune` toward (x, z): `pull` studs inward, never past the
-- point, and `spin` studs round it, so they spiral in (a Void Orb, once a tick).
function EnemySim.drag(
	sim: Sim,
	idx: { number },
	n: number,
	x: number,
	z: number,
	pull: number,
	spin: number,
	immune: { [number]: boolean }
)
	local xs, zs = sim.xs, sim.zs
	for k = 1, n do
		local i = idx[k]
		if not immune[sim.kinds[i]] then
			local dx, dz = x - xs[i], z - zs[i]
			local len = math.sqrt(dx * dx + dz * dz)
			if len > 1e-6 then
				local ux, uz = dx / len, dz / len
				local inward, round = math.min(pull, len), math.min(spin, len)
				xs[i], zs[i] = xs[i] + ux * inward - uz * round, zs[i] + uz * inward + ux * round
			end
		end
	end
end

-- True while enemy i is frozen: a slow of strength 1 (Frost Nova). It does not walk, hurt on contact or shoot.
function EnemySim.frozen(sim: Sim, i: number): boolean
	return sim.slows[i] > 0 and sim.slow[i] >= 1
end

-- Slows enemy i to (1 - strength) of its walking speed for `seconds`. A slow already running is not weakened or
-- shortened: the larger strength and the longer time stand. A freeze (strength 1) is exact, so it ends when the
-- weapon that froze it expects: it replaces a weaker slow and its time, and a weaker slow on a frozen enemy is ignored.
function EnemySim.slow(sim: Sim, i: number, strength: number, seconds: number)
	local frozen = EnemySim.frozen(sim, i)
	if strength >= 1 then
		sim.slow[i], sim.slows[i] = 1, if frozen then math.max(sim.slows[i], seconds) else seconds
	elseif frozen then
		return
	elseif sim.slows[i] > 0 then
		sim.slow[i] = math.max(sim.slow[i], strength)
		sim.slows[i] = math.max(sim.slows[i], seconds)
	else
		sim.slow[i], sim.slows[i] = strength, seconds
	end
end

-- Slows the first n enemies of idx whose kind is not in `immune` (bosses and Death are never slowed).
function EnemySim.slowAll(
	sim: Sim,
	idx: { number },
	n: number,
	strength: number,
	seconds: number,
	immune: { [number]: boolean }
)
	for k = 1, n do
		local i = idx[k]
		if not immune[sim.kinds[i]] then
			EnemySim.slow(sim, i, strength, seconds)
		end
	end
end

-- Writes up to k indices of enemies within range of (x, z), farthest first, into out. Returns how many.
function EnemySim.farthest(sim: Sim, x: number, z: number, range: number, k: number, out: { number }): number
	local xs, zs = sim.xs, sim.zs
	local rangeSq = range * range
	local best: { number } = {} -- squared distances, parallel to out
	local n = 0
	for i = 1, sim.count do
		local dx, dz = xs[i] - x, zs[i] - z
		local sq = dx * dx + dz * dz
		if sq <= rangeSq and (n < k or sq > best[n]) then
			local pos = if n < k then n + 1 else n
			while pos > 1 and best[pos - 1] < sq do
				best[pos], out[pos] = best[pos - 1], out[pos - 1]
				pos -= 1
			end
			best[pos], out[pos] = sq, i
			n = math.min(n + 1, k)
		end
	end
	return n
end

-- Takes up to `samples` random enemies within `range` of (x, z) and returns the position of the one with the most enemies
-- within `radius` of it; nil, nil when none is in range. `randomInt(low, high)` decides the sample. With `avoid` (flat
-- x, z pairs: spots already chosen) a sample within `radius` of one of them is taken only when no other sample is, so
-- several meteors spread over several crowds.
function EnemySim.densest(
	sim: Sim,
	x: number,
	z: number,
	range: number,
	radius: number,
	samples: number,
	randomInt: (number, number) -> number,
	avoid: { number }?
): (number?, number?)
	local pool: { number } = {}
	local n = EnemySim.addInCircle(sim, x, z, range, pool, 0, {})
	if n == 0 then
		return nil, nil
	end
	local picked = EnemySim.pickRandom(pool, n, samples, randomInt)
	local bestAt, bestCount = pool[1], -1
	local awayAt, awayCount = nil, -1 -- the best sample not near an avoided spot
	for k = 1, picked do
		local i = pool[k]
		local count = EnemySim.countWithin(sim, sim.xs[i], sim.zs[i], radius)
		if count > bestCount then
			bestAt, bestCount = i, count
		end
		if count > awayCount and not (avoid and EnemySim.nearAny(sim.xs[i], sim.zs[i], avoid, radius)) then
			awayAt, awayCount = i, count
		end
	end
	local at = awayAt or bestAt
	return sim.xs[at], sim.zs[at]
end

-- Carries the first n enemies of idx whose kind is not in `immune` along the unit vector (ux, uz) from (x, z) to
-- `length` along it, each keeping its side, in `seconds`. A nearer one goes farther; all arrive together.
function EnemySim.carryAlong(
	sim: Sim,
	idx: { number },
	n: number,
	x: number,
	z: number,
	ux: number,
	uz: number,
	length: number,
	seconds: number,
	immune: { [number]: boolean }
)
	for k = 1, n do
		local i = idx[k]
		if not immune[sim.kinds[i]] then
			local along = (sim.xs[i] - x) * ux + (sim.zs[i] - z) * uz
			EnemySim.knock(sim, i, ux, uz, length - along, seconds)
		end
	end
end

-- Pulls every enemy back inside the arena: |x| <= limitX and |z| <= limitZ.
function EnemySim.clamp(sim: Sim, limitX: number, limitZ: number)
	local xs, zs = sim.xs, sim.zs
	for i = 1, sim.count do
		xs[i], zs[i] = math.clamp(xs[i], -limitX, limitX), math.clamp(zs[i], -limitZ, limitZ)
	end
end

-- Makes enemy i run at (vx, vz) studs a second for `seconds`, past its targets, and then be spent (removeSpent).
function EnemySim.rush(sim: Sim, i: number, vx: number, vz: number, seconds: number)
	sim.rvx[i], sim.rvz[i], sim.rleft[i] = vx, vz, seconds
end

-- Removes the runners whose run is over, or that reached the edge of what an enemy may stand on. Returns their ids.
function EnemySim.removeSpent(sim: Sim, limitX: number, limitZ: number): { number }
	local ids: { number } = {}
	for i = sim.count, 1, -1 do
		local run = sim.rleft[i]
		if run < 0 or (run > 0 and (math.abs(sim.xs[i]) >= limitX or math.abs(sim.zs[i]) >= limitZ)) then
			table.insert(ids, sim.ids[i])
			EnemySim.remove(sim, i)
		end
	end
	return ids
end

-- Removes the `count` enemies, of the kinds in `kinds`, that are farthest from every target: room for a set piece without
-- going over the most enemies at once. Returns their ids.
function EnemySim.removeFarthest(
	sim: Sim,
	tx: { number },
	tz: { number },
	targetCount: number,
	count: number,
	kinds: { [number]: boolean }
): { number }
	local found: { { i: number, away: number } } = {}
	for i = 1, sim.count do
		if kinds[sim.kinds[i]] then
			local away = math.huge
			for t = 1, targetCount do
				local dx, dz = tx[t] - sim.xs[i], tz[t] - sim.zs[i]
				away = math.min(away, dx * dx + dz * dz)
			end
			table.insert(found, { i = i, away = away })
		end
	end
	table.sort(found, function(a, b)
		return a.away > b.away
	end)
	local chosen: { number } = {}
	for k = 1, math.min(count, #found) do
		table.insert(chosen, found[k].i)
	end
	-- Highest index first: swap-remove moves the last enemy into the freed slot.
	table.sort(chosen, function(a, b)
		return a > b
	end)
	local ids: { number } = {}
	for _, i in chosen do
		table.insert(ids, sim.ids[i])
		EnemySim.remove(sim, i)
	end
	return ids
end

-- Each enemy walks toward its nearest target and never ends closer than stopRadius. An attacking one stands.
-- A pushed one slides instead of walking until the push is over.
function EnemySim.step(
	sim: Sim,
	dt: number,
	tx: { number },
	tz: { number },
	targetCount: number,
	speeds: { number },
	stopRadius: number,
	crowd: { number }?,
	crowdLimit: number?
)
	if targetCount == 0 then
		return
	end
	local xs, zs, kinds = sim.xs, sim.zs, sim.kinds
	local stopSq = stopRadius * stopRadius
	for i = 1, sim.count do
		local x, z = xs[i], zs[i]
		local slows = sim.slows[i]
		if slows > 0 then
			-- Ages whether the enemy walks, is pushed or stands; a left-over under a billionth of a second is none.
			local left = slows - dt
			sim.slows[i] = if left > 1e-9 then left else 0
		end
		local push = sim.kbs[i]
		if push > 0 then
			-- The speed falls linearly to 0 at the end of the push, so the average over this step is exact.
			local d = math.min(dt, push)
			local vx, vz = sim.kvx[i], sim.kvz[i]
			local k = (push - d) / push
			xs[i], zs[i] = x + (vx + vx * k) / 2 * d, z + (vz + vz * k) / 2 * d
			sim.kvx[i], sim.kvz[i], sim.kbs[i] = vx * k, vz * k, push - d
			continue
		end
		local run = sim.rleft[i]
		if run ~= 0 then
			if run > 0 then
				-- a slow or a freeze holds it back without using up its run
				local pace = if slows > 0 then 1 - sim.slow[i] else 1
				xs[i], zs[i] = x + sim.rvx[i] * dt * pace, z + sim.rvz[i] * dt * pace
				local left = run - dt * pace
				sim.rleft[i] = if left > 1e-9 then left else -1
			end
			continue
		end
		if sim.holds[i] > 0 then
			continue
		end
		if crowd and (crowd[i] or 0) >= (crowdLimit :: number) then
			continue -- boxed in by others: it cannot advance
		end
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
			local speed = speeds[kinds[i]]
			if slows > 0 then
				-- shortcut: the whole step is slowed even when the slow ends inside it (at most one tick of error)
				speed *= 1 - sim.slow[i]
			end
			local travel = math.min(speed * dt, dist - stopRadius)
			xs[i], zs[i] = x + bestDx / dist * travel, z + bestDz / dist * travel
		end
	end
end

-- Moves the attacks of one kind on by dt. A free one starts with probability `chance`: it stands for
-- `seconds` and shoots `release` seconds in. `random` returns [0, 1) and only decides the start. The angle is
-- fixed at the start: toward the target (tx, tz) nearest to that enemy, so a target that moves later is not
-- followed. With no target, or none within `reach` studs of it, nothing starts (its arrow would fall short).
-- Returns the attacks just started as id, angle pairs, and the arrows let go as x, z, angle triples.
function EnemySim.attack(
	sim: Sim,
	kind: number,
	dt: number,
	chance: number,
	seconds: number,
	release: number,
	random: () -> number,
	tx: { number },
	tz: { number },
	targetCount: number,
	reach: number
): ({ number }, { number })
	local started: { number }, shots: { number } = {}, {}
	local holds, aims = sim.holds, sim.aims
	local atRelease = seconds - release -- what is left of the attack when the arrow leaves
	for i = 1, sim.count do
		if sim.kinds[i] ~= kind or EnemySim.frozen(sim, i) then
			continue -- a frozen shooter's draw stands still with it
		end
		local left = holds[i]
		if left > 0 then
			holds[i] = left - dt
			if left > atRelease and left - dt <= atRelease then
				table.insert(shots, sim.xs[i])
				table.insert(shots, sim.zs[i])
				table.insert(shots, aims[i])
			end
		elseif targetCount > 0 and random() < chance then
			local x, z = sim.xs[i], sim.zs[i]
			local bestDx, bestDz, bestSq = 0, 0, math.huge
			for t = 1, targetCount do
				local dx, dz = tx[t] - x, tz[t] - z
				local sq = dx * dx + dz * dz
				if sq < bestSq then
					bestDx, bestDz, bestSq = dx, dz, sq
				end
			end
			if bestSq <= reach * reach then
				holds[i] = seconds
				aims[i] = math.atan2(bestDz, bestDx)
				table.insert(started, sim.ids[i])
				table.insert(started, aims[i])
			end
		end
	end
	return started, shots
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

-- True when (x, z) is within radius of any of the x, z pairs in points.
function EnemySim.nearAny(x: number, z: number, points: { number }, radius: number): boolean
	for k = 1, #points, 2 do
		local dx, dz = points[k] - x, points[k + 1] - z
		if dx * dx + dz * dz <= radius * radius then
			return true
		end
	end
	return false
end

-- Sum of weights[kind] over enemies at distance <= radius from (x, z), leaving out frozen ones. An enemy within
-- pointRadius of one of points counts mul times.
function EnemySim.sumWithin(
	sim: Sim,
	x: number,
	z: number,
	radius: number,
	weights: { number },
	points: { number }?,
	pointRadius: number?,
	mul: number?
): number
	local xs, zs, kinds = sim.xs, sim.zs, sim.kinds
	local radiusSq = radius * radius
	local sum = 0
	for i = 1, sim.count do
		local dx, dz = xs[i] - x, zs[i] - z
		if dx * dx + dz * dz <= radiusSq and not EnemySim.frozen(sim, i) then
			local weight = weights[kinds[i]]
			if points and EnemySim.nearAny(xs[i], zs[i], points, pointRadius :: number) then
				weight *= mul :: number
			end
			sum += weight
		end
	end
	return sum
end

return EnemySim
