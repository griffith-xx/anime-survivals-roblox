local GemField = require("../src/ReplicatedStorage/Shared/GemField")
local f = GemField.new(2)
assert(GemField.add(f, 0, 0, 1) == 1 and GemField.add(f, 10, 0, 3) == 2)
assert(GemField.add(f, 5, 5, 1) == nil and f.count == 2) -- full: nothing added (Review Focus 4)
local got = {}
local total = GemField.collect(f, 0, 3, 4, function(id, xp)
	got[id] = xp
end)
assert(total == 1 and got[1] == 1 and f.count == 1 and f.ids[1] == 2 and f.xs[1] == 10)
assert(GemField.collect(f, 10, 4.01, 4, function() end) == 0) -- 4.01 away: outside
assert(GemField.collect(f, 10, 4, 4, function() end) == 3 and f.count == 0) -- exactly radius away: inclusive

-- ids stay in u16 and never equal a live id past 65535 adds (each gem at its own x)
local ring = GemField.new(3)
local live = {}
for n = 1, 70000 do
	if ring.count == 3 then
		live[ring.ids[1]] = nil
		GemField.collect(ring, ring.xs[1], 0, 0, function() end)
	end
	local id = assert(GemField.add(ring, n, 0, 1))
	assert(id >= 1 and id <= 65535 and not live[id])
	live[id] = true
end
-- addTo
local g = GemField.new(3)
local gid = assert(GemField.add(g, 0, 0, 1))
assert(GemField.addTo(g, gid, 4) == 5 and g.xp[1] == 5)
assert(GemField.addTo(g, 999, 1) == nil)

-- tier: blue to 2, green to 9, red beyond
local tiers = { { Max = 2 }, { Max = 9 }, {} }
assert(GemField.tier(tiers, 1) == 1 and GemField.tier(tiers, 2) == 1)
assert(GemField.tier(tiers, 3) == 2 and GemField.tier(tiers, 9) == 2)
assert(GemField.tier(tiers, 10) == 3 and GemField.tier(tiers, 100000) == 3)

-- drop: ordinary gems up to the cap, then one consolidated gem that takes the rest
local d = GemField.new(4) -- a cap of 3 and one place for the consolidated gem
local red = nil
for n = 1, 3 do
	local what = GemField.drop(d, n, 0, 1, 3, red)
	assert(what == "added")
end
local what, id, total = GemField.drop(d, 10, 5, 1, 3, red)
assert(what == "red" and d.count == 4 and total == 1)
red = id
assert(d.xs[4] == 10 and d.zs[4] == 5, "it lies where the first overflow dropped")
for _ = 1, 11 do
	what, id, total = GemField.drop(d, 20, 20, 1, 3, red)
	assert(what == "merged" and id == red and d.count == 4)
end
assert(total == 12, "12 drops in it: the first made it, 11 grew it")
assert(d.xs[4] == 10, "it does not move")
-- once it is collected the next overflow makes a new one, and ordinary gems drop again below the cap
GemField.collect(d, 10, 5, 0, function() end)
assert(d.count == 3)
what, id = GemField.drop(d, 30, 0, 1, 3, red) -- red is stale: it was collected
assert(what == "red" and id ~= nil and d.count == 4)
GemField.collect(d, 1, 0, 0, function() end) -- an ordinary gem goes: below the cap again
what = GemField.drop(d, 40, 0, 1, 3, id)
assert(what == "added" and d.count == 4)
print("GemField ok")
