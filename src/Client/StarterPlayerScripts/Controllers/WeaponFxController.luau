local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)

-- Placeholder look: one thin neon line from the player to each target.
local WeaponFxController = Owl.CreateController({
	Name = "WeaponFxController",
})

function WeaponFxController:OwlInit()
	self.WeaponService = Owl.GetService("WeaponService")
end

function WeaponFxController:OwlStart()
	local folder = Instance.new("Folder")
	folder.Name = "WeaponFx"
	folder.Parent = workspace

	self.WeaponService.Fired:Connect(function(flat: { number })
		local from = Vector3.new(flat[1], Config.Enemy.Y, flat[2])
		for k = 3, #flat, 2 do
			local to = Vector3.new(flat[k], Config.Enemy.Y, flat[k + 1])
			local line = Instance.new("Part")
			line.Anchored = true
			line.CanCollide = false
			line.CanQuery = false
			line.CanTouch = false
			line.CastShadow = false
			line.Material = Enum.Material.Neon
			line.Color = Color3.fromRGB(255, 240, 120)
			line.Size = Vector3.new(0.2, 0.2, (to - from).Magnitude)
			line.CFrame = CFrame.lookAt((from + to) / 2, to)
			line.Parent = folder
			Debris:AddItem(line, Config.Weapon.Bolt.FxSeconds)
		end
	end)
end

return WeaponFxController
