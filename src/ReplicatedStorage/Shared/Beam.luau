--!strict
-- The rules of the Prism Beam that the server and the client share: how a beam turns toward the way its player faces, and
-- where the beams of a fan point. Angles are in radians.
local Beam = {}

-- `angle` moved toward `facing` by at most `max`, the short way round. The result may leave -pi..pi (only its direction
-- matters), and it lands on `facing` when the gap is less than `max`.
function Beam.turn(angle: number, facing: number, max: number): number
	local gap = (facing - angle + math.pi) % (2 * math.pi) - math.pi
	return angle + math.clamp(gap, -max, max)
end

-- The angles of `count` beams `fan` apart, centred on `center`.
function Beam.angles(center: number, count: number, fan: number): { number }
	local out = {}
	for i = 1, count do
		out[i] = center + (i - (count + 1) / 2) * fan
	end
	return out
end

return Beam
