local Coffins = require("../src/ReplicatedStorage/Shared/Coffins")

local c = Coffins.new()
Coffins.add(c, 11, 1, 2, 3, 30)
Coffins.add(c, 22, 4, 5, 6, 30)
Coffins.add(c, 11, 9, 9, 9, 30) -- already down: position and timer stay
assert(Coffins.count(c) == 2 and Coffins.get(c, 11).x == 1)

assert(#Coffins.step(c, 29) == 0)
local back = Coffins.step(c, 1)
assert(#back == 2 and back[1].id == 11 and back[1].y == 2 and back[2].id == 22)
assert(Coffins.count(c) == 0)

Coffins.add(c, 11, 1, 2, 3, 30)
Coffins.step(c, 10)
Coffins.add(c, 22, 4, 5, 6, 30)
back = Coffins.step(c, 20) -- only the older one is due
assert(#back == 1 and back[1].id == 11 and Coffins.count(c) == 1)
local flat = Coffins.flat(c)
assert(#flat == 2 and flat[1] == 4 and flat[2] == 6)

Coffins.remove(c, 22) -- the player left
Coffins.remove(c, 99) -- unknown id is fine
assert(Coffins.count(c) == 0 and Coffins.get(c, 22) == nil)
print("Coffins ok")
