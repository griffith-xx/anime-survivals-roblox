--!strict

-- Rules of Gold and permanent upgrades without Roblox. `rows` is Config.Upgrades.Rows, `prices` a row's Prices, `levels`
-- the saved table of upgrade id -> level, which may be old or hold anything.

export type Row = { Stat: string, PerLevel: number, Prices: { number } }
export type Rows = { [string]: Row }

local Upgrades = {}

-- The saved level of an upgrade, a whole number from 0 to the top.
function Upgrades.level(levels: { [string]: any }, id: string, prices: { number }): number
	local value = levels[id]
	if type(value) ~= "number" or value ~= value then
		return 0
	end
	return math.clamp(math.floor(value), 0, #prices)
end

-- What the next level costs for someone at `level`, nil at the top.
function Upgrades.price(level: number, prices: { number }): number?
	return prices[level + 1]
end

-- The Gold left and the new level, or nil when the purchase is refused. Changes nothing: the caller writes both.
function Upgrades.buy(gold: number, levels: { [string]: any }, id: any, rows: Rows): (number?, number?)
	if type(id) ~= "string" or rows[id] == nil then
		return nil
	end
	local prices = rows[id].Prices
	local level = Upgrades.level(levels, id, prices)
	local price = Upgrades.price(level, prices)
	if price == nil or gold < price then
		return nil
	end
	return gold - price, level + 1
end

-- What the bought levels add, by Stat.
function Upgrades.bonus(levels: { [string]: any }, rows: Rows): { [string]: number }
	local out: { [string]: number } = {}
	for id, row in rows do
		local level = Upgrades.level(levels, id, row.Prices)
		if level > 0 then
			out[row.Stat] = (out[row.Stat] or 0) + row.PerLevel * level
		end
	end
	return out
end

-- A new table with the sums of two bonuses, for the crest's and the upgrades'.
function Upgrades.add(a: { [string]: number }?, b: { [string]: number }?): { [string]: number }
	local out: { [string]: number } = if a then table.clone(a) else {}
	if b then
		for stat, value in b do
			out[stat] = (out[stat] or 0) + value
		end
	end
	return out
end

-- The Gold of one player for a run: the party's time and kills, raised by that player's Gold bonus.
function Upgrades.earned(
	seconds: number,
	kills: number,
	goldBonus: number,
	gold: { SecondsPer: number, KillsPer: number }
): number
	local base = math.floor(seconds / gold.SecondsPer) + math.floor(kills / gold.KillsPer)
	return math.floor(base * (1 + goldBonus) + 1e-6)
end

-- Gold that builds up over a run: only what `base` has grown by since the last call is multiplied, so a bonus picked
-- up late (the Fortune item) does not pay for the minutes before it. `mine` starts as { base = 0, gold = 0 }.
function Upgrades.accrue(mine: { base: number, gold: number }, base: number, multiplier: number): number
	mine.gold += (base - mine.base) * multiplier
	mine.base = base
	return math.floor(mine.gold + 1e-6)
end

return Upgrades
