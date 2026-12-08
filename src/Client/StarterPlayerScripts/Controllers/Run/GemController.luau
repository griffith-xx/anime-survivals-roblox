local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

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
	self._flying = {} -- collected orbs on their way: { part, userId, from, t }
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
	self.GemService.Collected:Connect(function(flat: { number })
		for k = 1, #flat, 2 do
			local id = flat[k]
			local part = self._parts[id]
			if part then
				self._parts[id] = nil
				table.insert(self._flying, { part = part, userId = flat[k + 1], from = part.Position, t = 0 })
			end
		end
	end)

	local last = os.clock()
	Owl.Util.Scheduler:OnRender(function()
		local now = os.clock()
		self:_fly(now - last)
		last = now
	end, { Interval = 0 })
end

function GemController:_fly(dt: number)
	local flying = self._flying
	for i = #flying, 1, -1 do
		local orb = flying[i]
		orb.t += dt
		local plr = Players:GetPlayerByUserId(orb.userId)
		local char = plr and plr.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and orb.t < Config.Gem.FlySeconds then
			-- Back/In dips below 0 first, so the orb pops away and then rushes in.
			local alpha =
				TweenService:GetValue(orb.t / Config.Gem.FlySeconds, Enum.EasingStyle.Back, Enum.EasingDirection.In)
			orb.part:PivotTo(CFrame.new(orb.from:Lerp(root.Position, alpha)))
		else
			orb.part:Destroy()
			flying[i] = flying[#flying]
			flying[#flying] = nil
		end
	end
end

return GemController
