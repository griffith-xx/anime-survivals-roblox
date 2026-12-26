--!strict

-- Crest rules without Roblox: the copies a player owns per tier, which crest a run uses, merging, what the config may
-- hold, and the bonus text of the window. A crest is a row of Config.Crests; its tier is a multiplier of its bonus
-- (Config.CrestTiers, owner 2026-12-18). The saved value Crests[id] is { [tier]: count }; an old save holds `true`,
-- which reads as one copy of the first tier and is only rewritten when that crest changes.

export type Row = {
	Name: string,
	Free: boolean?,
	Weapon: string, -- the first starting weapon
	Weapons: { string }?, -- every starting weapon when there are several (the first is Weapon); all of them gate the crest
	Icon: string?,
	Items: { [string]: number }?,
	Bonus: { [string]: number }?,
}

export type Copies = { [string]: number }
export type Owned = { [string]: boolean | Copies }

export type TierRules = {
	Order: { string },
	Mult: { [string]: number },
	MergeCost: number,
}

export type Rules = {
	weapons: { [string]: any },
	items: { [string]: any },
	stats: { [string]: any },
	tiers: TierRules,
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

-- The stored copies of a crest as a fresh table: `true` (an old save) is one copy of the first tier, nothing is {}.
function Crest.copiesOf(owned: Owned, id: string, tiers: TierRules): Copies
	local value = owned[id]
	local out: Copies = {}
	if value == true then
		out[tiers.Order[1]] = 1
	elseif type(value) == "table" then
		for tier, count in value do
			out[tier] = count
		end
	end
	return out
end

-- Copies of one tier. A free crest is always at least one copy of the first tier, so equipping it never fails.
function Crest.copies(owned: Owned, id: string, tier: string, crests: { [string]: Row }, tiers: TierRules): number
	local row = crests[id]
	if row == nil then
		return 0
	end
	local count = Crest.copiesOf(owned, id, tiers)[tier] or 0
	if row.Free and tier == tiers.Order[1] then
		return math.max(count, 1)
	end
	return count
end

-- Free crests belong to everyone, also to a player saved before the crest was added; the rest only when granted.
function Crest.owns(owned: Owned, id: string, crests: { [string]: Row }): boolean
	local row = crests[id]
	if row == nil then
		return false
	end
	local value = owned[id]
	return row.Free == true or (value ~= nil and value ~= false)
end

-- What the window shows: every owned crest with its copies per tier, tiers with none left out.
function Crest.view(owned: Owned, crests: { [string]: Row }, tiers: TierRules): { [string]: Copies }
	local out: { [string]: Copies } = {}
	for id in crests do
		if Crest.owns(owned, id, crests) then
			local counts: Copies = {}
			for _, tier in tiers.Order do
				local count = Crest.copies(owned, id, tier, crests, tiers)
				if count > 0 then
					counts[tier] = count
				end
			end
			out[id] = counts
		end
	end
	return out
end

-- The data of a player who has none yet: one copy of every free crest, the first one equipped at the first tier.
function Crest.newProfile(
	crests: { [string]: Row },
	tiers: TierRules
): { Crests: { [string]: Copies }, Equipped: string, EquippedTier: string }
	local free = Crest.freeIds(crests)
	local owned: { [string]: Copies } = {}
	for _, id in free do
		owned[id] = { [tiers.Order[1]] = 1 }
	end
	return { Crests = owned, Equipped = free[1], EquippedTier = tiers.Order[1] }
end

-- The crest and tier a run uses: the equipped pair when it has a copy, else that crest at the first tier, else the
-- first free crest (also when it no longer exists). `tier` nil is an old save and means the first tier.
function Crest.resolveEquipped(
	owned: Owned,
	equipped: string?,
	tier: string?,
	crests: { [string]: Row },
	tiers: TierRules
): (string, string)
	local first = tiers.Order[1]
	if equipped ~= nil and crests[equipped] ~= nil then
		local wanted = tier or first
		if Crest.copies(owned, equipped, wanted, crests, tiers) >= 1 then
			return equipped, wanted
		end
		if Crest.copies(owned, equipped, first, crests, tiers) >= 1 then
			return equipped, first
		end
	end
	return Crest.freeIds(crests)[1], first
end

-- The crest in the second slot (the Double Crest pass): the saved one at its tier, or at the first tier. Nil when
-- none is chosen, it is the first crest again, or the player has no copy of it.
function Crest.resolveSecond(
	owned: Owned,
	second: string?,
	tier: string?,
	first: string,
	crests: { [string]: Row },
	tiers: TierRules
): (string?, string?)
	if second == nil or second == first or crests[second] == nil then
		return nil
	end
	for _, at in { tier or tiers.Order[1], tiers.Order[1] } do
		if Crest.copies(owned, second, at, crests, tiers) >= 1 then
			return second, at
		end
	end
	return nil
end

-- Whether the window shows `row` as open: every one of its starting weapons is among `weapons` (the ones the player has
export type Held = { id: string, tier: string }

-- The crests a player holds: the equipped one, and with `slots` 2 (the Double Crest pass) the other while it still
-- counts. Neither is the main one.
function Crest.held(
	owned: Owned,
	equipped: string?,
	tier: string?,
	second: string?,
	secondTier: string?,
	slots: number,
	crests: { [string]: Row },
	tiers: TierRules
): { Held }
	local id, at = Crest.resolveEquipped(owned, equipped, tier, crests, tiers)
	local out = { { id = id, tier = at } }
	if slots > 1 then
		local other, otherAt = Crest.resolveSecond(owned, second, secondTier, id, crests, tiers)
		if other and otherAt then
			table.insert(out, { id = other, tier = otherAt })
		end
	end
	return out
end

-- `held` without that crest; the last one stays.
function Crest.drop(held: { Held }, id: string): { Held }
	local out = {}
	for _, h in held do
		if h.id ~= id then
			table.insert(out, h)
		end
	end
	return if #out > 0 then out else table.clone(held)
end

-- `held` after the player picks a crest at a tier: it goes last (one already held only changes its tier), and the one
-- held longest leaves when there are more than `slots`.
function Crest.hold(held: { Held }, id: string, tier: string, slots: number): { Held }
	local out = {}
	for _, h in held do
		if h.id ~= id then
			table.insert(out, h)
		end
	end
	table.insert(out, { id = id, tier = tier })
	while #out > slots do
		table.remove(out, 1)
	end
	return out
end

-- What a run starts with from these rows: every starting weapon once, and each item at the highest level a row gives.
function Crest.starting(rows: { Row }): ({ string }, { [string]: number })
	local weapons: { string }, items: { [string]: number } = {}, {}
	for _, row in rows do
		for _, weapon in row.Weapons or { row.Weapon } do
			if not table.find(weapons, weapon) then
				table.insert(weapons, weapon)
			end
		end
		for id, level in row.Items or {} do
			items[id] = math.max(level, items[id] or 0)
		end
	end
	return weapons, items
end

-- unlocked). CrestBox.pool uses the same rule.
function Crest.available(row: Row, weapons: { string }): boolean
	for _, weapon in row.Weapons or { row.Weapon } do
		if not table.find(weapons, weapon) then
			return false
		end
	end
	return true
end

-- Ids of the crests to give 1 copy of the first tier now (owner, 2026-12-22), sorted: not free, not owned at any tier,
-- every starting weapon among `weapons`, and at least one of them not among `start` (the weapons every player has, so a
-- crest that needs no unlock is never given).
function Crest.toGrant(owned: Owned, crests: { [string]: Row }, weapons: { string }, start: { string }): { string }
	local out = {}
	for _, id in sortedKeys(crests) do
		local row = crests[id]
		if not row.Free and not Crest.owns(owned, id, crests) then
			if Crest.available(row, weapons) and not Crest.available(row, start) then
				table.insert(out, id)
			end
		end
	end
	return out
end

-- The new copies of a crest after `n` more of one tier (a fresh table, `owned` is not changed).
function Crest.give(owned: Owned, id: string, tier: string, n: number, tiers: TierRules): Copies
	local counts = Crest.copiesOf(owned, id, tiers)
	counts[tier] = (counts[tier] or 0) + n
	return counts
end

-- The tier above `tier`, nil for the top one and for a name that is not a tier.
function Crest.nextTier(tier: string, tiers: TierRules): string?
	local at = table.find(tiers.Order, tier)
	return if at then tiers.Order[at + 1] else nil
end

-- Merge: MergeCost copies of one tier become 1 copy of the next. Returns the crest's new copies and the next tier, or
-- nil when it cannot (unknown crest or tier, the top tier, too few copies). It counts stored copies only, never the
-- free floor.
function Crest.merge(
	owned: Owned,
	id: string,
	tier: string,
	crests: { [string]: Row },
	tiers: TierRules
): (Copies?, string?)
	local nextTier = Crest.nextTier(tier, tiers)
	if crests[id] == nil or nextTier == nil then
		return nil
	end
	local counts = Crest.copiesOf(owned, id, tiers)
	if (counts[tier] or 0) < tiers.MergeCost then
		return nil
	end
	counts[tier] -= tiers.MergeCost
	counts[nextTier] = (counts[nextTier] or 0) + 1
	return counts, nextTier
end

-- A crest's bonus at a tier: each stat times the tier's multiplier.
function Crest.bonusAt(bonus: { [string]: number }?, tier: string, tiers: TierRules): { [string]: number }
	local mult = tiers.Mult[tier] or 1
	local out: { [string]: number } = {}
	for stat, value in bonus or {} do
		out[stat] = value * mult
	end
	return out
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

-- What a crest's card says: the weapons and items a run starts with, then its Basic bonus. `weapons` and `items` are
-- Config.Weapons and Config.Items, for the names players see.
function Crest.describe(row: Row, weapons: { [string]: any }, items: { [string]: any }): string
	local names = {}
	for _, id in row.Weapons or { row.Weapon } do
		table.insert(names, weapons[id].Title or weapons[id].Name)
	end
	for _, id in sortedKeys((row.Items or {}) :: any) do
		table.insert(names, items[id].Title or items[id].Name)
	end
	return `Starts with {table.concat(names, " and ")}.\n{table.concat(Crest.bonusLines(row.Bonus, items), ", ")}`
end

-- Stops the server at start on a typo in Config.Crests or Config.CrestTiers, instead of in the middle of a run.
function Crest.validate(crests: { [string]: Row }, rules: Rules)
	local tiers = rules.tiers
	assert(#tiers.Order > 0, "Config.CrestTiers: Order has at least one tier")
	for _, tier in tiers.Order do
		local mult: any = tiers.Mult[tier]
		assert(type(mult) == "number" and mult > 0, `Config.CrestTiers: tier {tier} needs a Mult above 0`)
	end
	local cost: any = tiers.MergeCost
	assert(
		type(cost) == "number" and cost >= 2 and cost % 1 == 0,
		"Config.CrestTiers: MergeCost is a whole number of 2 or more"
	)
	for id, row in crests do
		assert(type(row.Name) == "string", `Config.Crests.{id}: Name is a string`)
		assert(rules.weapons[row.Weapon], `Config.Crests.{id}: no weapon {tostring(row.Weapon)}`)
		for _, weaponId in row.Weapons or {} do
			assert(rules.weapons[weaponId], `Config.Crests.{id}: no weapon {tostring(weaponId)}`)
		end
		assert(row.Weapons == nil or row.Weapons[1] == row.Weapon, `Config.Crests.{id}: Weapons starts with Weapon`)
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
