--!strict

-- What one player holds: weapons and items, each with a level. Pure rules, no Roblox.

export type Entry = { id: string, level: number }
-- bonus is what the equipped crest adds to a stat (damage = 0.15 is +15%), in the unit of an item's PerLevel.
export type Loadout = { weapons: { Entry }, items: { Entry }, bonus: { [string]: number } }
-- speed multiplies walking speed, size the hit area of every weapon, armor the damage taken, xp the gems the player
-- collects and gold the Gold earned. luck - 1 is the chance of a chest drawing its count twice. regen is the share of
-- max HP healed each second, crit the chance of a critical hit, projectiles the extra ones a multi-shot weapon fires and
-- maxhp the extra max HP, a flat number (Vitality); these four start at 0, not 1. The mage items add ward (the level of
-- Ward Charm), chill (chance a hit slows), revive (level of Phoenix Feather), leech (level of Soul Vial) and dodge (level of
-- Blink Cloak), also from 0, and duration, a multiplier of what lasts that starts at 1 (Arcane Focus).
export type Mods = {
	damage: number,
	cooldown: number,
	pickup: number,
	speed: number,
	size: number,
	armor: number,
	xp: number,
	gold: number,
	luck: number,
	regen: number,
	crit: number,
	projectiles: number,
	maxhp: number,
	ward: number,
	chill: number,
	revive: number,
	duration: number,
	leech: number,
	dodge: number,
}

local MIN_COOLDOWN = 0.1
local MIN_ARMOR = 0.2 -- the least share of a hit that gets through, however many sources of armor add up (a proposal)

-- A max level is one number for every id, or a function from id to its own max.
export type MaxLevel = number | (id: string) -> number

local function capOf(max: MaxLevel, id: string): number
	return if type(max) == "number" then max else max(id)
end

local Loadout = {}

function Loadout.new(startWeapons: { string }, startItems: { [string]: number }?, bonus: { [string]: number }?): Loadout
	local weapons: { Entry } = {}
	for _, id in startWeapons do
		table.insert(weapons, { id = id, level = 1 })
	end
	local items: { Entry } = {}
	for id, level in startItems or {} do
		table.insert(items, { id = id, level = level })
	end
	return { weapons = weapons, items = items, bonus = table.clone(bonus or {}) }
end

local function listOf(l: Loadout, kind: string): { Entry }
	return if kind == "weapon" then l.weapons else l.items
end

function Loadout.levelOf(l: Loadout, kind: string, id: string): number
	for _, e in listOf(l, kind) do
		if e.id == id then
			return e.level
		end
	end
	return 0
end

-- Levels up a held entry, or adds a new one at level 1 when a slot is free. False changes nothing.
function Loadout.grant(l: Loadout, kind: string, id: string, slots: number, maxLevel: MaxLevel): boolean
	local list = listOf(l, kind)
	for _, e in list do
		if e.id == id then
			if e.level >= capOf(maxLevel, id) then
				return false
			end
			e.level += 1
			return true
		end
	end
	if #list >= slots then
		return false
	end
	table.insert(list, { id = id, level = 1 })
	return true
end

-- Every held entry below maxLevel, weapons first.
function Loadout.upgradable(l: Loadout, maxLevel: MaxLevel): { { kind: string, id: string } }
	local out = {}
	for _, kind in { "weapon", "item" } do
		for _, e in listOf(l, kind) do
			if e.level < capOf(maxLevel, e.id) then
				table.insert(out, { kind = kind, id = e.id })
			end
		end
	end
	return out
end

-- How many upgrades a chest gives. odds[n] is the weight of n; r is in [0, 1).
function Loadout.chestCount(odds: { number }, r: number): number
	local total = 0
	for _, weight in odds do
		total += weight
	end
	local left = r * total
	for count, weight in odds do
		left -= weight
		if left < 0 then
			return count
		end
	end
	return #odds
end

-- The count of a chest opened with `luck` (0 to 1): with that chance it is drawn a second time and the higher one
-- stands. `random` returns a number in [0, 1).
function Loadout.luckyCount(odds: { number }, luck: number, random: () -> number): number
	local count = Loadout.chestCount(odds, random())
	if random() < luck then
		count = math.max(count, Loadout.chestCount(odds, random()))
	end
	return count
end

