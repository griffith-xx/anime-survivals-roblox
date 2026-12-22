local Boomerang = require("../src/ReplicatedStorage/Shared/Boomerang")

-- range 10, back 10, speed 10, one turn: it stops 10 studs out after 2 s, is back where it was thrown at 4 s and gone at 5 s.
local f = Boomerang.new(0, 0, 1, 0, 10, 10, 10, 1)
assert(not Boomerang.step(f, 1) and f.x == 7.5 and f.leg == 0, "it slows as it flies out")
assert(not Boomerang.step(f, 1) and f.x == 10 and f.leg == 0, "it stops at its range")
assert(not Boomerang.step(f, 1) and f.x == 7.5 and f.leg == 1, "it turns and speeds back up along the same line")
assert(not Boomerang.step(f, 1) and f.x == 0 and f.z == 0, "it passes the spot it was thrown from")
assert(Boomerang.step(f, 1) and f.x == -10, "it is gone back studs past that spot")

local g = Boomerang.new(5, 5, 0, -1, 10, 10, 10, 1)
Boomerang.step(g, 2)
assert(g.x == 5 and g.z == -5, "it flies along its own direction from its own start")

-- Two turns: out to +10, back through the start to -10, turn again, and gone 10 studs past the start on the + side.
local h = Boomerang.new(0, 0, 1, 0, 10, 10, 10, 2)
Boomerang.step(h, 4)
assert(h.x == 0 and h.leg == 1, "after its first turn it passes the start")
Boomerang.step(h, 1)
assert(h.x == -7.5 and h.leg == 1, "it slows toward the other end")
Boomerang.step(h, 1)
assert(h.x == -10 and h.leg == 2, "it turns at the other end")
assert(not Boomerang.step(h, 2) and h.x == 0, "it comes back through the start")
assert(Boomerang.step(h, 1) and h.x == 10, "after its last turn it flies back studs past the start and is gone")
print("Boomerang ok")
