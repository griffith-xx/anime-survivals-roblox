--!strict

-- XP gems as parallel arrays. Live gems occupy indices 1..count.

export type Field = {
	count: number,
	capacity: number,
	ids: { number },
	xs: { number },
	zs: { number },
	xp: { number },
	nextId: number,
	used: { [number]: boolean },
}

local GemField = {}

function GemField.new(capacity: number): Field
	assert(capacity <= 65535, "GemField capacity must fit a u16 id")
	return { count = 0, capacity = capacity, ids = {}, xs = {}, zs = {}, xp = {}, nextId = 1, used = {} }
end

-- Returns the gem's id, or nil when the field is full. Ids walk a ring 1..65535 and skip live ones
-- (same rule as EnemySim: pure modules cannot require each other in both Lune and Roblox).
function GemField.add(f: Field, x: number, z: number, xp: number): number?
	if f.count >= f.capacity then
		return nil
	end
	local id = f.nextId
	while f.used[id] do
		id = id % 65535 + 1
	end
	f.nextId = id % 65535 + 1
	f.used[id] = true
	local i = f.count + 1
	f.count = i
	f.ids[i], f.xs[i], f.zs[i], f.xp[i] = id, x, z, xp
	return id
end

-- Adds xp to the gem with this id. Returns its new xp, or nil when there is no such gem.
function GemField.addTo(f: Field, id: number, xp: number): number?
	for i = 1, f.count do
		if f.ids[i] == id then
			f.xp[i] += xp
			return f.xp[i]
		end
	end
	return nil
end

-- Drops xp at (x, z) without more than `cap` ordinary gems on the ground (Vampire Survivors' rule). Past the cap the xp
-- is merged into one consolidated gem, `redId`, which is made at this spot when there is none; it takes one more place
-- than `cap` in the field. Returns what happened, the id of the gem concerned and its xp now:
-- "added" (an ordinary gem), "red" (the consolidated gem was made), "merged" (it grew) or "lost" (the field was full).
function GemField.drop(
	f: Field,
	x: number,
	z: number,
	xp: number,
	cap: number,
	redId: number?
): (string, number?, number)
	if redId and not f.used[redId] then
		redId = nil -- it was collected
	end
	if f.count - (if redId then 1 else 0) < cap then
		local id = GemField.add(f, x, z, xp)
		return if id then "added" else "lost", id, xp
	end
	if redId then
		return "merged", redId, GemField.addTo(f, redId, xp) :: number
	end
	local id = GemField.add(f, x, z, xp)
	return if id then "red" else "lost", id, xp
end

-- The colour step of a gem with this xp: the first tier whose Max is at least xp, the last one has no Max.
function GemField.tier(tiers: { { Max: number? } }, xp: number): number
	for i, t in tiers do
		if t.Max == nil or xp <= t.Max then
			return i
		end
	end
	return #tiers
end

-- Removes every gem within radius (inclusive) of (x, z), calls onCollect for each, returns the XP total.
function GemField.collect(
	f: Field,
	x: number,
	z: number,
	radius: number,
	onCollect: (id: number, xp: number) -> ()
): number
	local radiusSq, total = radius * radius, 0
	local i = 1
	while i <= f.count do
		local dx, dz = f.xs[i] - x, f.zs[i] - z
		if dx * dx + dz * dz <= radiusSq then
			local id, xp, last = f.ids[i], f.xp[i], f.count
			f.used[id] = nil
			f.ids[i], f.xs[i], f.zs[i], f.xp[i] = f.ids[last], f.xs[last], f.zs[last], f.xp[last]
			f.ids[last], f.xs[last], f.zs[last], f.xp[last] = nil, nil, nil, nil
			f.count = last - 1
			total += xp
			onCollect(id, xp)
		else
			i += 1
		end
	end
	return total
end

return GemField
