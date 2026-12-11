local PartyCamera = require("../src/ReplicatedStorage/Shared/PartyCamera")
local cx, cz = PartyCamera.center({ 0, 10 }, { 0, 20 }, 2)
assert(cx == 5 and cz == 10)
cx, cz = PartyCamera.center({ 7 }, { -3 }, 1)
assert(cx == 7 and cz == -3) -- party of 1
cx, cz = PartyCamera.center({}, {}, 0)
assert(cx == nil and cz == nil)
print("PartyCamera ok")
