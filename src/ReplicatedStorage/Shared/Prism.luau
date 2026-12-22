--!strict
-- The rule of the Prism Beam's split (owner, 2026-12-22): where the rays point when the beam breaks at its target.
-- Shared modules do not require one another, so the fan is worked out here as Beam.angles does it.

local Prism = {}

-- The unit directions, as a flat { dx1, dz1, dx2, dz2, ... } list, of `count` rays leaving (x, z). The first ones point at
-- the spots in `spots` (a flat { x1, z1, x2, z2, ... } list, nearest first), skipping any within `minGap` of (x, z) (the
-- target itself). The rays left over fan out `fan` radians apart round the beam's own direction (dx, dz, a unit vector),
-- so a beam that breaks among few enemies still splits.
function Prism.rays(
	x: number,
	z: number,
	dx: number,
	dz: number,
	spots: { number },
	count: number,
	fan: number,
	minGap: number
): { number }
	local out = {}
	local n = 0
	for k = 1, #spots // 2 do
		if n >= count then
			break
		end
		local rx, rz = spots[2 * k - 1] - x, spots[2 * k] - z
		local len = math.sqrt(rx * rx + rz * rz)
		if len > minGap then
			n += 1
			out[2 * n - 1], out[2 * n] = rx / len, rz / len
		end
	end
	local center, left = math.atan2(dz, dx), count - n
	for i = 1, left do
		local angle = center + (i - (left + 1) / 2) * fan
		n += 1
		out[2 * n - 1], out[2 * n] = math.cos(angle), math.sin(angle)
	end
	return out
end

return Prism
