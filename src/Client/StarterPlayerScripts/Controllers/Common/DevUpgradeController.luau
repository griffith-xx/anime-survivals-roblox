local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)

-- Chat command /resetupgrades for the owner and the testers, in the lobby and in a run. The client only asks;
-- DevUpgradeService decides who may use it. A stranger gets no reply.
local DevUpgradeController = Owl.CreateController({
	Name = "DevUpgradeController",
})

function DevUpgradeController:OwlInit()
	self.DevUpgradeService = Owl.GetService("DevUpgradeService")
end

function DevUpgradeController:OwlStart()
	local command = Instance.new("TextChatCommand")
	command.Name = "DevResetUpgrades"
	command.PrimaryAlias = "/resetupgrades"
	command.Triggered:Connect(function()
		self.DevUpgradeService:ResetUpgrades():andThen(function(reply: string)
			local channel = TextChatService:FindFirstChild("TextChannels")
			local general = channel and channel:FindFirstChild("RBXGeneral")
			if reply ~= "" and general then
				general:DisplaySystemMessage(`[dev] {reply}`)
			end
		end)
	end)
	command.Parent = TextChatService
end

return DevUpgradeController
