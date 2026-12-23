local Pickups = require("../src/ReplicatedStorage/Shared/Pickups")
local Config = require("../src/ReplicatedStorage/Shared/Config/Pickups")

local kinds = Config.Kinds

-- pick: a kind's chance is its Weight over the total (Chicken 3, Flame 2, Hourglass 1, Vortex 2, Bell 1), in array order
assert(Pickups.pick(kinds, 0).Id == "Chicken", "roll 0 is the first kind")
assert(Pickups.pick(kinds, 0.33).Id == "Chicken", "roll 0.33 is still Chicken (3 of 9)")
assert(Pickups.pick(kinds, 0.34).Id == "Flame", "roll 0.34 is Flame")
assert(Pickups.pick(kinds, 0.55).Id == "Flame", "roll 0.55 is still Flame (up to 5 of 9)")
assert(Pickups.pick(kinds, 0.56).Id == "Hourglass", "roll 0.56 is Hourglass")
assert(Pickups.pick(kinds, 0.67).Id == "Vortex", "roll 0.67 is Vortex")
assert(Pickups.pick(kinds, 0.999999).Id == "Bell", "a roll just under 1 is the last kind")
local counts = { Chicken = 0, Flame = 0, Hourglass = 0, Vortex = 0, Bell = 0 }
for i = 0, 8999 do
	local kind = Pickups.pick(kinds, (i + 0.5) / 9000)
	counts[kind.Id] += 1
end
assert(
	counts.Chicken == 3000 and counts.Flame == 2000 and counts.Hourglass == 1000,
	"9000 even rolls give 3000, 2000 and 1000"
)
assert(counts.Vortex == 2000 and counts.Bell == 1000, "and 2000 and 1000 for the new two")

-- nextDelay: seconds of run time to the next ground pickup
assert(Pickups.nextDelay({ 180, 240 }, 0) == 180, "roll 0 is the shortest wait")
assert(Pickups.nextDelay({ 180, 240 }, 0.5) == 210, "roll 0.5 is half way")
assert(Pickups.nextDelay({ 180, 240 }, 0.999) < 240, "a roll under 1 stays under the longest wait")

-- spot: uniform over what a player can walk
local sx, sz = Pickups.spot(146, 101, 0, 0)
assert(sx == -146 and sz == -101, "rolls 0, 0 are the corner")
sx, sz = Pickups.spot(146, 101, 0.5, 0.5)
assert(sx == 0 and sz == 0, "rolls 0.5, 0.5 are the middle")
for i = 0, 19 do
	for j = 0, 19 do
		sx, sz = Pickups.spot(146, 101, i / 20, j / 20)
		assert(math.abs(sx) <= 146 and math.abs(sz) <= 101, "every spot is inside the limits")
	end
end

-- check: the shipped rows pass, a broken row fails
Pickups.check(kinds)
local function bad(mutate: ({ any }) -> (), why: string)
	local rows = {
		{ Id = "A", Effect = "heal", Weight = 1, Amount = 30 },
		{ Id = "B", Effect = "flame", Weight = 1, Seconds = 10, Every = 0.25, Damage = 12, Length = 28, Width = 12 },
		{ Id = "C", Effect = "freeze", Weight = 1, Seconds = 10 },
	}
	Pickups.check(rows) -- the base rows are good
	mutate(rows)
	assert(not pcall(Pickups.check, rows), why)
end
bad(function(rows)
	rows[1].Effect = "teleport"
end, "an unknown Effect fails")
bad(function(rows)
	rows[2].Id = "A"
end, "a duplicate Id fails")
bad(function(rows)
	rows[1].Weight = 0
end, "Weight 0 fails")
bad(function(rows)
	rows[2].Damage = nil
end, "a flame row without Damage fails")
bad(function(rows)
	rows[1].Amount = -1
end, "a heal row with Amount -1 fails")
bad(function(rows)
	rows[3].Seconds = nil
end, "a freeze row without Seconds fails")
assert(not pcall(Pickups.check, {}), "an empty list fails")

print("Pickups.spec ok")
