local PartyCamera = require("../src/ReplicatedStorage/Shared/PartyCamera")
local cx, cz = PartyCamera.center({ 0, 10 }, { 0, 20 }, 2)
assert(cx == 5 and cz == 10)
cx, cz = PartyCamera.center({ 7 }, { -3 }, 1)
assert(cx == 7 and cz == -3) -- party of 1
cx, cz = PartyCamera.center({}, {}, 0)
assert(cx == nil and cz == nil)
-- the edge stops outward movement only
assert(PartyCamera.stop(10, 5, -50, 50) == 10) -- inside
assert(PartyCamera.stop(51, 50, -50, 50) == 50 and PartyCamera.stop(-80, -50, -50, 50) == -50)
-- already outside (the frame moved under this player): stays, may walk in, may not walk further out
assert(PartyCamera.stop(67, 67, -50, 50) == 67)
assert(PartyCamera.stop(66, 67, -50, 50) == 66)
assert(PartyCamera.stop(68, 67, -50, 50) == 67)

local lo, hi = PartyCamera.range({}, 0, 50) -- solo: no edge
assert(lo == -math.huge and hi == math.huge)
lo, hi = PartyCamera.range({ 10 }, 1, 50) -- two players stay 100 apart at most
assert(lo == -90 and hi == 110)

-- Three players wandering: nobody ever ends up further than 50 from the middle, whoever moved.
math.randomseed(1)
local p = { 0, 0, 0 }
local heading = { 1, -1, -1 }
for step = 1, 20000 do
	local i = step % 3 + 1
	if math.random() < 0.01 then
		heading[i] = -heading[i]
	end
	local others = {}
	for j = 1, 3 do
		if j ~= i then
			table.insert(others, p[j])
		end
	end
	local low, high = PartyCamera.range(others, 2, 50)
	p[i] = PartyCamera.stop(p[i] + heading[i], p[i], low, high)
	local mean = (p[1] + p[2] + p[3]) / 3
	for j = 1, 3 do
		assert(math.abs(p[j] - mean) <= 50 + 1e-6, `step {step}: player {j} is {p[j] - mean} from the middle`)
	end
end
print("PartyCamera ok")
