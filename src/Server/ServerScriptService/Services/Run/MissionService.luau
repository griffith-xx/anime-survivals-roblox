local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local Evolution = require(ReplicatedStorage.Shared.Evolution)
local Missions = require(ReplicatedStorage.Shared.Missions)

-- Finishes missions during a run (docs/superpowers/specs/2026-12-14-weapon-unlock-design.md). The stats are the run's,
-- so every player in it gets the mission, alive or dead, and it is saved at once.
local MissionService = Owl.CreateService({
	Name = "MissionService",
	Dependencies = { "RunDirectorService", "XpService", "EnemyService", "PlayerDataService", "LoadoutService" },
	Client = {
		Completed = Owl.CreateSignal(), -- (missionId: string), to the player who just finished it
	},
})

function MissionService:OwlInit()
	self.RunDirector = Owl.GetService("RunDirectorService")
	self.XpService = Owl.GetService("XpService")
	self.EnemyService = Owl.GetService("EnemyService")
	self.PlayerDataService = Owl.GetService("PlayerDataService")
	self.LoadoutService = Owl.GetService("LoadoutService")
end

-- A player whose data has not loaded is not saved now; the next check tries again. The weapon levels are this player's
-- own, read from the live loadout; a weapon an evolution used up counts as at its top level (Missions.maxed).
function MissionService:_check(plr: Player)
	local loadout = self.LoadoutService:Get(plr)
	local maxed = if loadout
		then Missions.maxed(loadout.weapons, Evolution.usedUp(loadout, Config.Evolutions), Config.maxLevel)
		else {}
	local met = Missions.met(Config.Missions, {
		survive = self.RunDirector:PlayedSeconds(),
		level = self.XpService:Level(),
		kills = self.EnemyService:Kills(),
	}, { map = Config.Run.Map, maxed = maxed })
	for _, id in met do
		if self.PlayerDataService:CompleteMission(plr, id) then
			print(`[MissionService] completed user={plr.UserId} mission={id}`)
			self.Client.Completed:Fire(plr, id)
		end
	end
end

function MissionService:OwlStart()
	self.RunDirector:OnPayout(function(plr: Player)
		self:_check(plr)
	end)
	Owl.Util.Scheduler:Every(0.5, function()
		for _, plr in Players:GetPlayers() do
			self:_check(plr)
		end
	end, { BudgetCost = 0.1 })
end

return MissionService
