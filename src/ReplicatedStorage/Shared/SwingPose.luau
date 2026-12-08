--!strict

-- Where a floating blade is. It glides from where it was to one end of the arc, sweeps to the other end and
-- floats there until the next swing. Pure rules, no Roblox.

export type Config = { WindUp: number, Seconds: number, Sway: number, Bob: number, BobSeconds: number }
export type Swing = {
	born: number,
	from: number, -- the angle the blade was at
	fromRoll: number,
	fromLift: number,
	fromBank: number,
	aim: number, -- the middle of the arc
	half: number, -- half the arc, radians
	side: number, -- 1 or -1, the way it sweeps
	before: number, -- radians it starts outside the arc
	after: number, -- radians it ends outside the arc
	bank: number, -- radians the plane of the cut leans about the aim: this is what makes it diagonal
}

local SETTLE = 0.3 -- seconds from the end of a cut back to floating level

local SwingPose = {}

-- The roll about its own length that puts the cutting edge first.
function SwingPose.rollFor(side: number): number
	return if side < 0 then math.pi else 0
end

-- The lean a cut can have: the low side of a plane that high up, reaching that far, must not go under the ground.
function SwingPose.tilt(wanted: number, height: number, reach: number): number
	return math.min(wanted, math.asin(math.min(1, height / reach)))
end

-- Returns the angle round the player, the blade's roll, the height above rest, the lean of the plane the angle
-- is in, and whether it is sweeping.
function SwingPose.at(cfg: Config, swing: Swing, now: number): (number, number, number, number, boolean)
	local age = now - swing.born
	local roll = SwingPose.rollFor(swing.side)
	local start = swing.aim - swing.side * (swing.half + swing.before)
	if age < cfg.WindUp then
		local w = age / cfg.WindUp
		local turn = (start - swing.from + math.pi) % (2 * math.pi) - math.pi
		local rollNow = swing.fromRoll + (roll - swing.fromRoll) * w
		local bank = swing.fromBank + (swing.bank - swing.fromBank) * w
		return swing.from + turn * w, rollNow, swing.fromLift * (1 - w), bank, false
	end
	local progress = (age - cfg.WindUp) / cfg.Seconds
	if progress < 1 then
		local eased = 1 - (1 - progress) ^ 2
		local travel = 2 * swing.half + swing.before + swing.after
		return start + swing.side * travel * eased, roll, 0, swing.bank, true
	end
	-- The drift starts from zero when the sweep ends, so the blade does not jump.
	local since = age - cfg.WindUp - cfg.Seconds
	local wave = math.sin(since / cfg.BobSeconds * 2 * math.pi)
	local angle = swing.aim + swing.side * (swing.half + swing.after) + math.rad(cfg.Sway) * wave
	return angle, roll, cfg.Bob * wave, swing.bank * math.max(0, 1 - since / SETTLE), false
end

return SwingPose
