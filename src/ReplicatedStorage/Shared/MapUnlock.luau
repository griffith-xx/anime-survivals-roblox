--!strict

-- Map unlock rules without Roblox: which maps a player may play, which map a client's pick becomes, and what a run on
-- a map can open. A map is a row of Config.Maps; one with `Unlock = { After, Seconds }` opens when the player has
-- survived `Seconds` on the map `After` (docs/superpowers/specs/2026-12-11-farm-map-unlock-design.md).

export type Row = { Unlock: { After: string, Seconds: number }? }

local MapUnlock = {}

-- A map with no Unlock is open to everyone; another only when its id is saved as unlocked.
function MapUnlock.isUnlocked(saved: { [string]: boolean }, id: string, maps: { [string]: Row }): boolean
	local row = maps[id]
	return row ~= nil and (row.Unlock == nil or saved[id] == true)
end

-- The map a pick becomes: the pick when it is a map the player may play, else `default`.
function MapUnlock.resolve(saved: { [string]: boolean }, picked: any, maps: { [string]: Row }, default: string): string
	if type(picked) == "string" and MapUnlock.isUnlocked(saved, picked, maps) then
		return picked
	end
	return default
end

-- The maps a run on `mapId` can open, with the seconds of survival each needs, sorted by id.
function MapUnlock.unlocksAt(mapId: string, maps: { [string]: Row }): { { Id: string, Seconds: number } }
	local out = {}
	for id, row in maps do
		if row.Unlock and row.Unlock.After == mapId then
			table.insert(out, { Id = id, Seconds = row.Unlock.Seconds })
		end
	end
	table.sort(out, function(a, b)
		return a.Id < b.Id
	end)
	return out
end

-- What a locked map says: "Survive 20:00 on Forest". Nil for a map with no Unlock.
function MapUnlock.reason(id: string, maps: { [string]: Row }): string?
	local row = maps[id]
	if row == nil or row.Unlock == nil then
		return nil
	end
	local seconds = row.Unlock.Seconds
	return string.format("Survive %d:%02d on %s", seconds // 60, seconds % 60, row.Unlock.After)
end

-- Stops the server at start on a chain that names a map that does not exist or that loops back on itself.
function MapUnlock.validate(maps: { [string]: Row })
	for id, row in maps do
		local seen: { [string]: boolean } = { [id] = true }
		local current = row
		while current.Unlock do
			local after = current.Unlock.After
			assert(maps[after] ~= nil, `Config.Maps.{id}: Unlock.After "{after}" is not a map`)
			assert(not seen[after], `Config.Maps.{id}: the Unlock chain loops back to "{after}"`)
			seen[after] = true
			current = maps[after]
		end
	end
end

return MapUnlock
