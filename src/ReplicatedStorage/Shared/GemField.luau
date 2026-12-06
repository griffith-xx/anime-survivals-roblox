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
