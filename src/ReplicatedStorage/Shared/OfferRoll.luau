--!strict

-- What a level-up can offer. Pure: randomness comes in as `pick`, which returns an integer 1..n.

export type Entry = { id: string, level: number }
export type Offer = { kind: string, id: string, level: number } -- level is what the player has after taking it

local OfferRoll = {}

-- A max level is one number for every id, or a function from id to its own max.
export type MaxLevel = number | (id: string) -> number

local function capOf(max: MaxLevel, id: string): number
	return if type(max) == "number" then max else max(id)
end

-- A set of ids.
export type Ids = { [string]: boolean }

-- Held entries below maxLevel first (held order), then ids of the pool not held, while a slot is free. `banned` ids
-- (Banish) are not offered as new ones; a held one still levels up.
function OfferRoll.candidates(
	kind: string,
	held: { Entry },
	pool: { string },
	slots: number,
	maxLevel: MaxLevel,
	banned: Ids?
): { Offer }
	local out: { Offer } = {}
	local owned: { [string]: boolean } = {}
	for _, e in held do
		owned[e.id] = true
		if e.level < capOf(maxLevel, e.id) then
			table.insert(out, { kind = kind, id = e.id, level = e.level + 1 })
		end
	end
	if #held < slots then
		for _, id in pool do
			if not owned[id] and not (banned and banned[id]) then
				table.insert(out, { kind = kind, id = id, level = 1 })
			end
		end
	end
	return out
end

-- Up to `count` distinct candidates, by a shuffle. `avoid` ids (Reroll: the ones just shown) come in only when there
-- are not enough others.
function OfferRoll.roll(
	kind: string,
	held: { Entry },
	pool: { string },
	slots: number,
	maxLevel: MaxLevel,
	count: number,
	pick: (n: number) -> number,
	banned: Ids?,
	avoid: Ids?
): { Offer }
	local c = OfferRoll.candidates(kind, held, pool, slots, maxLevel, banned)
	for i = 1, #c do
		local j = i - 1 + pick(#c - i + 1)
		c[i], c[j] = c[j], c[i]
	end
	local out: { Offer } = {}
	for _, avoided in { false, true } do
		for _, offer in c do
			local isAvoided = avoid ~= nil and avoid[offer.id] == true
			if #out < count and isAvoided == avoided then
				table.insert(out, offer)
			end
		end
	end
	return out
end

-- The offers with offers[index] swapped for a candidate that is not among them, or dropped when there is none (Banish).
function OfferRoll.replace(
	offers: { Offer },
	index: number,
	candidates: { Offer },
	pick: (n: number) -> number
): { Offer }
	local shown: Ids = {}
	for _, offer in offers do
		shown[offer.id] = true
	end
	local rest: { Offer } = {}
	for _, offer in candidates do
		if not shown[offer.id] then
			table.insert(rest, offer)
		end
	end
	local out = table.clone(offers)
	if #rest > 0 then
		out[index] = rest[pick(#rest)]
	else
		table.remove(out, index)
	end
	return out
end

-- Weapon or item (a coin flip on pick(2)); the other kind when the first has nothing to offer.
function OfferRoll.round(
	loadout: { weapons: { Entry }, items: { Entry } },
	weaponPool: { string },
	itemPool: { string },
	slots: number,
	maxLevel: MaxLevel,
	count: number,
	pick: (n: number) -> number,
	banned: Ids?,
	avoid: Ids?
): (string?, { Offer })
	local kinds = if pick(2) == 1 then { "weapon", "item" } else { "item", "weapon" }
	for _, kind in kinds do
		local held = if kind == "weapon" then loadout.weapons else loadout.items
		local pool = if kind == "weapon" then weaponPool else itemPool
		local offers = OfferRoll.roll(kind, held, pool, slots, maxLevel, count, pick, banned, avoid)
		if #offers > 0 then
			return kind, offers
		end
	end
	return nil, {}
end

return OfferRoll
