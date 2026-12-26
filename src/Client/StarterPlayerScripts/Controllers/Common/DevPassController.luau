local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Dev = require(ReplicatedStorage.Shared.Dev)

-- Chat command /pass <vip|crest> [player] [off] for the owner, in the lobby and in a run: "/pass vip",
-- "/pass crest Some_One off". The client only parses and asks; DevPassService decides who may use it. A stranger gets no
-- reply.
local DevPassController = Owl.CreateController({
	Name = "DevPassController",
})

function DevPassController:OwlInit()
	self.DevPassService = Owl.GetService("DevPassService")
end

function DevPassController:OwlStart()
	local command = Instance.new("TextChatCommand")
	command.Name = "DevPass"
	command.PrimaryAlias = "/pass"
	command.Triggered:Connect(function(_, text: string)
		local key, name, on = Dev.parsePass(text)
		if key == nil then
			return
		end
		self.DevPassService:Pass(key, name, on):andThen(function(reply: string)
			local channel = TextChatService:FindFirstChild("TextChannels")
			local general = channel and channel:FindFirstChild("RBXGeneral")
			if reply ~= "" and general then
				general:DisplaySystemMessage(`[dev] {reply}`)
			end
		end)
	end)
	command.Parent = TextChatService
end

return DevPassController
