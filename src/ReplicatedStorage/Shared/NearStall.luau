-- Walking up to a lobby stall opens its window; it opens again only after the player has walked away from it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local LobbyVoxel = require(ReplicatedStorage.Shared.LobbyVoxel)

local LEAVE_MARGIN = 2 -- studs past the radius before the window may open again: no flicker on the line

local ROOF = 12 -- world y: a root above this is not on the ground

-- `stall` is a key of LobbyVoxel.Config.Stalls, `window` a BannerWindow. `onOpen` runs before the window opens.
return function(stall: string, window: { Set: (boolean) -> () }, onOpen: (() -> ())?)
	local x, z = LobbyVoxel.stallPoint(stall, 0, LobbyVoxel.Config.OpenAt)
	local radius = LobbyVoxel.Config.OpenRadius
	local near = false
	local waited = 0
	RunService.Heartbeat:Connect(function(dt: number)
		waited += dt
		if waited < 0.2 then
			return
		end
		waited = 0
		local character = Players.LocalPlayer.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if root == nil then
			return
		end
		local distance = (Vector2.new(root.Position.X, root.Position.Z) - Vector2.new(x, z)).Magnitude
		if root.Position.Y > ROOF then
			distance = math.huge -- up on a roof is not at the counter
		end
		if not near and distance <= radius then
			near = true
			if onOpen then
				onOpen()
			end
			window.Set(true)
		elseif near and distance > radius + LEAVE_MARGIN then
			near = false
			window.Set(false)
		end
	end)
end
