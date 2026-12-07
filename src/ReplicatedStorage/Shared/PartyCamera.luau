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

-- (x, z) moved inside the frame of half size (halfX, halfZ) around (cx, cz).
function PartyCamera.clamp(x: number, z: number, cx: number, cz: number, halfX: number, halfZ: number): (number, number)
	return math.clamp(x, cx - halfX, cx + halfX), math.clamp(z, cz - halfZ, cz + halfZ)
end

return PartyCamera
