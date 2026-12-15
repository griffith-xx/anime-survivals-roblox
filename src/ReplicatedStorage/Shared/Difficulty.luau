--!strict

-- A map's difficulty without Roblox (owner, 2026-12-15): a map has one number, its Power. Enemies on it do `Power` times
-- the damage, and have less than that extra Hp: the Hp bonus is only `hpShare` of the damage bonus, so Hp is always below
-- Power (Power 1.2 and a share of 0.5 give damage x1.2 and Hp x1.1). Power 1 is normal.

local Difficulty = {}

export type Multipliers = { Hp: number, Damage: number }

function Difficulty.of(power: number, hpShare: number): Multipliers
	assert(power >= 1, "Difficulty.of: power is at least 1")
	assert(hpShare >= 0 and hpShare < 1, "Difficulty.of: hpShare is from 0 up to, not including, 1")
	return { Damage = power, Hp = 1 + (power - 1) * hpShare }
end

return Difficulty
