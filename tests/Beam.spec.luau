local Beam = require("../src/ReplicatedStorage/Shared/Beam")

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-9
end

-- turn: the beam turns toward the facing by at most `max`, never past it.
assert(near(Beam.turn(0, 1, 5), 1), "reaches the facing when max is more than the gap")
assert(near(Beam.turn(0, 1, 0.25), 0.25), "turns left by at most max")
assert(near(Beam.turn(0, -1, 0.25), -0.25), "turns right by at most max")
assert(near(Beam.turn(0.7, 0.7, 1), 0.7), "no gap, no turn")
assert(near(Beam.turn(0.7, 0.7 + 2 * math.pi, 1), 0.7), "a full turn away is no turn")

-- the short way round, across the +-pi seam
assert(near(Beam.turn(math.rad(170), math.rad(-170), math.rad(5)), math.rad(175)), "170 to -170 goes up 5, not down")
assert(
	near(Beam.turn(math.rad(170), math.rad(-170), math.rad(50)), math.rad(190)),
	"ends on the facing (190 is -170)"
)
assert(near(Beam.turn(math.rad(-170), math.rad(170), math.rad(5)), math.rad(-175)), "and the other way across the seam")
assert(near(Beam.turn(0, 1, 0), 0), "max 0 holds the angle")

-- angles: `count` beams `fan` apart, centred on `center`.
local one = Beam.angles(0, 1, 0.5)
assert(#one == 1 and near(one[1], 0), "one beam is the centre")
local three = Beam.angles(0, 3, 0.5)
assert(#three == 3 and near(three[1], -0.5) and near(three[2], 0) and near(three[3], 0.5), "three beams: -fan, 0, +fan")
local two = Beam.angles(1, 2, 0.4)
assert(#two == 2 and near(two[1], 0.8) and near(two[2], 1.2), "two beams straddle the centre")
local four = Beam.angles(0, 4, 0.2)
assert(near(four[1], -0.3) and near(four[4], 0.3), "four beams stay centred")

print("Beam ok")
