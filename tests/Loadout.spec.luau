local Loadout = require("../src/ReplicatedStorage/Shared/Loadout")

local l = Loadout.new({ "Bolt" })
assert(#l.weapons == 1 and l.weapons[1].id == "Bolt" and l.weapons[1].level == 1 and #l.items == 0)
assert(Loadout.levelOf(l, "weapon", "Bolt") == 1 and Loadout.levelOf(l, "weapon", "Whip") == 0)
assert(Loadout.grant(l, "weapon", "Bolt", 6, 5) and Loadout.levelOf(l, "weapon", "Bolt") == 2) -- owned: level up
assert(Loadout.grant(l, "weapon", "Whip", 6, 5) and #l.weapons == 2) -- new weapon
for _ = 1, 3 do
	assert(Loadout.grant(l, "weapon", "Bolt", 6, 5))
end
assert(Loadout.levelOf(l, "weapon", "Bolt") == 5)
assert(Loadout.grant(l, "weapon", "Bolt", 6, 5) == false and Loadout.levelOf(l, "weapon", "Bolt") == 5) -- at max
assert(Loadout.grant(l, "item", "Might", 6, 5) and #l.items == 1 and #l.weapons == 2) -- separate slots

local withItem = Loadout.new({ "Bolt" }, { Reach = 5 })
assert(#withItem.items == 1 and Loadout.levelOf(withItem, "item", "Reach") == 5, "start items are held at their level")
assert(#Loadout.new({ "Bolt" }).items == 0, "no start items by default")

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
assert(s.Range == 30 and s.Splash == nil, "size leaves the range of a weapon without an arc or a splash alone")
s = Loadout.weaponStats(
	{ Damage = 8, Cooldown = 0.4, Range = 32, Targets = 1, Splash = 2, PerLevel = { Damage = 3, Cooldown = -0.03 } },
	1,
	{ damage = 1, cooldown = 1, pickup = 1, speed = 1, size = 1.4, armor = 1 }
)
assert(math.abs(s.Splash - 2.8) < 1e-9 and s.Range == 32, "size grows the splash circle, not the range")
s = Loadout.weaponStats({
	Damage = 8,
	Cooldown = 0.4,
	Range = 32,
	Targets = 1,
	Splash = 2,
	ReachScale = 2,
	PerLevel = { Damage = 3, Cooldown = -0.03 },
}, 1, { damage = 1, cooldown = 1, pickup = 1, speed = 1, size = 1.4, armor = 1 })
assert(math.abs(s.Splash - 3.6) < 1e-9, "ReachScale 2 doubles what the item adds: 1 + 0.4 * 2 = 1.8 times 2")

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
assert(s.Range == 19.5 and s.Arc == 300, "size lengthens and widens the swing")
s = Loadout.weaponStats(blade, 5, { damage = 1, cooldown = 1, pickup = 1, speed = 1, size = 2, armor = 1 })
assert(s.Arc == 360, "the arc stops at a full circle")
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
m = Loadout.mods(Loadout.new({}, nil, { armor = -1.5 }), items)
assert(math.abs(m.armor - 0.2) < 1e-9, "stacked armor still lets a hit through")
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

-- Luck (the Clover item): with that chance the count is drawn twice and the higher one stands.
local function draws(...: number): () -> number
	local list, i = { ... }, 0
	return function()
		i += 1
		return assert(list[i], "drew more numbers than expected")
	end
end
assert(Loadout.luckyCount(odds, 0, draws(0, 0)) == 1, "no luck: one draw")
assert(Loadout.luckyCount(odds, 0.3, draws(0, 0.3)) == 1, "the luck roll fails: one draw")
assert(Loadout.luckyCount(odds, 0.3, draws(0, 0.29, 0.98)) == 6, "lucky: the higher second draw stands")
assert(Loadout.luckyCount(odds, 0.3, draws(0.98, 0.29, 0)) == 6, "lucky: a lower second draw changes nothing")
local lucky = Loadout.mods(Loadout.new({ "Bolt" }, { Clover = 3 }), { Clover = { Stat = "luck", PerLevel = 0.1 } })
assert(math.abs(lucky.luck - 1.3) < 1e-9, "Clover raises luck by level")

local c = Loadout.new({ "Bolt", "Whip" })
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

-- a max level can differ per id
local caps = function(id: string): number
	return if id == "Reach" then 8 else 5
end
local cap = Loadout.new({}, { Reach = 7, Might = 5 })
assert(Loadout.grant(cap, "item", "Reach", 6, caps) and Loadout.levelOf(cap, "item", "Reach") == 8, "Reach goes to 8")
assert(Loadout.grant(cap, "item", "Reach", 6, caps) == false, "and stops there")
assert(Loadout.grant(cap, "item", "Might", 6, caps) == false, "others stop at 5")
assert(#Loadout.upgradable(cap, caps) == 0, "nothing left to upgrade")
for _, e in cap.items do
	if e.id == "Reach" then
		e.level = 6
	end
end
assert(
	#Loadout.upgradable(cap, caps) == 1 and #Loadout.upgradable(cap, 5) == 0,
	"6 is below Reach's 8, at or above a flat 5"
)

-- a weapon that hits all around: Radius grows with levels and Reach, Knockback does not
local around = {
	Damage = 10,
	Cooldown = 3,
	Range = 0,
	Radius = 8,
	Knockback = 6,
	PerLevel = { Damage = 5, Cooldown = -0.25, Radius = 1 },
}
s = Loadout.weaponStats(around, 1, one)
assert(s.Radius == 8 and s.Knockback == 6, "level 1: the base radius and knockback")
s = Loadout.weaponStats(around, 5, one)
assert(s.Radius == 12 and s.Cooldown == 2, "level 5: radius 12 and a pulse every 2 seconds")
s = Loadout.weaponStats(around, 1, { damage = 1, cooldown = 1, pickup = 1, speed = 1, size = 1.4, armor = 1 })
assert(math.abs(s.Radius - 11.2) < 1e-9 and s.Knockback == 6, "Reach grows the radius and leaves the knockback alone")
around.ReachScale = 2
s = Loadout.weaponStats(around, 1, { damage = 1, cooldown = 1, pickup = 1, speed = 1, size = 1.4, armor = 1 })
assert(math.abs(s.Radius - 14.4) < 1e-9, "ReachScale 2 doubles what Reach adds to the radius")
s = Loadout.weaponStats(def, 1, one)
assert(s.Radius == nil and s.Knockback == nil, "a weapon without them returns none")

-- a weapon that fires along a lane: Range is its length, Width its width; Reach grows both, levels grow the length
local lane = {
	Damage = 8,
	Cooldown = 2,
	Range = 14,
	Width = 4,
	Knockback = 5,
	PerLevel = { Damage = 4, Cooldown = -0.2, Range = 1.5 },
}
s = Loadout.weaponStats(lane, 1, one)
assert(s.Range == 14 and s.Width == 4 and s.Knockback == 5, "level 1: the base length, width and knockback")
s = Loadout.weaponStats(lane, 5, one)
assert(s.Range == 20 and s.Width == 4, "level 5: 6 studs longer, as wide")
s = Loadout.weaponStats(lane, 1, { damage = 1, cooldown = 1, pickup = 1, speed = 1, size = 1.5, armor = 1 })
assert(math.abs(s.Range - 21) < 1e-9 and math.abs(s.Width - 6) < 1e-9, "Reach 1.5 lengthens and widens it by half")
assert(Loadout.weaponStats(def, 1, one).Width == nil, "a weapon without a Width returns none")

-- a crest adds a bonus on top of the items (docs/superpowers/specs/2026-12-10-kit-system-design.md)
local crested = Loadout.mods(Loadout.new({}, nil, { damage = 0.15 }), items)
assert(math.abs(crested.damage - 1.15) < 1e-9 and crested.cooldown == 1, "a crest bonus raises its stat from the start")
local both = Loadout.new({}, { Might = 1 }, { damage = 0.15 })
assert(math.abs(Loadout.mods(both, items).damage - 1.30) < 1e-9, "the crest bonus and the item Might add up")
Loadout.grant(both, "item", "Might", 6, 5)
assert(math.abs(Loadout.mods(both, items).damage - 1.45) < 1e-9, "and keep adding when the item levels up")
local broken = Loadout.new({ "Katana" }, { Guard = 1 }, { damage = 0.15 })
assert(#broken.items == 1 and Loadout.levelOf(broken, "item", "Guard") == 1, "a crest item is a normal held item")
assert(math.abs(Loadout.mods(broken, items).armor - 0.92) < 1e-9, "Guard level 1 takes 8% less damage")
local plain = Loadout.new({ "Bolt" })
assert(next(plain.bonus) == nil, "no bonus given: an empty table")
for stat, value in Loadout.neutral() do
	assert((Loadout.mods(plain, items) :: any)[stat] == value, "no bonus behaves as before")
end
local odd = Loadout.mods(Loadout.new({}, nil, { nonsense = 5 }), items)
assert(odd.damage == 1 and (odd :: any).nonsense == nil, "an unknown bonus key is ignored")

print("Loadout ok")

-- Targets grow with PerLevel.Targets, rounded down: 0.5 a level is one more strike every second level
do
	local def =
		{ Damage = 1, Cooldown = 1, Range = 1, Targets = 1, PerLevel = { Damage = 0, Cooldown = 0, Targets = 0.5 } }
	local mods = Loadout.mods(Loadout.new({}), {})
	local function at(level: number)
		return Loadout.weaponStats(def, level, mods).Targets
	end
	assert(at(1) == 1 and at(2) == 1 and at(3) == 2 and at(4) == 2 and at(5) == 3, "one more target every second level")
	def.PerLevel.Targets = nil
	assert(at(5) == 1, "no PerLevel.Targets keeps Targets")
	def.Targets = nil
	assert(at(5) == nil, "no Targets stays nil")
end

-- Splash grows with PerLevel.Splash: a weapon can start with none (level 1 hurts only its target)
do
	local def = { Damage = 1, Cooldown = 1, Range = 1, Splash = 0, PerLevel = { Damage = 0, Cooldown = 0, Splash = 1 } }
	local mods = Loadout.mods(Loadout.new({}), {})
	assert(Loadout.weaponStats(def, 1, mods).Splash == 0, "no splash at level 1")
	assert(Loadout.weaponStats(def, 5, mods).Splash == 4, "one stud more every level")
	def.PerLevel.Splash = nil
	def.Splash = 2
	assert(Loadout.weaponStats(def, 5, mods).Splash == 2, "no PerLevel.Splash keeps Splash")
end

-- A weapon that leaves things behind or flies: its time grows by level, its flying width by Reach.
local left = {
	Damage = 1,
	Cooldown = 1,
	Range = 0,
	Duration = 2,
	HitRadius = 3,
	PerLevel = { Damage = 0, Cooldown = 0, Duration = 0.5 },
}
local grown = Loadout.weaponStats(left, 3, { damage = 1, cooldown = 1, pickup = 1, speed = 1, size = 2, armor = 1 })
assert(grown.Duration == 3 and grown.HitRadius == 6, "Duration grows by level and HitRadius by Reach")

local learner = Loadout.mods(
	Loadout.new({ "Bolt" }, { Insight = 2, Fortune = 3 }, { gold = 0.2 }),
	{ Insight = { Stat = "xp", PerLevel = 0.08 }, Fortune = { Stat = "gold", PerLevel = 0.1 } }
)
assert(math.abs(learner.xp - 1.16) < 1e-9, "Insight raises XP by level")
assert(math.abs(learner.gold - 1.5) < 1e-9, "Fortune adds to the Gold upgrade")

-- CloneScroll (projectiles), SpiritMask (crit) and NoodleBowl (regen) start at 0 and add up per level; a fan's Count and
-- a weapon's Targets grow with the extra projectiles
do
	local neutral = Loadout.neutral()
	assert(neutral.regen == 0 and neutral.crit == 0 and neutral.projectiles == 0, "the new stats start at 0")
	local items = {
		CloneScroll = { Stat = "projectiles", PerLevel = 1 },
		SpiritMask = { Stat = "crit", PerLevel = 0.05 },
		NoodleBowl = { Stat = "regen", PerLevel = 0.005 },
	}
	local held = Loadout.new({}, { CloneScroll = 2, SpiritMask = 3, NoodleBowl = 2 })
	local m = Loadout.mods(held, items)
	assert(m.projectiles == 2 and math.abs(m.crit - 0.15) < 1e-9 and math.abs(m.regen - 0.01) < 1e-9, "levels add up")
	local fan = { Damage = 1, Cooldown = 1, Range = 1, Count = 3, PerLevel = { Damage = 0, Cooldown = 0, Count = 1 } }
	assert(Loadout.weaponStats(fan, 1, neutral).Count == 3, "a fan starts with Count shots")
	assert(Loadout.weaponStats(fan, 3, neutral).Count == 5, "PerLevel.Count adds a shot a level")
	assert(Loadout.weaponStats(fan, 3, m).Count == 7, "CloneScroll adds its projectiles")
	local strike = { Damage = 1, Cooldown = 1, Range = 1, Targets = 1, PerLevel = { Damage = 0, Cooldown = 0 } }
	assert(Loadout.weaponStats(strike, 1, m).Targets == 3, "and strikes for a weapon with Targets")
	assert(neutral.maxhp == 0, "Vitality's max HP starts at 0")
	local vit = Loadout.mods(Loadout.new({}, { Vitality = 3 }), { Vitality = { Stat = "maxhp", PerLevel = 20 } })
	assert(vit.maxhp == 60, "Vitality adds its flat HP for each level")
	local plain = { Damage = 1, Cooldown = 1, Range = 1, PerLevel = { Damage = 0, Cooldown = 0 } }
	assert(
		Loadout.weaponStats(plain, 1, m).Count == nil and Loadout.weaponStats(plain, 1, m).Targets == nil,
		"no Count, no Targets: unchanged"
	)
end
print("Loadout projectiles ok")

do
	-- The mage items' stats (Ward Charm, Frost Amulet, Phoenix Feather, Arcane Focus, Soul Vial, Blink Cloak).
	local neutral = Loadout.neutral()
	assert(
		neutral.ward == 0 and neutral.chill == 0 and neutral.revive == 0 and neutral.leech == 0 and neutral.dodge == 0,
		"the amount stats start at 0"
	)
	assert(neutral.duration == 1, "duration is a multiplier that starts at 1")
	local focus =
		Loadout.mods(Loadout.new({}, { ArcaneFocus = 2 }), { ArcaneFocus = { Stat = "duration", PerLevel = 0.15 } })
	assert(math.abs(focus.duration - 1.3) < 1e-9, "Arcane Focus level 2 is x1.3")
	local lasting = { Damage = 1, Cooldown = 1, Range = 1, Duration = 2, PerLevel = { Damage = 0, Cooldown = 0 } }
	assert(
		math.abs(Loadout.weaponStats(lasting, 1, focus).Duration - 2.6) < 1e-9,
		"Duration is scaled by mods.duration"
	)
	local nova = {
		Damage = 1,
		Cooldown = 1,
		Range = 0,
		Radius = 10,
		Slow = 0.5,
		SlowSeconds = 2,
		PerLevel = { Damage = 0, Cooldown = 0, SlowSeconds = 0.3 },
	}
	local n3 = Loadout.weaponStats(nova, 3, neutral)
	assert(n3.Slow == 0.5 and math.abs(n3.SlowSeconds - 2.6) < 1e-9, "SlowSeconds grows with the level")
	assert(math.abs(Loadout.weaponStats(nova, 3, focus).SlowSeconds - 3.38) < 1e-9, "and is scaled by mods.duration")
	local owl = { Damage = 1, Cooldown = 1, Range = 1, Owls = 1, PerLevel = { Damage = 0, Cooldown = 0, Owls = 0.5 } }
	assert(Loadout.weaponStats(owl, 5, neutral).Owls == 3, "one owl more at levels 3 and 5")
	assert(Loadout.weaponStats(owl, 2, neutral).Owls == 1, "level 2 still has one")
	local clone =
		Loadout.mods(Loadout.new({}, { CloneScroll = 3 }), { CloneScroll = { Stat = "projectiles", PerLevel = 1 } })
	assert(Loadout.weaponStats(owl, 5, clone).Owls == 3, "Clone Scroll does not add owls")
	assert(Loadout.weaponStats(lasting, 1, neutral).Owls == nil, "no Owls, no Owls")
	local ring = { Damage = 1, Cooldown = 1, Range = 1, Turns = 1, PerLevel = { Damage = 0, Cooldown = 0, Turns = 0.5 } }
	assert(Loadout.weaponStats(ring, 5, neutral).Turns == 3, "one turn more at levels 3 and 5")
	assert(Loadout.weaponStats(ring, 5, clone).Turns == 3, "Clone Scroll does not add turns")
	assert(Loadout.weaponStats(ring, 5, clone).Count == nil, "a Wind Ring has no Count for Clone Scroll to add to")
end
do
	-- Prism Beam: Count is the number of rays the beam breaks into, one more at levels 3 and 5, and Clone Scroll adds one
	-- for each projectile it gives.
	-- (the weapon files use Color3, so a def of the same shape stands in; RealConfig.spec checks the real file)
	local prism = {
		Damage = 25,
		Cooldown = 1.8,
		Range = 35,
		Width = 2.5,
		Count = 3,
		PerLevel = { Damage = 6, Cooldown = -0.1, Range = 2, Count = 0.5 },
	}
	local neutral = Loadout.neutral()
	assert(Loadout.weaponStats(prism, 1, neutral).Count == 3, "three rays without Clone Scroll")
	assert(Loadout.weaponStats(prism, 2, neutral).Count == 3, "still three at level 2")
	assert(Loadout.weaponStats(prism, 3, neutral).Count == 4, "one more at level 3")
	assert(Loadout.weaponStats(prism, 5, neutral).Count == 5, "and one more at level 5")
	local scrolled = Loadout.neutral()
	scrolled.projectiles = 2
	assert(Loadout.weaponStats(prism, 1, scrolled).Count == 5, "Clone Scroll level 2 gives 2 more rays")
end
print("Loadout mage stats ok")

-- A weapon with Armor (Sanctuary) lowers the damage its holder takes, only for a caller that passes the weapons.
do
	local l = Loadout.new({ "Sanctuary" })
	local weapons = { Sanctuary = { Armor = -0.25 } }
	assert(Loadout.mods(l, {}, weapons).armor == 0.75, "the held weapon's Armor is added")
	assert(Loadout.mods(l, {}).armor == 1, "no weapons table, no weapon Armor")
	assert(Loadout.mods(Loadout.new({ "Seal" }), {}, weapons).armor == 1, "another weapon adds nothing")
end
