--!strict
-- Where the shots of a fan point (the Kunai Fan). Angles are in radians. It held the old Prism Beam's turning rule too,
-- until the beam was reworked (2026-12-22).
local Beam = {}

-- The angles of `count` beams `fan` apart, centred on `center`.
function Beam.angles(center: number, count: number, fan: number): { number }
	local out = {}
	for i = 1, count do
		out[i] = center + (i - (count + 1) / 2) * fan
	end
	return out
end

return Beam
