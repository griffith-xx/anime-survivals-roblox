--!strict

local PartyCamera = {}

-- Mean of the first n positions, or nil, nil when n is 0 (the camera then keeps its last centre).
function PartyCamera.center(xs: { number }, zs: { number }, n: number): (number?, number?)
	if n == 0 then
		return nil, nil
	end
	local sx, sz = 0, 0
	for i = 1, n do
		sx += xs[i]
		sz += zs[i]
	end
	return sx / n, sz / n
end

-- Frame edge on one axis. v may not go further from center than half, or than prev already was: a player
-- the frame moved away from is never snapped back, only kept from walking further out.
function PartyCamera.stop(v: number, prev: number, center: number, half: number): number
	local allowed = math.max(half, math.abs(prev - center))
	return math.clamp(v, center - allowed, center + allowed)
end

return PartyCamera
