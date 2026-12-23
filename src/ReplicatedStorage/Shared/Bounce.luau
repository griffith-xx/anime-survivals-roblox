--!strict
-- The path of a thing that bounces about inside a circle (Shadow Dance), shared by the server, which hits along it, and
-- the client, which draws it. A path is a flat list { x0, z0, x1, z1, ... } of the points it goes through.
local Bounce = {}

local SPREAD = math.rad(60) -- either way of straight across, at each bounce

-- From the centre (x, z) to the rim in a random direction, then `bounces` more times over to the far side of the rim.
-- `random` returns 0 to 1.
function Bounce.path(x: number, z: number, radius: number, bounces: number, random: () -> number): { number }
	local angle = random() * 2 * math.pi
	local points = { x, z }
	for _ = 0, bounces do
		table.insert(points, x + math.cos(angle) * radius)
		table.insert(points, z + math.sin(angle) * radius)
		angle += math.pi + (random() * 2 - 1) * SPREAD
	end
	return points
end

-- Calls visit(x, z, dx, dz, length) for each straight piece of the path between `from` and `to` studs along it, (dx, dz)
-- its unit direction. Returns true while some of the path lies beyond `to`.
function Bounce.walk(
	points: { number },
	from: number,
	to: number,
	visit: (number, number, number, number, number) -> ()
): boolean
	local done = 0
	for i = 1, #points - 3, 2 do
		local ax, az = points[i], points[i + 1]
		local dx, dz = points[i + 2] - ax, points[i + 3] - az
		local length = math.sqrt(dx * dx + dz * dz)
		if length > 0 then
			local a, b = math.max(from - done, 0), math.min(to - done, length)
			if b > a then
				dx, dz = dx / length, dz / length
				visit(ax + dx * a, az + dz * a, dx, dz, b - a)
			end
			done += length
			if done > to then
				return true
			end
		end
	end
	return false
end

return Bounce
