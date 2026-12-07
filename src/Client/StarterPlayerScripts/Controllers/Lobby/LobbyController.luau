local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)

-- Placeholder look: the lobby screens are not designed yet (GAME_DESIGN.md).
local LobbyController = Owl.CreateController({
	Name = "LobbyController",
})

function LobbyController:OwlInit()
	self.LobbyService = Owl.GetService("LobbyService")
end

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function LobbyController:OwlStart()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Lobby"
	gui.ResetOnSpawn = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local start = Instance.new("TextButton")
	start.Name = "Start"
	start.AnchorPoint = Vector2.new(0.5, 1)
	start.Position = UDim2.new(0.5, 0, 1, -120)
	start.Size = UDim2.fromOffset(200, 56)
	start.BackgroundColor3 = Color3.fromRGB(70, 140, 90)
	start.TextColor3 = Color3.new(1, 1, 1)
	start.TextSize = 28
	start.Text = "Start"
	start.Visible = false
	start.Parent = gui

	self.LobbyService.IsHost:Observe(function(isHost: boolean)
		start.Visible = isHost == true
	end)
	start.Activated:Connect(function()
		self.LobbyService:Start():catch(warn)
	end)
end

return LobbyController
