--!strict
-- Item unlock rules without Roblox: a player has the starting items plus those whose lifetime goal their saved stats
-- reach. The rows are Config.ItemUnlocks (docs/superpowers/specs/2026-12-15-item-unlock-design.md).

export type Row = { Stat: string, Value: number }

-- A key here is a stat saved in the player's data (profile.Stats) and counted by the server.
local TEXT: { [string]: (value: number) -> string } = {
	chests = function(value)
		return `Open {value} chests`
	end,
	gems = function(value)
		return `Collect {value} XP gems`
	end,
	kills = function(value)
		return `Defeat {value} enemies`
	end,
	goldSpent = function(value)
		return `Spend {value} Gold`
	end,
	deaths = function(value)
		return `Fall {value} times`
	end,
}

local ItemUnlocks = {}

function ItemUnlocks.isStat(name: string): boolean
	return TEXT[name] ~= nil
end

-- The starting items, then the items whose goal the stats reach, sorted by id.
function ItemUnlocks.items(start: { string }, stats: { [string]: number }, rows: { [string]: Row }): { string }
	local ids = {}
	for id in rows do
		table.insert(ids, id)
	end
	table.sort(ids)
	local out = table.clone(start)
	for _, id in ids do
		local row = rows[id]
		if (stats[row.Stat] or 0) >= row.Value and table.find(out, id) == nil then
			table.insert(out, id)
		end
	end
	return out
end

-- How far the stat is towards the goal, from 0 to row.Value.
function ItemUnlocks.progress(stats: { [string]: number }, row: Row): number
	return math.min(stats[row.Stat] or 0, row.Value)
end

function ItemUnlocks.describe(row: Row): string
	return TEXT[row.Stat](row.Value)
end

return ItemUnlocks
