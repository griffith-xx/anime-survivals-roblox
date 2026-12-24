local Upgrades = require("../src/ReplicatedStorage/Shared/Upgrades")
local cfg = require("../src/ReplicatedStorage/Shared/Config/Upgrades")

local rows = cfg.Rows
local prices = rows.Might.Prices
local gold = { SecondsPer = 6, KillsPer = 10 }
local function near(a, b)
	return math.abs(a - b) < 1e-9
end

assert(#prices == 20 and Upgrades.price(0, prices) == 50 and Upgrades.price(19, prices) == 20000, "price is Base * n * n")
assert(Upgrades.price(20, prices) == nil, "no price at the top")
local total = 0
for _, row in rows do
	for _, price in row.Prices do
		total += price
	end
end
assert(total == 1081000, "the whole shop is about 6 months of play, not " .. total)

assert(Upgrades.level({}, "Might", prices) == 0, "not bought is 0")
assert(Upgrades.level({ Might = 99 }, "Might", prices) == 20, "clamped to the top")
assert(Upgrades.level({ Might = -2 }, "Might", prices) == 0, "clamped to 0")
assert(Upgrades.level({ Might = "3" }, "Might", prices) == 0, "not a number is 0")

local left, level = Upgrades.buy(50, {}, "Might", rows)
assert(left == 0 and level == 1, "exactly enough buys")
assert(Upgrades.buy(49, {}, "Might", rows) == nil, "too little Gold")
assert(Upgrades.buy(999999, { Might = 20 }, "Might", rows) == nil, "already at the top")
assert(Upgrades.buy(999999, { Revival = 1 }, "Revival", rows) == nil, "each row has its own top")
for _, id in { "Nope", "Prices", 1, true } :: { any } do
	assert(Upgrades.buy(999999, {}, id, rows) == nil, "unknown id " .. tostring(id))
end
assert(Upgrades.buy(999999, {}, nil, rows) == nil, "no id")

local b = Upgrades.bonus({ Hp = 20, Might = 2, Haste = 5, Swift = 1, Greed = 3, Old = 4 }, rows)
assert(b.hp == 80 and near(b.damage, 0.04) and near(b.cooldown, -0.05), "bonus per stat")
assert(near(b.speed, 0.01) and near(b.gold, 0.09), "bonus per stat, unknown id skipped")

local charges = Upgrades.bonus({ Reroll = 2, Skip = 5, Revival = 1 }, rows)
assert(charges.reroll == 2 and charges.skip == 5 and charges.banish == nil, "one charge a level")
assert(charges.revive == 1, "Revival is one level of revive")

local sum = Upgrades.add({ damage = 0.15 }, { damage = 0.08, hp = 10 })
assert(near(sum.damage, 0.23) and sum.hp == 10, "crest and upgrade bonus add up")
assert(next(Upgrades.add(nil, nil)) == nil, "nothing adds to nothing")

assert(Upgrades.earned(0, 0, 0, gold) == 0, "nothing")
assert(Upgrades.earned(59, 9, 0, gold) == 9, "whole steps only")
assert(Upgrades.earned(60, 100, 0, gold) == 20, "time and kills")
assert(Upgrades.earned(600, 600, 0.5, gold) == 240, "Gold bonus")
assert(Upgrades.earned(60, 0, 0.3, gold) == 13, "Gold bonus without rounding loss")

local mine = { base = 0, gold = 0 }
assert(Upgrades.accrue(mine, 100, 1) == 100, "no bonus yet")
assert(Upgrades.accrue(mine, 100, 1.5) == 100, "a new bonus pays nothing for what is already earned")
assert(Upgrades.accrue(mine, 110, 1.5) == 115, "it raises what comes after")
local steps = { base = 0, gold = 0 }
for base = 1, 60 do
	Upgrades.accrue(steps, base, 1.3)
end
assert(Upgrades.accrue(steps, 60, 1.3) == 78, "small steps add up without rounding loss")

print("Upgrades ok")
