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

-- On one axis, where a player may stand while the camera follows the mean: nobody, this player or any
-- of the n others, may end up more than half from it. lo > hi when that is already broken.
function PartyCamera.range(others: { number }, n: number, half: number): (number, number)
	if n == 0 then
		return -math.huge, math.huge
	end
	local sum = 0
	for i = 1, n do
		sum += others[i]
	end
	local own = half * (n + 1) / n
	local lo, hi = sum / n - own, sum / n + own
	for i = 1, n do
		lo = math.max(lo, (n + 1) * (others[i] - half) - sum)
		hi = math.min(hi, (n + 1) * (others[i] + half) - sum)
	end
	return lo, hi
end

-- Frame edge: v may not pass lo or hi, or go further out than prev already was. A player who is outside
-- is never snapped back, only kept from walking further.
function PartyCamera.stop(v: number, prev: number, lo: number, hi: number): number
	return math.clamp(v, math.min(lo, prev), math.max(hi, prev))
end

return PartyCamera
