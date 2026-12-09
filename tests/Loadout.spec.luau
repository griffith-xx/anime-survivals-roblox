local Loadout = require("../src/ReplicatedStorage/Shared/Loadout")

local l = Loadout.new({ "Bolt" })
assert(#l.weapons == 1 and l.weapons[1].id == "Bolt" and l.weapons[1].level == 1 and #l.items == 0)
assert(Loadout.levelOf(l, "weapon", "Bolt") == 1 and Loadout.levelOf(l, "weapon", "Lance") == 0)
assert(Loadout.grant(l, "weapon", "Bolt", 6, 5) and Loadout.levelOf(l, "weapon", "Bolt") == 2) -- owned: level up
assert(Loadout.grant(l, "weapon", "Lance", 6, 5) and #l.weapons == 2) -- new weapon
for _ = 1, 3 do
	assert(Loadout.grant(l, "weapon", "Bolt", 6, 5))
end
assert(Loadout.levelOf(l, "weapon", "Bolt") == 5)
assert(Loadout.grant(l, "weapon", "Bolt", 6, 5) == false and Loadout.levelOf(l, "weapon", "Bolt") == 5) -- at max
assert(Loadout.grant(l, "item", "Might", 6, 5) and #l.items == 1 and #l.weapons == 2) -- separate slots

local full = Loadout.new({ "A", "B" })
assert(Loadout.grant(full, "weapon", "C", 2, 5) == false and #full.weapons == 2) -- no free slot
assert(Loadout.grant(full, "weapon", "A", 2, 5) and Loadout.levelOf(full, "weapon", "A") == 2) -- upgrade still allowed

local def = { Damage = 15, Cooldown = 0.5, Range = 30, Targets = 3, PerLevel = { Damage = 5, Cooldown = -0.1 } }
local one = { damage = 1, cooldown = 1, pickup = 1, speed = 1, size = 1, armor = 1 }
local s = Loadout.weaponStats(def, 1, one)
assert(s.Damage == 15 and s.Cooldown == 0.5 and s.Range == 30 and s.Targets == 3)
s = Loadout.weaponStats(def, 3, { damage = 2, cooldown = 0.5, pickup = 1, speed = 1, size = 1, armor = 1 })
assert(s.Damage == 50 and math.abs(s.Cooldown - 0.15) < 1e-9) -- (15 + 10) * 2 and (0.5 - 0.2) * 0.5
assert(
	Loadout.weaponStats(def, 5, { damage = 1, cooldown = 0.01, pickup = 1, speed = 1, size = 1, armor = 1 }).Cooldown
		== 0.1
) -- floor
s = Loadout.weaponStats(def, 1, { damage = 1, cooldown = 1, pickup = 1, speed = 1, size = 1.4, armor = 1 })
assert(math.abs(s.Range - 42) < 1e-9, "size scales the range of a weapon without an arc")

local blade = {
	Damage = 20,
	Cooldown = 0.9,
	Range = 9,
	Arc = 120,
	PerLevel = { Damage = 5, Cooldown = -0.05, Range = 1, Arc = 20 },
}
s = Loadout.weaponStats(blade, 1, one)
assert(s.Range == 9 and s.Arc == 120, "level 1 has the base range and arc")
s = Loadout.weaponStats(blade, 5, one)
assert(s.Range == 13 and s.Arc == 200, "each level makes the swing longer and wider")
s = Loadout.weaponStats(blade, 5, { damage = 1, cooldown = 1, pickup = 1, speed = 1, size = 1.5, armor = 1 })
assert(s.Range == 19.5 and s.Arc == 200, "size lengthens the swing and leaves the arc alone")
assert(Loadout.weaponStats(def, 5, one).Arc == nil, "a weapon without an arc gets none")

local items = {
	Might = { Stat = "damage", PerLevel = 0.15 },
	Haste = { Stat = "cooldown", PerLevel = -0.08 },
	Magnet = { Stat = "pickup", PerLevel = 0.4 },
	Swift = { Stat = "speed", PerLevel = 0.06 },
	Reach = { Stat = "size", PerLevel = 0.08 },
	Guard = { Stat = "armor", PerLevel = -0.08 },
}
local m = Loadout.mods(Loadout.new({}), items)
assert(m.damage == 1 and m.cooldown == 1 and m.pickup == 1)
assert(m.speed == 1 and m.size == 1 and m.armor == 1, "no items: neutral speed, size and armor")
local li = Loadout.new({})
Loadout.grant(li, "item", "Might", 6, 5)
Loadout.grant(li, "item", "Might", 6, 5)
Loadout.grant(li, "item", "Haste", 6, 5)
Loadout.grant(li, "item", "Unknown", 6, 5)
m = Loadout.mods(li, items)
assert(math.abs(m.damage - 1.3) < 1e-9 and math.abs(m.cooldown - 0.92) < 1e-9 and m.pickup == 1)
local gear = Loadout.new({})
for _ = 1, 5 do
	Loadout.grant(gear, "item", "Swift", 6, 5)
	Loadout.grant(gear, "item", "Reach", 6, 5)
	Loadout.grant(gear, "item", "Guard", 6, 5)
end
m = Loadout.mods(gear, items)
assert(math.abs(m.speed - 1.3) < 1e-9, "Swift at level 5: 30% faster")
assert(math.abs(m.size - 1.4) < 1e-9, "Reach at level 5: 40% larger")
assert(math.abs(m.armor - 0.6) < 1e-9, "Guard at level 5: 40% less damage taken")
assert(m.damage == 1 and m.cooldown == 1 and m.pickup == 1, "each item moves only its own stat")
local u = Loadout.new({ "Bolt" })
Loadout.grant(u, "item", "Might", 6, 5)
local list = Loadout.upgradable(u, 5)
assert(#list == 2 and list[1].kind == "weapon" and list[1].id == "Bolt" and list[2].kind == "item")
for _ = 1, 4 do
	Loadout.grant(u, "weapon", "Bolt", 6, 5)
end
list = Loadout.upgradable(u, 5)
assert(#list == 1 and list[1].id == "Might") -- maxed entries drop out
assert(#Loadout.upgradable(u, 1) == 0) -- everything at max
local odds = { 50, 25, 12, 7, 4, 2 }
assert(Loadout.chestCount(odds, 0) == 1 and Loadout.chestCount(odds, 0.4999) == 1)
assert(Loadout.chestCount(odds, 0.5) == 2 and Loadout.chestCount(odds, 0.75) == 3)
assert(Loadout.chestCount(odds, 0.98) == 6 and Loadout.chestCount(odds, 0.9999) == 6)

local c = Loadout.new({ "Bolt", "Lance" })
Loadout.grant(c, "item", "Might", 6, 5)
local function first(): number
	return 1
end
local got = Loadout.chestRoll(c, 5, 6, first) -- 6 rolled, only 3 held: 3, each once
assert(#got == 3)
local seen = {}
for _, g in got do
	assert(not seen[g.id])
	seen[g.id] = true
end
assert(#Loadout.chestRoll(c, 5, 2, first) == 2)
assert(#Loadout.chestRoll(c, 1, 6, first) == 0) -- everything at max
assert(Loadout.levelOf(c, "weapon", "Bolt") == 1) -- rolling grants nothing
print("Loadout ok")
