local SwingPose = require("../src/ReplicatedStorage/Shared/SwingPose")

local cfg = { WindUp = 0.25, Seconds = 0.5, Sway = 10, Bob = 0.5, BobSeconds = 2 }
local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

local function level(from: number, fromRoll: number, aim: number, side: number)
	return {
		born = 0,
		from = from,
		fromRoll = fromRoll,
		fromLift = 0,
		fromBank = 0,
		aim = aim,
		half = 1,
		side = side,
		before = 0,
		after = 0,
		bank = 0,
	}
end
local swing = level(2, math.pi, 0, 1)

local angle, roll, lift, bank, sweeping = SwingPose.at(cfg, swing, 0)
assert(near(angle, 2) and near(roll, math.pi), "a swing starts where the blade is, so it does not jump")
assert(lift == 0 and bank == 0 and not sweeping, "no trail and no bob while it winds up")
angle, roll = SwingPose.at(cfg, swing, 0.125)
assert(near(angle, 0.5) and near(roll, math.pi / 2), "halfway through the wind-up it is halfway to the start")

angle, roll, _, _, sweeping = SwingPose.at(cfg, swing, 0.25)
assert(near(angle, -1) and near(roll, 0) and sweeping, "the sweep starts at one end of the arc, edge first")
angle = SwingPose.at(cfg, swing, 0.5)
assert(near(angle, 0.5), "the sweep is fast at first")

angle, _, lift, _, sweeping = SwingPose.at(cfg, swing, 0.75)
assert(near(angle, 1) and near(lift, 0) and not sweeping, "it comes to rest at the other end without a jump")
angle, roll, lift = SwingPose.at(cfg, swing, 1.25)
assert(near(angle, 1 + math.rad(10)) and near(lift, 0.5) and near(roll, 0), "at rest it drifts and bobs")
angle, _, lift = SwingPose.at(cfg, swing, 600.75)
assert(near(angle, 1) and near(lift, 0), "it keeps floating there until the next swing")

local back = level(1, 0, 0, -1)
angle, roll = SwingPose.at(cfg, back, 0.25)
assert(near(angle, 1) and near(roll, math.pi), "the other way starts at the other end, rolled over")
angle = SwingPose.at(cfg, back, 0.75)
assert(near(angle, -1), "and ends where the first one started")

local wrap = level(3, 0, -2, 1)
angle = SwingPose.at(cfg, wrap, 0.125)
assert(near(angle, math.pi), "the wind-up takes the short way round")

assert(SwingPose.rollFor(1) == 0 and SwingPose.rollFor(-1) == math.pi, "the edge leads either way")

-- no two swings look alike: each may start and end outside the arc, and its plane may lean for a diagonal cut
local lean = level(0, 0, 0, 1)
lean.before, lean.after, lean.bank, lean.fromBank, lean.fromLift = 0.2, 0.4, 0.8, -0.4, -1
_, _, lift, bank = SwingPose.at(cfg, lean, 0)
assert(near(lift, -1) and near(bank, -0.4), "neither height nor lean jumps when a swing starts")
_, _, lift, bank = SwingPose.at(cfg, lean, 0.125)
assert(near(lift, -0.5) and near(bank, 0.2), "the wind-up turns the plane toward the new lean")
angle, _, lift, bank = SwingPose.at(cfg, lean, 0.25)
assert(near(angle, -1.2) and near(lift, 0) and near(bank, 0.8), "the cut starts before the arc, leaning")
angle, _, _, bank = SwingPose.at(cfg, lean, 0.5)
assert(near(angle, -1.2 + 2.6 * 0.75) and near(bank, 0.8), "the lean holds for the whole cut")
angle, _, _, bank = SwingPose.at(cfg, lean, 0.75)
assert(near(angle, 1.4) and near(bank, 0.8), "it ends past the arc, still leaning")
_, _, _, bank = SwingPose.at(cfg, lean, 2.75)
assert(near(bank, 0), "after a moment it floats level again")

-- a leaning cut must not sink its slash into the ground: 5 studs up, reaching 10, it may lean 30 degrees
assert(near(SwingPose.tilt(math.rad(40), 5, 10), math.rad(30)), "a long reach leans less")
assert(near(SwingPose.tilt(math.rad(20), 5, 10), math.rad(20)), "a lean that clears the ground is kept")
assert(near(SwingPose.tilt(math.rad(40), 12, 10), math.rad(40)), "high enough above the ground, any lean is kept")

print("SwingPose ok")
