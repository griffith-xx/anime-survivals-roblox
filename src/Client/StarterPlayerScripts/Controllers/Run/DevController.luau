local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Dev = require(ReplicatedStorage.Shared.Dev)

-- Chat command /give <weapon or item> [level] for the owner: "/give Purple", "/give Reach 8". The client only
-- parses and sends the words: DevService decides who may use it and what the loadout becomes. A stranger gets no reply.
local DevController = Owl.CreateController({
	Name = "DevController",
})

function DevController:OwlInit()
	self.DevService = Owl.GetService("DevService")
end

function DevController:OwlStart()
	local command = Instance.new("TextChatCommand")
	command.Name = "DevGive"
	command.PrimaryAlias = "/give"
	command.Triggered:Connect(function(_, text: string)
		local name, level = Dev.parse(text)
		if name == nil then
			return
		end
		self.DevService:Give(name, level):andThen(function(reply: string)
			local channel = TextChatService:FindFirstChild("TextChannels")
			local general = channel and channel:FindFirstChild("RBXGeneral")
			if reply ~= "" and general then
				general:DisplaySystemMessage(`[dev] {reply}`)
			end
		end)
	end)
	command.Parent = TextChatService
end

return DevController
