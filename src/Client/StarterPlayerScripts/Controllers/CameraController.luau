local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local PartyCamera = require(ReplicatedStorage.Shared.PartyCamera)

local CameraController = Owl.CreateController({
	Name = "CameraController",
})

function CameraController:OwlInit()
	self.PartyService = Owl.GetService("PartyService")
end

-- Fixed top-down camera over the standing players: no zoom, no rotation. While anyone is down the
-- server freezes it. The local character stops at the edge of the frame.
function CameraController:OwlStart()
	local xs, zs = {}, {}
	local lastX, lastZ
	local lock = {}
	self.PartyService.CameraLock:Observe(function(value: { number })
		lock = value
	end)

	Owl.Util.Scheduler:OnRender(function()
		local cx, cz = lock[1], lock[2]
		if cx == nil then
			local n = 0
			for _, plr in Players:GetPlayers() do
				local char = plr.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				local humanoid = char and char:FindFirstChildOfClass("Humanoid")
				if root and humanoid and humanoid.Health > 0 and not plr:GetAttribute("Down") then
					n += 1
					xs[n], zs[n] = root.Position.X, root.Position.Z
				end
			end
			cx, cz = PartyCamera.center(xs, zs, n)
		end
		if cx and cz then
			lastX, lastZ = cx, cz
		end
		if not lastX then
			return
		end

		local me = Players.LocalPlayer
		local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		if root and not me:GetAttribute("Down") then
			local pos = root.Position
			local x, z = PartyCamera.clamp(pos.X, pos.Z, lastX, lastZ, Config.Party.FrameHalfX, Config.Party.FrameHalfZ)
			if x ~= pos.X or z ~= pos.Z then
				me.Character:PivotTo(root.CFrame + Vector3.new(x - pos.X, 0, z - pos.Z))
			end
		end

		local camera = workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Scriptable -- Roblox resets it on respawn
		local target = Vector3.new(lastX, 0, lastZ)
		camera.CFrame = CFrame.lookAt(target + Vector3.new(0, Config.Camera.Height, Config.Camera.Back), target)
	end, { Interval = 0 })
end

return CameraController
