local StatSheet = require("../src/ReplicatedStorage/Shared/StatSheet")

local base = { hp = 100, speed = 16, pickup = 10 }
local function read(stats): { [string]: any }
	local out = {}
	for _, row in StatSheet.rows(stats, base) do
		out[row.label] = row
	end
	return out
end

local none = read({})
assert(none["Max HP"].value == "100" and none["Move speed"].value == "16", "starting values")
assert(
	none["Max HP"].chip == nil and none["Move speed"].chip == nil and none["Pickup range"].chip == nil,
	"no chip at the start"
)
assert(none.Damage.value == "x1.00" and none.Cooldown.value == "0%" and none["Pickup range"].value == "10", "neutral")
for _, row in none do
	assert(not row.boosted, "nothing is boosted at the start")
end

local all = read({
	hp = 120,
	speed = 1.18,
	damage = 1.45,
	cooldown = 0.84,
	size = 1.2,
	pickup = 1.4,
	armor = 0.84,
	xp = 1.08,
	gold = 1.3,
	luck = 1.3,
	regen = 0.01,
	crit = 0.1,
	projectiles = 2,
})
assert(all["Max HP"].value == "120" and all["Max HP"].chip == "+20", "HP and its chip")
assert(all["Move speed"].value == "18.9" and all["Move speed"].chip == "+18%", "speed and its chip")
assert(all.Damage.value == "x1.45" and all.Cooldown.value == "-16%", "damage and cooldown")
assert(all["Attack size"].value == "+20%" and all["Pickup range"].value == "14", "size and pickup")
assert(all["Pickup range"].chip == "+40%" and all.Damage.chip == nil, "pickup has a chip, damage has none")
assert(all["Damage taken"].value == "-16%", "armor")
assert(all["XP gained"].value == "+8%" and all["Gold earned"].value == "+30%", "XP and Gold")
assert(all.Luck.value == "+30%", "luck")
assert(
	all["HP regen"].value == "1% / s" and all["Crit chance"].value == "10%" and all.Projectiles.value == "+2",
	"new stats"
)
assert(
	none["HP regen"].value == "0% / s" and none["Crit chance"].value == "0%" and none.Projectiles.value == "0",
	"new stats at the start"
)
for _, row in all do
	assert(row.boosted, "every changed stat is marked")
end

print("StatSheet ok")
