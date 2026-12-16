--!strict

-- Crest rules without Roblox: what a new profile owns, which crest a run uses, what the config may hold, and the
-- bonus text of the window. A crest is a row of Config.Crests.

export type Row = {
	Name: string,
	Tier: string,
	Free: boolean?,
	Price: number?, -- in Gold; a crest that is not free and has none cannot be bought
	Weapon: string,
	Icon: string?,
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

local Crest = {}

local function sortedKeys(t: { [string]: any }): { string }
	local keys = {}
	for key in t do
		table.insert(keys, key)
	end
	table.sort(keys)
	return keys
end

-- Ids of the free crests (every player owns them), sorted.
function Crest.freeIds(crests: { [string]: Row }): { string }
	local out = {}
	for _, id in sortedKeys(crests) do
		if crests[id].Free then
			table.insert(out, id)
		end
	end
	return out
end

-- The data of a player who has none yet: every free crest, the first one equipped.
function Crest.newProfile(crests: { [string]: Row }): { Crests: { [string]: boolean }, Equipped: string }
	local free = Crest.freeIds(crests)
	local owned: { [string]: boolean } = {}
	for _, id in free do
		owned[id] = true
	end
	return { Crests = owned, Equipped = free[1] }
end

-- Free crests belong to everyone, also to a player saved before the crest was added; the rest only when granted.
function Crest.owns(owned: { [string]: boolean }, id: string, crests: { [string]: Row }): boolean
	local row = crests[id]
	return row ~= nil and (row.Free == true or owned[id] == true)
end

-- The crest a run uses: the equipped one, or the first free one when it is not owned or no longer exists.
function Crest.resolveEquipped(owned: { [string]: boolean }, equipped: string?, crests: { [string]: Row }): string
	if equipped ~= nil and Crest.owns(owned, equipped, crests) then
		return equipped
	end
	return Crest.freeIds(crests)[1]
end

-- The Gold left after buying `id`, or nil when it cannot be bought: not for sale, owned already, its weapon not
-- among `weapons` (the ones the player has unlocked), or not enough Gold.
function Crest.buy(
	owned: { [string]: boolean },
	id: string?,
	gold: number,
	crests: { [string]: Row },
	weapons: { string }
): number?
	local row = if id then crests[id] else nil
	if row == nil or row.Price == nil or Crest.owns(owned, id :: string, crests) then
		return nil
	end
	if not table.find(weapons, row.Weapon) or gold < row.Price then
		return nil
	end
	return gold - row.Price
end

-- What each stat of a bonus does, in stat order: "+15% damage dealt", and for a negative one (cooldown, damage taken)
-- "15% less damage taken". The words are the Info of the item with that stat; a stat no item has is skipped.
function Crest.bonusLines(
	bonus: { [string]: number }?,
	items: { [string]: { Stat: string, PerLevel: number, Info: string } }
): { string }
	local out = {}
	for _, stat in sortedKeys((bonus or {}) :: any) do
		for _, id in sortedKeys(items) do
			if items[id].Stat == stat then
				local value = (bonus :: any)[stat]
				local percent = math.floor(math.abs(value) * 100 + 0.5)
				table.insert(
					out,
					if value < 0 then `{percent}% less {items[id].Info}` else `+{percent}% {items[id].Info}`
				)
				break
			end
		end
	end
	return out
end

-- Stops the server at start on a typo in Config.Crests, instead of in the middle of a run.
function Crest.validate(crests: { [string]: Row }, rules: Rules)
	local tiers: { [string]: boolean } = {}
	for _, tier in rules.tiers do
		tiers[tier] = true
	end
	for id, row in crests do
		assert(type(row.Name) == "string", `Config.Crests.{id}: Name is a string`)
		assert(tiers[row.Tier], `Config.Crests.{id}: unknown Tier {tostring(row.Tier)}`)
		assert(rules.weapons[row.Weapon], `Config.Crests.{id}: no weapon {tostring(row.Weapon)}`)
		local price: any = row.Price
		assert(
			price == nil or (not row.Free and type(price) == "number" and price >= 1 and price % 1 == 0),
			`Config.Crests.{id}: Price is a whole number above 0, and only on a crest that is not free`
		)
		local count = 0
		for itemId, level in row.Items or {} do
			count += 1
			assert(rules.items[itemId], `Config.Crests.{id}: no item {itemId}`)
			assert(
				type(level) == "number" and level >= 1 and level <= rules.maxLevel(itemId),
				`Config.Crests.{id}: item {itemId} must start at a level from 1 to its maximum`
			)
		end
		assert(count <= rules.itemSlots, `Config.Crests.{id}: {count} items, only {rules.itemSlots} slots`)
		for stat, value in row.Bonus or {} do
			assert(rules.stats[stat] ~= nil, `Config.Crests.{id}: unknown bonus stat {stat}`)
			assert(type(value) == "number", `Config.Crests.{id}: bonus {stat} is a number`)
		end
	end
	assert(#Crest.freeIds(crests) > 0, "Config.Crests: at least one crest must be Free")
end

return Crest
