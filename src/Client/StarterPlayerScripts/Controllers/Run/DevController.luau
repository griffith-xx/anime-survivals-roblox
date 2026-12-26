local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Dev = require(ReplicatedStorage.Shared.Dev)

-- Chat command /give <weapon or item> [level] for the owner: "/give Purple", "/give Reach 8". The client only
-- parses and sends the words: DevService decides who may use it and what the loadout becomes. A stranger gets no reply.
-- /chest drops a treasure chest in front of the owner, to test the chest screen without killing a boss.
-- /pickup <Chicken|Flame|Hourglass|Vortex|Bell> puts that pickup in front of the owner.
-- /mini [Model] puts a miniboss (each model of the map's pool when none is named) in front of the owner.
-- /event <rush|ring> starts that set piece on the owner.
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

	local chest = Instance.new("TextChatCommand")
	chest.Name = "DevChest"
	chest.PrimaryAlias = "/chest"
	chest.Triggered:Connect(function(_, text: string)
		self.DevService:Chest(text):andThen(function(reply: string)
			local channel = TextChatService:FindFirstChild("TextChannels")
			local general = channel and channel:FindFirstChild("RBXGeneral")
			if reply ~= "" and general then
				general:DisplaySystemMessage(`[dev] {reply}`)
			end
		end)
	end)
	chest.Parent = TextChatService

	local pickup = Instance.new("TextChatCommand")
	pickup.Name = "DevPickup"
	pickup.PrimaryAlias = "/pickup"
	pickup.Triggered:Connect(function(_, text: string)
		local name = Dev.parse(text)
		if name == nil then
			return
		end
		self.DevService:Pickup(name):andThen(function(reply: string)
			local channel = TextChatService:FindFirstChild("TextChannels")
			local general = channel and channel:FindFirstChild("RBXGeneral")
			if reply ~= "" and general then
				general:DisplaySystemMessage(`[dev] {reply}`)
			end
		end)
	end)
	pickup.Parent = TextChatService

	-- /mini [Model]: a miniboss of that model, or one of each model of the map's pool.
	local mini = Instance.new("TextChatCommand")
	mini.Name = "DevMini"
	mini.PrimaryAlias = "/mini"
	mini.Triggered:Connect(function(_, text: string)
		local name = string.match(text, "^%S+%s+(%S+)") or ""
		self.DevService:Mini(name):andThen(function(reply: string)
			local channel = TextChatService:FindFirstChild("TextChannels")
			local general = channel and channel:FindFirstChild("RBXGeneral")
			if reply ~= "" and general then
				general:DisplaySystemMessage(`[dev] {reply}`)
			end
		end)
	end)
	mini.Parent = TextChatService

	local event = Instance.new("TextChatCommand")
	event.Name = "DevEvent"
	event.PrimaryAlias = "/event"
	event.Triggered:Connect(function(_, text: string)
		local name = string.match(text, "^%S+%s+(%S+)") or ""
		self.DevService:Event(name):andThen(function(reply: string)
			local channel = TextChatService:FindFirstChild("TextChannels")
			local general = channel and channel:FindFirstChild("RBXGeneral")
			if reply ~= "" and general then
				general:DisplaySystemMessage(`[dev] {reply}`)
			end
		end)
	end)
	event.Parent = TextChatService
end

return DevController
