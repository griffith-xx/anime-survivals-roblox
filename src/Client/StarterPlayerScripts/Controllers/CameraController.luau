local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)

local CameraController = Owl.CreateController({
	Name = "CameraController",
})

-- Fixed top-down camera: no zoom, no rotation.
function CameraController:OwlStart()
	local player = Players.LocalPlayer
	Owl.Util.Scheduler:OnRender(function()
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root then
			return
		end
		local camera = workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Scriptable -- Roblox resets it on respawn
		local p = root.Position
		camera.CFrame = CFrame.lookAt(p + Vector3.new(0, Config.Camera.Height, Config.Camera.Back), p)
	end, { Interval = 0 })
end

return CameraController
