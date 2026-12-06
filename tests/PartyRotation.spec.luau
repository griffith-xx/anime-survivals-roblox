local R = require("../src/ReplicatedStorage/Shared/PartyRotation")
assert(R.next(0, { true, true, true }, 3) == 1)
assert(R.next(1, { true, true, true }, 3) == 2)
assert(R.next(3, { true, true, true }, 3) == 1) -- wraps
assert(R.next(1, { true, false, true }, 3) == 3) -- skips a coffin
assert(R.next(3, { false, true, false }, 3) == 2)
assert(R.next(1, { true, false, false }, 3) == 1) -- only one alive: the same player again
assert(R.next(0, { false, false }, 2) == nil)
assert(R.next(0, {}, 0) == nil)
print("PartyRotation ok")
