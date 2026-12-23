local Upgrades = require("../src/ReplicatedStorage/Shared/Upgrades")
local cfg = require("../src/ReplicatedStorage/Shared/Config/Upgrades")

local rows, prices = cfg.Rows, cfg.Prices
local gold = { SecondsPer = 6, KillsPer = 10 }
local function near(a, b)
	return math.abs(a - b) < 1e-9
end

assert(Upgrades.price(0, prices) == 50 and Upgrades.price(4, prices) == 500, "price of the next level")
assert(Upgrades.price(5, prices) == nil, "no price at the top")

assert(Upgrades.level({}, "Might", prices) == 0, "not bought is 0")
assert(Upgrades.level({ Might = 9 }, "Might", prices) == 5, "clamped to the top")
assert(Upgrades.level({ Might = -2 }, "Might", prices) == 0, "clamped to 0")
assert(Upgrades.level({ Might = "3" }, "Might", prices) == 0, "not a number is 0")

local left, level = Upgrades.buy(50, {}, "Might", rows, prices)
assert(left == 0 and level == 1, "exactly enough buys")
assert(Upgrades.buy(49, {}, "Might", rows, prices) == nil, "too little Gold")
assert(Upgrades.buy(9999, { Might = 5 }, "Might", rows, prices) == nil, "already at the top")
for _, id in { "Nope", "Prices", 1, true } :: { any } do
	assert(Upgrades.buy(9999, {}, id, rows, prices) == nil, "unknown id " .. tostring(id))
end
assert(Upgrades.buy(9999, {}, nil, rows, prices) == nil, "no id")

local b = Upgrades.bonus({ Hp = 5, Might = 2, Haste = 5, Swift = 1, Greed = 3, Old = 4 }, rows, prices)
assert(b.hp == 50 and near(b.damage, 0.08) and near(b.cooldown, -0.15), "bonus per stat")
assert(near(b.speed, 0.02) and near(b.gold, 0.3), "bonus per stat, unknown id skipped")

local charges = Upgrades.bonus({ Reroll = 2, Skip = 5 }, rows, prices)
assert(charges.reroll == 2 and charges.skip == 5 and charges.banish == nil, "one charge a level")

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
