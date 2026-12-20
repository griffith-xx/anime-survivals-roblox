--!strict
-- The flight of a thrown ring (Wind Ring), for the server's hits and the client's picture: `left` studs out along the
-- unit vector (dx, dz), then home to its player, wherever they stand by then.
export type Flight = { x: number, z: number, dx: number, dz: number, left: number, back: boolean }

local Boomerang = {}

function Boomerang.new(x: number, z: number, dx: number, dz: number, range: number): Flight
	return { x = x, z = z, dx = dx, dz = dz, left = range, back = false }
end

-- Moves it on by `travel` studs, (px, pz) being where its player is now. True once it is back with them.
function Boomerang.step(f: Flight, px: number, pz: number, travel: number): boolean
	if not f.back then
		local out = math.min(travel, f.left)
		f.x += f.dx * out
		f.z += f.dz * out
		f.left -= out
		f.back = f.left <= 0
		return false
	end
	local rx, rz = px - f.x, pz - f.z
	local distance = math.sqrt(rx * rx + rz * rz)
	if distance <= travel then
		f.x, f.z = px, pz
		return true
	end
	f.x += rx / distance * travel
	f.z += rz / distance * travel
	return false
end

return Boomerang
