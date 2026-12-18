local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Dev = require(ReplicatedStorage.Shared.Dev)

-- Chat command /gold <amount> for the owner and the testers, in the lobby and in a run: "/gold 50000". The client only
-- parses and sends the number; DevGoldService decides who may use it. A stranger gets no reply.
local DevGoldController = Owl.CreateController({
	Name = "DevGoldController",
})

function DevGoldController:OwlInit()
	self.DevGoldService = Owl.GetService("DevGoldService")
end

function DevGoldController:OwlStart()
	local command = Instance.new("TextChatCommand")
	command.Name = "DevGold"
	command.PrimaryAlias = "/gold"
	command.Triggered:Connect(function(_, text: string)
		local word = Dev.parse(text)
		local amount = tonumber(word)
		if amount == nil then
			return
		end
		self.DevGoldService:Gold(amount):andThen(function(reply: string)
			local channel = TextChatService:FindFirstChild("TextChannels")
			local general = channel and channel:FindFirstChild("RBXGeneral")
			if reply ~= "" and general then
				general:DisplaySystemMessage(`[dev] {reply}`)
			end
		end)
	end)
	command.Parent = TextChatService
end

return DevGoldController
