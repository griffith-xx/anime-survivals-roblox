--!strict
-- The flight of a thrown ring (Wind Ring, like the Cross of Vampire Survivors), for the server's hits and the client's
-- picture. It leaves (x0, z0) along the unit vector (dx, dz) at `speed` and slows to a stop `range` studs out: that is its
-- first turn. With more `turns` it swings to and fro through (x0, z0), slowing to a stop `range` studs out on alternate
-- sides. After its last turn it passes (x0, z0) at `speed` and flies on `back` studs past it. It does not follow its player.
export type Flight = {
	x: number,
	z: number,
	x0: number,
	z0: number,
	dx: number,
	dz: number,
	range: number,
	back: number,
	speed: number,
	turns: number,
	t: number,
	leg: number, -- turns made so far
}

local Boomerang = {}

function Boomerang.new(
	x: number,
	z: number,
	dx: number,
	dz: number,
	range: number,
	back: number,
	speed: number,
	turns: number
): Flight
	return {
		x = x,
		z = z,
		x0 = x,
		z0 = z,
		dx = dx,
		dz = dz,
		range = range,
		back = back,
		speed = speed,
		turns = math.max(1, turns),
		t = 0,
		leg = 0,
	}
end

-- Moves it on by `dt` seconds. True once it has flown `back` studs past where it was thrown, after its last turn.
function Boomerang.step(f: Flight, dt: number): boolean
	f.t += dt
	local stop = 2 * f.range / f.speed -- seconds to slow from speed to 0 over range
	local slow = f.speed / stop -- studs per second per second
	local s -- studs from (x0, z0) along (dx, dz)
	local done = false
	if f.t <= stop then
		s = f.speed * f.t - slow * f.t * f.t / 2
		f.leg = 0
	else
		local u = f.t - stop
		local swings = math.min(math.floor(u / (2 * stop)), f.turns - 1) -- full swings from one end to the other
		local side = if swings % 2 == 0 then 1 else -1 -- the end of its last turn
		local w = u - swings * 2 * stop -- seconds since that turn
		f.leg = swings + 1
		if w <= stop then
			s = side * (f.range - slow * w * w / 2) -- speeding up toward (x0, z0)
		elseif swings < f.turns - 1 then
			local v = w - stop
			s = -side * (f.speed * v - slow * v * v / 2) -- slowing toward the other end
		else
			local past = math.min(f.speed * (w - stop), f.back)
			done = past >= f.back
			s = -side * past
		end
	end
	f.x, f.z = f.x0 + f.dx * s, f.z0 + f.dz * s
	return done
end

return Boomerang
