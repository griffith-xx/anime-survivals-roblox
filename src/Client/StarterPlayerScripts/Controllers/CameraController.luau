local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local PartyCamera = require(ReplicatedStorage.Shared.PartyCamera)

local RELEASE_SECONDS = 0.6 -- how long the camera takes to leave a released lock

local CameraController = Owl.CreateController({
	Name = "CameraController",
})

function CameraController:OwlInit()
	self.PartyService = Owl.GetService("PartyService")
end

-- Fixed top-down camera over the standing players: no zoom, no rotation. While anyone is down the
-- server freezes it. The local character stops at the edge of the frame.
function CameraController:OwlStart()
	local xs, zs = {}, {} -- the other standing players
	local lastX, lastZ
	local lock = {}
	local releasedAt, fromX, fromZ -- set while the camera glides away from a released lock
	local prevRoot, prevPos -- where the frame edge last let the local character be
	self.PartyService.CameraLock:Observe(function(value: { number })
		if lock[1] and not value[1] then
			releasedAt, fromX, fromZ = os.clock(), lock[1], lock[2]
		end
		lock = value
	end)

	Owl.Util.Scheduler:OnRender(function()
		local me = Players.LocalPlayer
		local n, myRoot = 0, nil
		for _, plr in Players:GetPlayers() do
			local char = plr.Character
			local part = char and char:FindFirstChild("HumanoidRootPart")
			local humanoid = char and char:FindFirstChildOfClass("Humanoid")
			if part and humanoid and humanoid.Health > 0 and not plr:GetAttribute("Down") then
				if plr == me then
					myRoot = part
				else
					n += 1
					xs[n], zs[n] = part.Position.X, part.Position.Z
				end
			end
		end

		-- Stop the local character first, then centre on where everyone really is.
		local root = myRoot
		if root then
			local pos = root.Position
			if root == prevRoot then
				local halfX, halfZ = Config.Party.FrameHalfX, Config.Party.FrameHalfZ
				local loX, hiX, loZ, hiZ
				if lock[1] then
					loX, hiX, loZ, hiZ = lock[1] - halfX, lock[1] + halfX, lock[2] - halfZ, lock[2] + halfZ
				else
					loX, hiX = PartyCamera.range(xs, n, halfX)
					loZ, hiZ = PartyCamera.range(zs, n, halfZ)
				end
				local x = PartyCamera.stop(pos.X, prevPos.X, loX, hiX)
				local z = PartyCamera.stop(pos.Z, prevPos.Z, loZ, hiZ)
				if x ~= pos.X or z ~= pos.Z then
					me.Character:PivotTo(root.CFrame + Vector3.new(x - pos.X, 0, z - pos.Z))
					pos = Vector3.new(x, pos.Y, z)
				end
			end
			prevRoot, prevPos = root, pos
		else
			prevRoot = nil -- a new or revived character starts from wherever the server puts it
		end

		local cx, cz = lock[1], lock[2]
		if cx == nil then
			local count = n
			if root then
				count += 1
				xs[count], zs[count] = prevPos.X, prevPos.Z
			end
			cx, cz = PartyCamera.center(xs, zs, count)
		end
		if cx and cz then
			lastX, lastZ = cx, cz
		end
		if not lastX then
			return
		end

		local viewX, viewZ = lastX, lastZ
		if releasedAt then
			local t = (os.clock() - releasedAt) / RELEASE_SECONDS
			if t >= 1 then
				releasedAt = nil
			else
				viewX, viewZ = fromX + (viewX - fromX) * t, fromZ + (viewZ - fromZ) * t
			end
		end

		local camera = workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Scriptable -- Roblox resets it on respawn
		local target = Vector3.new(viewX, 0, viewZ)
		camera.CFrame = CFrame.lookAt(target + Vector3.new(0, Config.Camera.Height, Config.Camera.Back), target)
	end, { Interval = 0 })
end

return CameraController
