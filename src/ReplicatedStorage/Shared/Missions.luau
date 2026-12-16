--!strict
-- Mission rules without Roblox: which missions a run's stats meet, which weapons the finished ones unlock, and what a
-- mission says. The rows are Config.Missions (docs/superpowers/specs/2026-12-14-weapon-unlock-design.md).

export type Mission = { Goal: string, Value: number, Reward: { Weapon: string } }
export type Rules = {
	weapons: { [string]: any },
	start: { string }, -- the weapons a new player has
	crests: { [string]: { Free: boolean?, Weapon: string } },
}

-- What a goal says to the player. A key here is a stat MissionService measures.
local TEXT: { [string]: (value: number) -> string } = {
	survive = function(value)
		return string.format("Survive %d:%02d", value // 60, value % 60)
	end,
	level = function(value)
		return `Reach party level {value}`
	end,
	kills = function(value)
		return `Defeat {value} enemies in one run`
	end,
}

local Missions = {}

local function sortedIds(missions: { [string]: Mission }): { string }
	local ids = {}
	for id in missions do
		table.insert(ids, id)
	end
	table.sort(ids)
	return ids
end

-- Sorted ids of the missions whose goal the stats reach.
function Missions.met(missions: { [string]: Mission }, stats: { [string]: number }): { string }
	local out = {}
	for _, id in sortedIds(missions) do
		local mission = missions[id]
		if (stats[mission.Goal] or 0) >= mission.Value then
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
		if done[id] == true and table.find(out, weapon) == nil and not (locked and table.find(locked, weapon)) then
			table.insert(out, weapon)
		end
	end
	return out
end

function Missions.describe(mission: Mission): string
	return TEXT[mission.Goal](mission.Value)
end

-- Errors on a row that cannot work, when the server starts.
function Missions.validate(missions: { [string]: Mission }, rules: Rules)
	for id, mission in missions do
		assert(TEXT[mission.Goal], `Config.Missions.{id}: unknown Goal {mission.Goal}`)
		assert(mission.Value > 0, `Config.Missions.{id}: Value must be above 0`)
		local weapon = mission.Reward.Weapon
		assert(rules.weapons[weapon], `Config.Missions.{id}: no weapon {weapon}`)
		assert(table.find(rules.start, weapon) == nil, `Config.Missions.{id}: {weapon} is a starting weapon`)
	end
	for id, crest in rules.crests do
		if crest.Free then
			assert(table.find(rules.start, crest.Weapon), `Config.Crests.{id}: a free crest needs a starting weapon`)
		end
	end
end

return Missions
