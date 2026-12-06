local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)

-- Draws XP gems. Gems that existed before this client joined are not replayed (M4 starts the party
-- before the run, so only a late joiner would miss them).
local GemController = Owl.CreateController({
	Name = "GemController",
})

function GemController:OwlInit()
	self.GemService = Owl.GetService("GemService")
	self._parts = {} -- id -> Part
end

function GemController:OwlStart()
	local folder = Instance.new("Folder")
	folder.Name = "Gems"
	folder.Parent = workspace

	self.GemService.Added:Connect(function(flat: { number })
		for k = 1, #flat, 3 do
			local part = Instance.new("Part")
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
			part.Size = Config.Gem.Size
			part.Color = Config.Gem.Color
			part.Position = Vector3.new(flat[k + 1], Config.Gem.Y, flat[k + 2])
			part.Parent = folder
			self._parts[flat[k]] = part
		end
	end)
	self.GemService.Collected:Connect(function(ids: { number })
		for _, id in ids do
			local part = self._parts[id]
			if part then
				self._parts[id] = nil
				part:Destroy()
			end
		end
	end)
end

return GemController
