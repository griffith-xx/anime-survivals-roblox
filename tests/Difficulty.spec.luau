local Difficulty = require("../src/ReplicatedStorage/Shared/Difficulty")

local normal = Difficulty.of(1, 0.5)
assert(normal.Damage == 1 and normal.Hp == 1, "power 1 is normal damage and normal Hp")

local farm = Difficulty.of(1.2, 0.5)
assert(farm.Damage == 1.2, "damage is the power")
assert(math.abs(farm.Hp - 1.1) < 1e-9, "Hp gets half of the bonus: 1.1")

-- Hp is below the damage whenever the power is above 1, whatever the power
for power = 1.05, 3, 0.05 do
	local d = Difficulty.of(power, 0.5)
	assert(d.Hp < d.Damage, `Hp is below damage at power {power}`)
	assert(d.Hp > 1, `Hp still grows at power {power}`)
end

assert(not pcall(Difficulty.of, 0.9, 0.5), "a power below 1 is refused")
assert(not pcall(Difficulty.of, 1.2, 1), "a share of 1 would let Hp reach the damage")
print("Difficulty.spec ok")
