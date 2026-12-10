--!strict

-- Charm rules without Roblox: what a new profile owns, which charm a run uses, what the config may hold, and the
-- bonus text of the window. A charm is a row of Config.Charms.

export type Row = {
	Name: string,
	Tier: string,
	Free: boolean?,
	Weapon: string,
	Items: { [string]: number }?,
	Bonus: { [string]: number }?,
}

export type Rules = {
	weapons: { [string]: any },
	items: { [string]: any },
	stats: { [string]: any },
	tiers: { string },
	itemSlots: number,
	maxLevel: (id: string) -> number,
}

local Charm = {}

local function sortedKeys(t: { [string]: any }): { string }
	local keys = {}
	for key in t do
		table.insert(keys, key)
	end
	table.sort(keys)
	return keys
end

-- Ids of the free charms (every player owns them), sorted.
function Charm.freeIds(charms: { [string]: Row }): { string }
	local out = {}
	for _, id in sortedKeys(charms) do
		if charms[id].Free then
			table.insert(out, id)
		end
	end
	return out
end

-- The data of a player who has none yet: every free charm, the first one equipped.
function Charm.newProfile(charms: { [string]: Row }): { Charms: { [string]: boolean }, Equipped: string }
	local free = Charm.freeIds(charms)
	local owned: { [string]: boolean } = {}
	for _, id in free do
		owned[id] = true
	end
	return { Charms = owned, Equipped = free[1] }
end

-- Free charms belong to everyone, also to a player saved before the charm was added; the rest only when granted.
function Charm.owns(owned: { [string]: boolean }, id: string, charms: { [string]: Row }): boolean
	local row = charms[id]
	return row ~= nil and (row.Free == true or owned[id] == true)
end

-- The charm a run uses: the equipped one, or the first free one when it is not owned or no longer exists.
function Charm.resolveEquipped(owned: { [string]: boolean }, equipped: string?, charms: { [string]: Row }): string
	if equipped ~= nil and Charm.owns(owned, equipped, charms) then
		return equipped
	end
	return Charm.freeIds(charms)[1]
end

-- "+15% Might" for each stat of a bonus, in stat order. The percent is the size of the number: a Haste bonus is
-- stored negative (it shortens the cooldown) and reads as a plus. A stat no item has is skipped.
function Charm.bonusLines(
	bonus: { [string]: number }?,
	items: { [string]: { Stat: string, PerLevel: number } }
): { string }
	local out = {}
	for _, stat in sortedKeys((bonus or {}) :: any) do
		local name = nil
		for _, id in sortedKeys(items) do
			if items[id].Stat == stat then
				name = id
				break
			end
		end
		if name then
			table.insert(out, `+{math.floor(math.abs((bonus :: any)[stat]) * 100 + 0.5)}% {name}`)
		end
	end
	return out
end

-- Stops the server at start on a typo in Config.Charms, instead of in the middle of a run.
function Charm.validate(charms: { [string]: Row }, rules: Rules)
	local tiers: { [string]: boolean } = {}
	for _, tier in rules.tiers do
		tiers[tier] = true
	end
	for id, row in charms do
		assert(type(row.Name) == "string", `Config.Charms.{id}: Name is a string`)
		assert(tiers[row.Tier], `Config.Charms.{id}: unknown Tier {tostring(row.Tier)}`)
		assert(rules.weapons[row.Weapon], `Config.Charms.{id}: no weapon {tostring(row.Weapon)}`)
		local count = 0
		for itemId, level in row.Items or {} do
			count += 1
			assert(rules.items[itemId], `Config.Charms.{id}: no item {itemId}`)
			assert(
				type(level) == "number" and level >= 1 and level <= rules.maxLevel(itemId),
				`Config.Charms.{id}: item {itemId} must start at a level from 1 to its maximum`
			)
		end
		assert(count <= rules.itemSlots, `Config.Charms.{id}: {count} items, only {rules.itemSlots} slots`)
		for stat, value in row.Bonus or {} do
			assert(rules.stats[stat] ~= nil, `Config.Charms.{id}: unknown bonus stat {stat}`)
			assert(type(value) == "number", `Config.Charms.{id}: bonus {stat} is a number`)
		end
	end
	assert(#Charm.freeIds(charms) > 0, "Config.Charms: at least one charm must be Free")
end

return Charm
