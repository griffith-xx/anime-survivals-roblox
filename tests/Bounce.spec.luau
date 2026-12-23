local Bounce = require("../src/ReplicatedStorage/Shared/Bounce")

-- path: the start, then one point on the rim for the throw and each bounce, never a short hop.
for _ = 1, 100 do
	local p = Bounce.path(10, -5, 20, 3, math.random)
	assert(#p == 10 and p[1] == 10 and p[2] == -5, "the start and four points on the rim")
	for i = 3, #p, 2 do
		local r = math.sqrt((p[i] - 10) ^ 2 + (p[i + 1] + 5) ^ 2)
		assert(math.abs(r - 20) < 1e-9, "on the rim")
		if i > 3 then
			local hop = math.sqrt((p[i] - p[i - 2]) ^ 2 + (p[i + 1] - p[i - 1]) ^ 2)
			assert(hop > 20 * 1.7, "a bounce goes over to the far side")
		end
	end
end

-- walk: a piece that turns the corner comes in two, and it says when the path is done.
local path = { 0, 0, 10, 0, 10, 10 }
local got = {}
local function take(from: number, to: number)
	got = {}
	return Bounce.walk(path, from, to, function(x, z, dx, dz, length)
		table.insert(got, `{x},{z},{dx},{dz},{length}`)
	end)
end
assert(take(2, 5) == true and table.concat(got, ";") == "2,0,1,0,3", "inside the first leg")
assert(take(8, 13) == true and table.concat(got, ";") == "8,0,1,0,2;10,0,0,1,3", "round the corner")
assert(take(18, 30) == false and table.concat(got, ";") == "10,8,0,1,2", "stops at the end")

print("Bounce ok")
