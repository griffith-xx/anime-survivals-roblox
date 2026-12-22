local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)

-- Chat command /unlockall for the owner, in the lobby and in a run. The client only asks;
-- DevUnlockService decides who may use it. A stranger gets no reply.
local DevUnlockController = Owl.CreateController({
	Name = "DevUnlockController",
})

function DevUnlockController:OwlInit()
	self.DevUnlockService = Owl.GetService("DevUnlockService")
end

function DevUnlockController:OwlStart()
	local command = Instance.new("TextChatCommand")
	command.Name = "DevUnlockAll"
	command.PrimaryAlias = "/unlockall"
	command.Triggered:Connect(function()
		self.DevUnlockService:UnlockAll():andThen(function(reply: string)
			local channel = TextChatService:FindFirstChild("TextChannels")
			local general = channel and channel:FindFirstChild("RBXGeneral")
			if reply ~= "" and general then
				general:DisplaySystemMessage(`[dev] {reply}`)
			end
		end)
	end)
	command.Parent = TextChatService
end

return DevUnlockController
