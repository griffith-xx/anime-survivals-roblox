local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)

-- Stops the local character at the edge of the arena, so a player walks along the wall instead of being
-- pulled back by the server (PartyService:_keepInArena allows Config.Party.EdgeMargin more).
local ArenaController = Owl.CreateController({
	Name = "ArenaController",
})

function ArenaController:OwlStart()
	local map = Config.Maps[Config.pickMap(ReplicatedStorage:GetAttribute("Map"))] -- set by Main.server from the teleport
	local limitX, limitZ = map.HalfX - map.Margin, map.HalfZ - map.Margin
	Owl.Util.Scheduler:OnRender(function()
		local char = Players.LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root then
			return
		end
		local pos = root.Position
		local x, z = math.clamp(pos.X, -limitX, limitX), math.clamp(pos.Z, -limitZ, limitZ)
		if x ~= pos.X or z ~= pos.Z then
			char:PivotTo(root.CFrame + Vector3.new(x - pos.X, 0, z - pos.Z))
		end
	end, { Interval = 0 })
end

return ArenaController
