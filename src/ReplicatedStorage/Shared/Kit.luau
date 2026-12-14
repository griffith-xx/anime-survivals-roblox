--!strict

-- Kit rules without Roblox: what a new profile owns, which kit a run uses, what the config may hold, and the
-- bonus text of the window. A kit is a row of Config.Kits.

export type Row = {
	Name: string,
	Tier: string,
	Free: boolean?,
	Price: number?, -- in Gold; a kit that is not free and has none cannot be bought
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

local Kit = {}

local function sortedKeys(t: { [string]: any }): { string }
	local keys = {}
	for key in t do
		table.insert(keys, key)
	end
	table.sort(keys)
	return keys
end

-- Ids of the free kits (every player owns them), sorted.
function Kit.freeIds(kits: { [string]: Row }): { string }
	local out = {}
	for _, id in sortedKeys(kits) do
		if kits[id].Free then
			table.insert(out, id)
		end
	end
	return out
end

-- The data of a player who has none yet: every free kit, the first one equipped.
function Kit.newProfile(kits: { [string]: Row }): { Kits: { [string]: boolean }, Equipped: string }
	local free = Kit.freeIds(kits)
	local owned: { [string]: boolean } = {}
	for _, id in free do
		owned[id] = true
	end
	return { Kits = owned, Equipped = free[1] }
end

-- Free kits belong to everyone, also to a player saved before the kit was added; the rest only when granted.
function Kit.owns(owned: { [string]: boolean }, id: string, kits: { [string]: Row }): boolean
	local row = kits[id]
	return row ~= nil and (row.Free == true or owned[id] == true)
end

-- The kit a run uses: the equipped one, or the first free one when it is not owned or no longer exists.
function Kit.resolveEquipped(owned: { [string]: boolean }, equipped: string?, kits: { [string]: Row }): string
	if equipped ~= nil and Kit.owns(owned, equipped, kits) then
		return equipped
	end
	return Kit.freeIds(kits)[1]
end

-- The Gold left after buying `id`, or nil when it cannot be bought: not for sale, owned already, its weapon not
-- among `weapons` (the ones the player has unlocked), or not enough Gold.
function Kit.buy(
	owned: { [string]: boolean },
	id: string?,
	gold: number,
	kits: { [string]: Row },
	weapons: { string }
): number?
	local row = if id then kits[id] else nil
	if row == nil or row.Price == nil or Kit.owns(owned, id :: string, kits) then
		return nil
	end
	if not table.find(weapons, row.Weapon) or gold < row.Price then
		return nil
	end
	return gold - row.Price
end

-- What each stat of a bonus does, in stat order: "+15% damage dealt", and for a negative one (cooldown, damage taken)
-- "15% less damage taken". The words are the Info of the item with that stat; a stat no item has is skipped.
function Kit.bonusLines(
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

-- Stops the server at start on a typo in Config.Kits, instead of in the middle of a run.
function Kit.validate(kits: { [string]: Row }, rules: Rules)
	local tiers: { [string]: boolean } = {}
	for _, tier in rules.tiers do
		tiers[tier] = true
	end
	for id, row in kits do
		assert(type(row.Name) == "string", `Config.Kits.{id}: Name is a string`)
		assert(tiers[row.Tier], `Config.Kits.{id}: unknown Tier {tostring(row.Tier)}`)
		assert(rules.weapons[row.Weapon], `Config.Kits.{id}: no weapon {tostring(row.Weapon)}`)
		local price: any = row.Price
		assert(
			price == nil or (not row.Free and type(price) == "number" and price >= 1 and price % 1 == 0),
			`Config.Kits.{id}: Price is a whole number above 0, and only on a kit that is not free`
		)
		local count = 0
		for itemId, level in row.Items or {} do
			count += 1
			assert(rules.items[itemId], `Config.Kits.{id}: no item {itemId}`)
			assert(
				type(level) == "number" and level >= 1 and level <= rules.maxLevel(itemId),
				`Config.Kits.{id}: item {itemId} must start at a level from 1 to its maximum`
			)
		end
		assert(count <= rules.itemSlots, `Config.Kits.{id}: {count} items, only {rules.itemSlots} slots`)
		for stat, value in row.Bonus or {} do
			assert(rules.stats[stat] ~= nil, `Config.Kits.{id}: unknown bonus stat {stat}`)
			assert(type(value) == "number", `Config.Kits.{id}: bonus {stat} is a number`)
		end
	end
	assert(#Kit.freeIds(kits) > 0, "Config.Kits: at least one kit must be Free")
end

return Kit
