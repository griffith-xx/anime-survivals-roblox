--!strict

-- Crest box rules without Roblox: the crests a box can give, the luck from unlock progress, the odds that luck leaves,
-- the roll, the order stamps of the saved copies and how a result is grouped and sorted
-- (docs/superpowers/specs/2026-12-18-crest-box-design.md). Randomness comes in as `random`, so a spec can script it.

export type Result = { Id: string, Tier: string }
export type Group = { Id: string, Tier: string, N: number }
export type LuckRules = { Cap: number, Rows: { [string]: { Step: number, Max: number } } }
export type BoxRules = { Odds: { [string]: number }, Price: number, Counts: { number } }

local CrestBox = {}

-- The count names the server supplies to `luck`; a row of Config.CrestLuck uses one of them.
CrestBox.LuckSources = { "Maps", "Items", "Weapons" }

-- Ids of the crests whose starting weapons are all among `weapons` (the ones the player has unlocked), sorted. The same
-- rule as Crest.available (a pure module here does not require another, so Lune can run it).
function CrestBox.pool(crests: { [string]: { Weapon: string, Weapons: { string }? } }, weapons: { string }): { string }
	local out = {}
	for id, row in crests do
		local open = true
		for _, weapon in row.Weapons or { row.Weapon } do
			open = open and table.find(weapons, weapon) ~= nil
		end
		if open then
			table.insert(out, id)
		end
	end
	table.sort(out)
	return out
end

-- Luck from 0 to rules.Cap: each source adds its Step for every step of progress, up to its Max (a negative count adds
-- nothing, a source not in the rules is ignored).
function CrestBox.luck(rules: LuckRules, counts: { [string]: number }): number
	local total = 0
	for name, row in rules.Rows do
		total += row.Step * math.clamp(counts[name] or 0, 0, row.Max)
	end
	return math.min(total, rules.Cap)
end

-- The odds in percent a player really has: with the chance `luck` the tier is drawn twice and the higher one stands, so
-- p'[i] = (1 - luck) * p[i] + luck * (F[i]^2 - F[i-1]^2) with F the running total of p. `base` need not add up to 100.
function CrestBox.odds(base: { [string]: number }, order: { string }, luck: number): { [string]: number }
	local total = 0
	for _, tier in order do
		total += base[tier] or 0
	end
	local out: { [string]: number } = {}
	local before = 0
	for _, tier in order do
		local share = (base[tier] or 0) / total
		local running = before + share
		out[tier] = ((1 - luck) * share + luck * (running * running - before * before)) * 100
		before = running
	end
	return out
end

-- `count` boxes. Each takes one random number for the tier and one for the crest.
function CrestBox.rollMany(
	count: number,
	odds: { [string]: number },
	order: { string },
	pool: { string },
	random: () -> number
): { Result }
	local total = 0
	for _, tier in order do
		total += odds[tier] or 0
	end
	local out: { Result } = {}
	for _ = 1, count do
		local at, picked = random() * total, order[#order]
		local running = 0
		for _, tier in order do
			running += odds[tier] or 0
			if at < running then
				picked = tier
				break
			end
		end
		local index = math.clamp(math.floor(random() * #pool) + 1, 1, #pool)
		table.insert(out, { Id = pool[index], Tier = picked })
	end
	return out
end

-- Gives the copy of `id` at `tier` the next order number: raises `seq` by 1, writes it into `added` (changing it) and
-- returns it. The number is never shown; it only sorts.
function CrestBox.stamp(added: { [string]: number }, seq: number, id: string, tier: string): number
	seq += 1
	added[`{id}:{tier}`] = seq
	return seq
end

-- One group for each different crest and tier of `results`, with how many came up. Highest tier first, then the latest
-- added (a missing stamp counts as 0), then the crest id.
function CrestBox.group(results: { Result }, added: { [string]: number }, order: { string }): { Group }
	local byKey: { [string]: Group } = {}
	local out: { Group } = {}
	for _, result in results do
		local key = `{result.Id}:{result.Tier}`
		local group = byKey[key]
		if group then
			group.N += 1
		else
			group = { Id = result.Id, Tier = result.Tier, N = 1 }
			byKey[key] = group
			table.insert(out, group)
		end
	end
	table.sort(out, function(a, b)
		local x, y = table.find(order, a.Tier) or 0, table.find(order, b.Tier) or 0
		if x ~= y then
			return x > y
		end
		local sa, sb = added[`{a.Id}:{a.Tier}`] or 0, added[`{b.Id}:{b.Tier}`] or 0
		if sa ~= sb then
			return sa > sb
		end
		return a.Id < b.Id
	end)
	return out
end

local function whole(n: any): boolean
	return type(n) == "number" and n > 0 and n % 1 == 0
end

-- Asserts what the config may hold: one positive odds number for each tier adding up to 100, a whole positive price
-- and counts, and a luck cap above 0 with whole positive Max and positive Step for known sources only.
function CrestBox.validate(box: BoxRules, luck: LuckRules, order: { string })
	local sum = 0
	for _, tier in order do
		local odds = box.Odds[tier]
		assert(type(odds) == "number" and odds > 0, `Config.CrestBox.Odds.{tier}: a number above 0`)
		sum += odds
	end
	for tier in box.Odds do
		assert(table.find(order, tier), `Config.CrestBox.Odds.{tier}: not a tier`)
	end
	assert(math.abs(sum - 100) < 1e-9, `Config.CrestBox.Odds add up to {sum}, not 100`)
	assert(whole(box.Price), "Config.CrestBox.Price: a whole number above 0")
	assert(#box.Counts > 0, "Config.CrestBox.Counts: at least one count")
	for i, count in box.Counts do
		assert(whole(count), `Config.CrestBox.Counts[{i}]: a whole number above 0`)
	end
	assert(type(luck.Cap) == "number" and luck.Cap > 0 and luck.Cap <= 1, "Config.CrestLuck.Cap: above 0, at most 1")
	for name, row in luck.Rows do
		assert(table.find(CrestBox.LuckSources, name), `Config.CrestLuck.Rows.{name}: unknown source`)
		assert(type(row.Step) == "number" and row.Step > 0, `Config.CrestLuck.Rows.{name}.Step: above 0`)
		assert(whole(row.Max), `Config.CrestLuck.Rows.{name}.Max: a whole number above 0`)
	end
end

return CrestBox
