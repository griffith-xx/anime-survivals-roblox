local XpCurve = require("../src/ReplicatedStorage/Shared/XpCurve")
local cfg = { Base = 5, Step = 10 }
assert(XpCurve.needed(cfg, 1) == 5 and XpCurve.needed(cfg, 3) == 25)
local l, x, n = XpCurve.add(cfg, 1, 0, 3)
assert(l == 1 and x == 3 and n == 0)
l, x, n = XpCurve.add(cfg, 1, 3, 2)
assert(l == 2 and x == 0 and n == 1) -- exact fill levels up with no carry
l, x, n = XpCurve.add(cfg, 1, 4, 100) -- 104 total: needs 5, 15, 25, 35 = 80, then 24 left of 45
assert(l == 5 and x == 24 and n == 4)
l, x, n = XpCurve.add(cfg, 2, 7, 0)
assert(l == 2 and x == 7 and n == 0)
print("XpCurve ok")
