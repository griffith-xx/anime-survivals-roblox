local PartyCamera = require("../src/ReplicatedStorage/Shared/PartyCamera")
local cx, cz = PartyCamera.center({ 0, 10 }, { 0, 20 }, 2)
assert(cx == 5 and cz == 10)
cx, cz = PartyCamera.center({ 7 }, { -3 }, 1)
assert(cx == 7 and cz == -3) -- party of 1
cx, cz = PartyCamera.center({}, {}, 0)
assert(cx == nil and cz == nil)
-- the edge stops outward movement only
assert(PartyCamera.stop(10, 5, 0, 50) == 10) -- inside
assert(PartyCamera.stop(51, 50, 0, 50) == 50 and PartyCamera.stop(-80, -50, 0, 50) == -50)
-- already outside (the frame moved under this player): stays, may walk in, may not walk further out
assert(PartyCamera.stop(67, 67, 0, 50) == 67)
assert(PartyCamera.stop(66, 67, 0, 50) == 66)
assert(PartyCamera.stop(68, 67, 0, 50) == 67)

-- A walks away from a still B for 600 frames, with the centre between them, as in the game
local a = 0
for _ = 1, 600 do
	local v = a + 1
	a = PartyCamera.stop(v, a, v / 2, 50)
end
assert(a <= 101, `separation {a}`)
print("PartyCamera ok")
