local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local CoinFx = require(ReplicatedStorage.Shared.CoinFx)

-- Chat command /coindemo [1-30]: coins pop up round the player, as if enemies had died there, and are sucked in, in the
-- lobby and in a run, to test the look and the sound. Client only: no Gold is granted. No number means 10.
local CoinDemoController = Owl.CreateController({
	Name = "CoinDemoController",
})

local GAP = 0.08 -- seconds between two coins, so they read as separate kills
local NEAR, FAR = 10, 50 -- studs from the player

function CoinDemoController:OwlStart()
	local command = Instance.new("TextChatCommand")
	command.Name = "CoinDemo"
	command.PrimaryAlias = "/coindemo"
	command.Triggered:Connect(function(_, text: string)
		local count = 10
		for word in string.gmatch(text, "%S+") do
			count = math.clamp(tonumber(word) or count, 1, 30)
		end
		for _ = 1, count do
			local char = Players.LocalPlayer.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if root then
				local angle, distance = math.random() * 2 * math.pi, math.random(NEAR, FAR)
				local offset = Vector3.new(math.cos(angle) * distance, -1.5, math.sin(angle) * distance)
				CoinFx.spawn(root.Position + offset)
			end
			task.wait(GAP)
		end
	end)
	command.Parent = TextChatService
end

return CoinDemoController
