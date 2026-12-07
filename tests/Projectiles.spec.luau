local P = require("../src/ReplicatedStorage/Shared/Projectiles")

local p = P.new(2)
assert(P.fire(p, 0, 0, 10, 0, 1) == 1 and P.fire(p, 5, 0, 0, 0, 3) == 2)
assert(P.fire(p, 0, 0, 0, 0, 1) == nil and p.count == 2) -- cap

P.step(p, 0.5)
assert(p.xs[1] == 5 and p.zs[1] == 0)
P.step(p, 0.5) -- the first one's life is over
assert(p.count == 1 and p.ids[1] == 2)

local out = {}
assert(P.take(p, 7, 0, 1.9, out) == 0)
assert(P.take(p, 7, 0, 2, out) == 1 and out[1] == 2 and p.count == 0)

-- several hits at once, none skipped by the swap-remove
local q = P.new(8)
for _ = 1, 5 do
	P.fire(q, 0, 0, 0, 0, 1)
end
P.fire(q, 50, 0, 0, 0, 1)
assert(P.take(q, 0, 0, 1, out) == 5 and q.count == 1 and q.xs[1] == 50)
assert(P.fire(q, 0, 0, 0, 0, 1) == 7) -- ids are never reused
print("Projectiles ok")