-- Up to `count` different upgradable entries. `pick` returns an integer 1..n.
function Loadout.chestRoll(
	l: Loadout,
	maxLevel: MaxLevel,
	count: number,
	pick: (n: number) -> number
): { { kind: string, id: string } }
	local choices = Loadout.upgradable(l, maxLevel)
	local out = {}
	while #out < count and #choices > 0 do
		table.insert(out, table.remove(choices, pick(#choices)) :: { kind: string, id: string })
	end
	return out
end

-- Each stat is a multiplier: 1 plus the crest's bonus plus PerLevel * level for every held item that has that Stat
-- (regen, crit, projectiles and maxhp are amounts that start at 0).
function Loadout.neutral(): Mods
	return {
		damage = 1,
		cooldown = 1,
		pickup = 1,
		speed = 1,
		size = 1,
		armor = 1,
		xp = 1,
		gold = 1,
		luck = 1,
		regen = 0,
		crit = 0,
		projectiles = 0,
		maxhp = 0,
		ward = 0,
		chill = 0,
		revive = 0,
		duration = 1,
		leech = 0,
		dodge = 0,
	}
end

function Loadout.mods(
	l: Loadout,
	items: { [string]: { Stat: string, PerLevel: number } },
	weapons: { [string]: any }? -- a held weapon with Armor adds it (Sanctuary)
): Mods
	local mods: Mods = Loadout.neutral()
	for stat, value in l.bonus do
		if (mods :: any)[stat] ~= nil then
			(mods :: any)[stat] += value
		end
	end
	for _, e in l.items do
		local def = items[e.id]
		if def then
			(mods :: any)[def.Stat] += def.PerLevel * e.level
		end
	end
	if weapons then
		for _, e in l.weapons do
			local def = weapons[e.id]
			if def then
				mods.armor += def.Armor or 0
			end
		end
	end
	mods.armor = math.max(MIN_ARMOR, mods.armor) -- below 0 a hit would heal
	return mods
end

-- size grows the hit area: a swing with an arc gets longer and wider (the arc stops at a full circle), and a
-- weapon with a Splash hurts a bigger circle around its target. Other weapons keep their range. A weapon's
-- ReachScale says how strongly the Reach item acts on it: 1 (the default) is the item's own percentage, 2 doubles it.
function Loadout.weaponStats(
	def: {
		Damage: number,
		Cooldown: number,
		Range: number,
		Targets: number?,
		Count: number?, -- how many shots a fan fires
		Arc: number?,
		Splash: number?,
		Radius: number?, -- hits everything within it of the player
		Width: number?, -- with Range as its length, a lane in front of the player
		Knockback: number?, -- studs a hit enemy is pushed away
		Duration: number?, -- seconds a thing left on the ground lasts
		Slow: number?, -- share of walking speed a hit enemy loses (Frost Nova)
		SlowSeconds: number?, -- for how long
		Owls: number?, -- how many owls a Spirit Owl holds
		HitRadius: number?, -- of a thing that flies (Wind Ring)
		Turns: number?, -- how often a Wind Ring turns before it flies off
		ReachScale: number?,
		PerLevel: {
			Damage: number,
			Cooldown: number,
			Range: number?,
			Arc: number?,
			Radius: number?,
			Targets: number?,
			Count: number?,
			Splash: number?,
			Duration: number?,
			SlowSeconds: number?,
			Owls: number?,
			Turns: number?,
		},
	},
	level: number,
	mods: Mods
): {
	Damage: number,
	Cooldown: number,
	Range: number,
	Targets: number?,
	Count: number?,
	Arc: number?,
	Splash: number?,
	Radius: number?,
	Width: number?,
	Knockback: number?,
	Duration: number?,
	HitRadius: number?,
	Slow: number?,
	SlowSeconds: number?,
	Owls: number?,
	Turns: number?,
}
	local up = level - 1
	local range = def.Range + (def.PerLevel.Range or 0) * up
	local arc = if def.Arc then def.Arc + (def.PerLevel.Arc or 0) * up else nil
	local grow = 1 + (mods.size - 1) * (def.ReachScale or 1)
	if arc or def.Width then
		range *= grow
	end
	if arc then
		arc = math.min(360, arc * grow)
	end
	return {
		Damage = (def.Damage + def.PerLevel.Damage * up) * mods.damage,
		Cooldown = math.max(MIN_COOLDOWN, (def.Cooldown + def.PerLevel.Cooldown * up) * mods.cooldown),
		Range = range,
		-- CloneScroll's extra projectiles: one more strike for a weapon with Targets, one more shot for a fan.
		Targets = if def.Targets
			then math.floor(def.Targets + (def.PerLevel.Targets or 0) * up) + math.floor(mods.projectiles or 0)
			else nil,
		Count = if def.Count
			then math.floor(def.Count + (def.PerLevel.Count or 0) * up) + math.floor(mods.projectiles or 0)
			else nil,
		Arc = arc,
		Splash = if def.Splash then (def.Splash + (def.PerLevel.Splash or 0) * up) * grow else nil,
		Radius = if def.Radius then (def.Radius + (def.PerLevel.Radius or 0) * up) * grow else nil,
		Width = if def.Width then def.Width * grow else nil,
		Knockback = def.Knockback,
		Duration = if def.Duration
			then (def.Duration + (def.PerLevel.Duration or 0) * up) * (mods.duration or 1)
			else nil,
		HitRadius = if def.HitRadius then def.HitRadius * grow else nil,
		Slow = def.Slow,
		SlowSeconds = if def.SlowSeconds
			then (def.SlowSeconds + (def.PerLevel.SlowSeconds or 0) * up) * (mods.duration or 1)
			else nil,
		-- Clone Scroll adds no owls: they hover and hunt, they are not shots.
		Owls = if def.Owls then math.floor(def.Owls + (def.PerLevel.Owls or 0) * up) else nil,
		-- Clone Scroll adds no turns either: a Wind Ring is one ring.
		Turns = if def.Turns then math.floor(def.Turns + (def.PerLevel.Turns or 0) * up) else nil,
	}
end

return Loadout
