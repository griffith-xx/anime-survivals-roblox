local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)

-- Says which weapon a mission finished in this run has unlocked; the server decides and saves it.
local MissionController = Owl.CreateController({
	Name = "MissionController",
})

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function MissionController:OwlStart()
	GameStyle.use()
	Owl.GetService("MissionService").Completed:Connect(function(id: string)
		local mission = Config.Missions[id]
		if mission then
			local reward = mission.Reward.Weapon or mission.Reward.Item
			local def = Config.Weapons[reward] or Config.Items[reward]
			K.toast(`Unlocked {def.Title or def.Name}!`, "good")
		end
	end)
end

return MissionController
