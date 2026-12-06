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
print("GemField ok")
