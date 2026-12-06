local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local PartyCamera = require(ReplicatedStorage.Shared.PartyCamera)

local CameraController = Owl.CreateController({
	Name = "CameraController",
})

-- Fixed top-down camera over the centre of the living players: no zoom, no rotation.
-- The lock on a corpse and the edge stop come in M6.
function CameraController:OwlStart()
	local xs, zs = {}, {}
	local lastX, lastZ
	Owl.Util.Scheduler:OnRender(function()
		local n = 0
		for _, plr in Players:GetPlayers() do
			local char = plr.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local humanoid = char and char:FindFirstChildOfClass("Humanoid")
			if root and humanoid and humanoid.Health > 0 then
				n += 1
				xs[n], zs[n] = root.Position.X, root.Position.Z
			end
		end
		local cx, cz = PartyCamera.center(xs, zs, n)
		if cx and cz then
			lastX, lastZ = cx, cz
		end
		if not lastX then
			return
		end
		local camera = workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Scriptable -- Roblox resets it on respawn
		local target = Vector3.new(lastX, 0, lastZ)
		camera.CFrame = CFrame.lookAt(target + Vector3.new(0, Config.Camera.Height, Config.Camera.Back), target)
	end, { Interval = 0 })
end

return CameraController
