--!strict
-- Mission rules without Roblox: which missions a run's stats meet, which weapons the finished ones unlock, and what a
-- mission says. The rows are Config.Missions (docs/superpowers/specs/2026-12-14-weapon-unlock-design.md).

-- Weapon names the weapon of a "weaponMax" goal, which has no Value: it is met at the weapon's own top level, so a change
-- of MaxLevel needs no change here. Map, only on a "survive" goal, is the map the run must be on. A mission gives one
-- weapon or one item.
export type Mission = {
	Goal: string,
	Value: number?,
	Weapon: string?,
	Map: string?,
	Reward: { Weapon: string?, Item: string? },
}
-- What only this player's run knows: its map, and the weapons the player has at their top level (Missions.maxed).
export type Run = { map: string?, maxed: { [string]: boolean }? }
export type Rules = {
	weapons: { [string]: any },
	start: { string }, -- the weapons a new player has
	crests: { [string]: { Free: boolean?, Weapon: string } },
	items: { [string]: any },
	maps: { [string]: any },
	startItems: { string }, -- the items a new player has
	itemUnlocks: { [string]: any }, -- items unlocked by a lifetime goal (Config.ItemUnlocks)
}

-- What a goal says to the player; name turns a weapon id into its shown name. A key here is a stat MissionService
-- measures.
local TEXT: { [string]: (mission: Mission, name: (id: string) -> string) -> string } = {
	survive = function(mission)
		local value = mission.Value :: number
		return string.format("Survive %d:%02d", value // 60, value % 60)
	end,
	level = function(mission)
		return `Reach party level {mission.Value}`
	end,
	kills = function(mission)
		return `Defeat {mission.Value} enemies in one run`
	end,
	weaponMax = function(mission, name)
		return `Get {name(mission.Weapon :: string)} to max level in one run`
	end,
}

local function same(id: string): string
	return id
end

local Missions = {}

local function sortedIds(missions: { [string]: Mission }): { string }
	local ids = {}
	for id in missions do
		table.insert(ids, id)
	end
	table.sort(ids)
	return ids
end

-- Sorted ids of the missions whose goal the stats reach. Without run, a mission with a Map or a weaponMax goal is not
-- met.
function Missions.met(missions: { [string]: Mission }, stats: { [string]: number }, run: Run?): { string }
	local maxed = run and run.maxed or {}
	local out = {}
	for _, id in sortedIds(missions) do
		local mission = missions[id]
		local reached = if mission.Goal == "weaponMax"
			then maxed[mission.Weapon :: string] == true
			else (stats[mission.Goal] or 0) >= (mission.Value :: number)
		if reached and (mission.Map == nil or (run and run.map) == mission.Map) then
			table.insert(out, id)
		end
	end
	return out
end

-- Sorted ids of the missions whose reward is one of the locked weapons.
function Missions.locked(missions: { [string]: Mission }, weapons: { string }): { string }
	local out = {}
	for _, id in sortedIds(missions) do
		if table.find(weapons, missions[id].Reward.Weapon) then
			table.insert(out, id)
		end
	end
	return out
end

-- The weapons a player may be offered: the starting ones, then the rewards of the finished missions. A saved id that is
-- no longer a mission is ignored, and so is one whose reward is locked for this player.
function Missions.weapons(
	start: { string },
	done: { [string]: boolean },
	missions: { [string]: Mission },
	locked: { string }?
): { string }
	local out = table.clone(start)
	for _, id in sortedIds(missions) do
		local weapon = missions[id].Reward.Weapon
		if
			weapon
			and done[id] == true
			and table.find(out, weapon) == nil
			and not (locked and table.find(locked, weapon))
		then
			table.insert(out, weapon)
		end
	end
	return out
end

-- The weapons a player has at their top level, for Run.maxed: held at Config.maxLevel, or used up by an evolution
-- (Evolution.usedUp), since a chest can evolve a weapon away before the next check sees its top level.
function Missions.maxed(
	weapons: { { id: string, level: number } },
	usedUp: { string },
	maxLevel: (id: string) -> number
): { [string]: boolean }
	local out = {}
	for _, entry in weapons do
		if entry.level >= maxLevel(entry.id) then
			out[entry.id] = true
		end
	end
	for _, id in usedUp do
		out[id] = true
	end
	return out
end

-- The items the finished missions give, in the order of their mission ids. A saved id that is no longer a mission is
-- ignored.
function Missions.items(done: { [string]: boolean }, missions: { [string]: Mission }): { string }
	local out = {}
	for _, id in sortedIds(missions) do
		local item = missions[id].Reward.Item
		if item and done[id] == true and table.find(out, item) == nil then
			table.insert(out, item)
		end
	end
	return out
end

-- name turns a weapon or map id into its shown name (the id when left out).
function Missions.describe(mission: Mission, name: ((id: string) -> string)?): string
	local shown = name or same
	local text = TEXT[mission.Goal](mission, shown)
	return if mission.Map then `{text} on {shown(mission.Map)}` else text
end

-- Errors on a row that cannot work, when the server starts.
function Missions.validate(missions: { [string]: Mission }, rules: Rules)
	for id, mission in missions do
		assert(TEXT[mission.Goal], `Config.Missions.{id}: unknown Goal {mission.Goal}`)
		if mission.Goal == "weaponMax" then
			local held = mission.Weapon
			assert(held and rules.weapons[held], `Config.Missions.{id}: no weapon {tostring(held)} for weaponMax`)
		else
			assert(mission.Value and mission.Value > 0, `Config.Missions.{id}: Value must be above 0`)
		end
		if mission.Map ~= nil then
			assert(mission.Goal == "survive", `Config.Missions.{id}: Map only goes with a survive goal`)
			assert(rules.maps[mission.Map], `Config.Missions.{id}: no map {mission.Map}`)
		end
		local weapon, item = mission.Reward.Weapon, mission.Reward.Item
		assert((weapon == nil) ~= (item == nil), `Config.Missions.{id}: give one weapon or one item`)
		if weapon then
			assert(rules.weapons[weapon], `Config.Missions.{id}: no weapon {weapon}`)
			assert(table.find(rules.start, weapon) == nil, `Config.Missions.{id}: {weapon} is a starting weapon`)
		else
			assert(rules.items[item], `Config.Missions.{id}: no item {item}`)
			assert(table.find(rules.startItems, item) == nil, `Config.Missions.{id}: {item} is a starting item`)
			assert(rules.itemUnlocks[item] == nil, `Config.Missions.{id}: {item} has a lifetime goal already`)
		end
	end
	for id, crest in rules.crests do
		if crest.Free then
			assert(table.find(rules.start, crest.Weapon), `Config.Crests.{id}: a free crest needs a starting weapon`)
		end
	end
end

return Missions
