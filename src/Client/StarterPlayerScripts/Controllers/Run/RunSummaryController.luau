local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local RunSummaryWindow = require(ReplicatedStorage.Shared.RunSummaryWindow)

-- Gathers what the server says about this run and shows it when the run ends.
local RunSummaryController = Owl.CreateController({
	Name = "RunSummaryController",
})

function RunSummaryController:OwlInit()
	self.RunDirectorService = Owl.GetService("RunDirectorService")
	self.RewardService = Owl.GetService("RewardService")
	self.XpService = Owl.GetService("XpService")
	self.LoadoutService = Owl.GetService("LoadoutService")
	self.MissionService = Owl.GetService("MissionService")
end

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function RunSummaryController:OwlStart()
	local window = RunSummaryWindow()
	local run = { won = false, seconds = 0, kills = 0, level = 1, gold = 0, weapons = {}, items = {}, unlocked = {} }

	for key, property in
		{
			seconds = self.RunDirectorService.Seconds,
			kills = self.RewardService.Kills,
			level = self.XpService.Level,
			gold = self.RewardService.Gold,
			weapons = self.LoadoutService.Weapons,
			items = self.LoadoutService.Items,
		}
	do
		property:Observe(function(value: any)
			run[key] = value
		end)
	end
	self.MissionService.Completed:Connect(function(id: string)
		local mission = Config.Missions[id]
		if mission then
			table.insert(run.unlocked, mission.Reward.Weapon or mission.Reward.Item)
		end
	end)

	-- The server sends the last Gold and kills before the state that ends the run.
	self.RunDirectorService.State:Observe(function(state: string)
		if state == "Won" or state == "Ended" then
			run.won = state == "Won"
			window.Show(run, Config.Run.ReturnSeconds)
		end
	end)
end

return RunSummaryController
