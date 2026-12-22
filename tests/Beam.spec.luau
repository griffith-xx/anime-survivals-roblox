local Beam = require("../src/ReplicatedStorage/Shared/Beam")

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-9
end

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
