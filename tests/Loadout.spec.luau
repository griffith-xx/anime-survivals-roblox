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
local one = { damage = 1, cooldown = 1, pickup = 1 }
local s = Loadout.weaponStats(def, 1, one)
assert(s.Damage == 15 and s.Cooldown == 0.5 and s.Range == 30 and s.Targets == 3)
s = Loadout.weaponStats(def, 3, { damage = 2, cooldown = 0.5, pickup = 1 })
assert(s.Damage == 50 and math.abs(s.Cooldown - 0.15) < 1e-9) -- (15 + 10) * 2 and (0.5 - 0.2) * 0.5
assert(Loadout.weaponStats(def, 5, { damage = 1, cooldown = 0.01, pickup = 1 }).Cooldown == 0.1) -- floor

local items = {
	Might = { Stat = "damage", PerLevel = 0.15 },
	Haste = { Stat = "cooldown", PerLevel = -0.08 },
	Magnet = { Stat = "pickup", PerLevel = 0.4 },
}
local m = Loadout.mods(Loadout.new({}), items)
assert(m.damage == 1 and m.cooldown == 1 and m.pickup == 1)
local li = Loadout.new({})
Loadout.grant(li, "item", "Might", 6, 5)
Loadout.grant(li, "item", "Might", 6, 5)
Loadout.grant(li, "item", "Haste", 6, 5)
Loadout.grant(li, "item", "Unknown", 6, 5)
m = Loadout.mods(li, items)
assert(math.abs(m.damage - 1.3) < 1e-9 and math.abs(m.cooldown - 0.92) < 1e-9 and m.pickup == 1)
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
print("Loadout ok")
