local SI = require("../src/ReplicatedStorage/Shared/SnapshotInterpolator")
local i = SI.new(1.0)

SI.set(i, 1, 2, 0, 0, 1.00, 10.00)
SI.set(i, 1, 2, 10, 0, 1.05, 10.05)
assert(math.abs(SI.sample(i, 1, 1.025) - 5) < 1e-9) -- midpoint
assert(SI.sample(i, 1, 2.0) == 10) -- clock ahead of newest: hold (Review Focus 4)
assert(SI.sample(i, 1, 0.5) == 0) -- clock behind oldest: hold (Review Focus 4)
assert(SI.kindOf(i, 1) == 2)

SI.set(i, 1, 2, 99, 0, 1.01, 10.06) -- older than newest: ignored (Review Focus 2)
assert(SI.sample(i, 1, 1.05) == 10)

SI.set(i, 2, 1, 7, 8, 5.0, 10.0) -- first sample of a new id (Review Focus 5)
local x, z = SI.sample(i, 2, 0)
assert(x == 7 and z == 8 and i.count == 2)

local removed = {}
local function onStale(id: number)
	table.insert(removed, id)
end
SI.sweep(i, 10.5, onStale)
assert(#removed == 0)
SI.sweep(i, 11.03, onStale) -- id 2 is 1.03 s old, id 1 is 0.98 s old
assert(#removed == 1 and removed[1] == 2 and i.count == 1 and i.ids[1] == 1)
SI.sweep(i, 12, onStale)
assert(#removed == 2 and i.count == 0)

SI.set(i, 2, 1, 3, 4, 20, 20) -- an id can return after a sweep
assert(SI.sample(i, 2, 20) == 3 and i.count == 1)
-- render clock: starts one interval behind the newest packet and advances in real time,
-- so it always sits between the two newest samples (a constant delay never can)
assert(SI.renderTime(10, 100, 100, 0.1) == 9.9)
assert(math.abs(SI.renderTime(10, 100, 100.05, 0.1) - 9.95) < 1e-9)
assert(SI.renderTime(10, 100, 100.5, 0.1) == 10) -- packet is late: hold at newest

-- remove, with a late snapshot of the dead enemy (Review Focus 1)
local m = SI.new(1)
for id = 1, 3 do
	SI.set(m, id, 1, id, 0, 10, 0)
end
assert(SI.remove(m, 2, 0.5) == true)
assert(m.count == 2 and m.ids[1] == 1 and m.ids[2] == 3 and m.byId[3].slot == 2 and m.byId[2] == nil)
SI.set(m, 2, 1, 2, 0, 11, 1.0) -- late packet 0.5 s after the kill
assert(m.count == 2 and m.byId[2] == nil)
SI.set(m, 1, 1, 1, 0, 11, 2.0) -- keep the survivors fresh so the sweep only drops the tombstone
SI.set(m, 3, 1, 3, 0, 11, 2.0)
SI.sweep(m, 2.0, function() end) -- tombstone (0.5) is older than 1 s now
assert(next(m.removed) == nil)
SI.set(m, 2, 1, 2, 0, 12, 2.0)
assert(m.count == 3 and m.byId[2] ~= nil) -- the id may be reused later
assert(SI.remove(m, 99, 2.0) == false)
SI.set(m, 99, 1, 0, 0, 13, 2.1)
assert(m.byId[99] == nil) -- kill that arrived before the first snapshot
print("SnapshotInterpolator ok")
