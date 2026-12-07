local PartyPads = require("../src/ReplicatedStorage/Shared/PartyPads")

local function same(a, b)
	if #a ~= #b then
		return false
	end
	for i, v in a do
		if b[i] ~= v then
			return false
		end
	end
	return true
end

local m = PartyPads.step({}, { 11 }, 3)
assert(same(m, { 11 })) -- first on the pad is the host
m = PartyPads.step(m, { 22, 11 }, 3) -- arrival order wins over the order they are listed in
assert(same(m, { 11, 22 }))
m = PartyPads.step(m, { 44, 33, 22, 11 }, 3)
assert(#m == 3 and m[1] == 11 and m[2] == 22) -- full: one of the new two waits
local third = m[3]
local waiting = if third == 44 then 33 else 44
m = PartyPads.step(m, { waiting, third, 22 }, 3) -- the host stepped off
assert(same(m, { 22, third, waiting }))
assert(same(PartyPads.step(m, {}, 3), {}))

assert(PartyPads.inside(6, -6, 0, 0, 6) and not PartyPads.inside(6.1, 0, 0, 0, 6))
print("PartyPads ok")
