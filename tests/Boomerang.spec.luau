local Boomerang = require("../src/ReplicatedStorage/Shared/Boomerang")

local f = Boomerang.new(0, 0, 1, 0, 10)
assert(not Boomerang.step(f, 0, 0, 6) and f.x == 6 and not f.back, "it flies out along its direction")
assert(not Boomerang.step(f, 0, 0, 6) and f.x == 10 and f.back, "it stops at its range and turns")
-- The player has walked off to (10, 8): it heads for where they are now.
assert(not Boomerang.step(f, 10, 8, 5) and f.x == 10 and f.z == 5, "it returns to the player, not to the start")
assert(Boomerang.step(f, 10, 8, 5) and f.x == 10 and f.z == 8, "it is back once it reaches them")
print("Boomerang ok")
