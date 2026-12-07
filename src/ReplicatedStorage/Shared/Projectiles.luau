--!strict

-- Straight-flying bullets as parallel arrays. Live bullets occupy indices 1..count.

export type Pool = {
	count: number,
	capacity: number,
	ids: { number },
	xs: { number },
	zs: { number },
	vxs: { number },
	vzs: { number },
	lifes: { number }, -- seconds left
	nextId: number,
}

local Projectiles = {}

function Projectiles.new(capacity: number): Pool
	return {
		count = 0,
		capacity = capacity,
		ids = {},
		xs = {},
		zs = {},
		vxs = {},
		vzs = {},
		lifes = {},
		nextId = 1,
	}
end

-- Returns the new bullet's id (never reused), or nil when full.
function Projectiles.fire(p: Pool, x: number, z: number, vx: number, vz: number, life: number): number?
	if p.count >= p.capacity then
		return nil
	end
	local id = p.nextId
	p.nextId = id + 1
	local i = p.count + 1
	p.count = i
	p.ids[i], p.xs[i], p.zs[i], p.vxs[i], p.vzs[i], p.lifes[i] = id, x, z, vx, vz, life
	return id
end

local function remove(p: Pool, i: number)
	local last = p.count
	p.ids[i], p.xs[i], p.zs[i], p.vxs[i], p.vzs[i], p.lifes[i] =
		p.ids[last], p.xs[last], p.zs[last], p.vxs[last], p.vzs[last], p.lifes[last]
	p.ids[last], p.xs[last], p.zs[last], p.vxs[last], p.vzs[last], p.lifes[last] = nil, nil, nil, nil, nil, nil
	p.count = last - 1
end

-- Highest index first, so a swap-remove never skips a bullet.
function Projectiles.step(p: Pool, dt: number)
	for i = p.count, 1, -1 do
		p.xs[i] += p.vxs[i] * dt
		p.zs[i] += p.vzs[i] * dt
		p.lifes[i] -= dt
		if p.lifes[i] <= 0 then
			remove(p, i)
		end
	end
end

-- Removes every bullet within radius of (x, z), writes their ids to out[1..n] and returns n.
function Projectiles.take(p: Pool, x: number, z: number, radius: number, out: { number }): number
	local radiusSq = radius * radius
	local n = 0
	for i = p.count, 1, -1 do
		local dx, dz = p.xs[i] - x, p.zs[i] - z
		if dx * dx + dz * dz <= radiusSq then
			n += 1
			out[n] = p.ids[i]
			remove(p, i)
		end
	end
	return n
end

return Projectiles
