local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)

-- A white flash on a hurt character and red cubes thrown from it. The cubes are anchored and moved here:
-- physics parts would push the character.
local HurtFxController = Owl.CreateController({
	Name = "HurtFxController",
})

local function newDrop(): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = Config.Hurt.DropColor
	return part
end

function HurtFxController:OwlInit()
	self.PartyService = Owl.GetService("PartyService")
end

function HurtFxController:OwlStart()
	local hurt = Config.Hurt
	local folder = Instance.new("Folder")
	folder.Name = "HurtFx"
	folder.Parent = workspace
	local ring, at = {}, 0 -- a fixed set of drops, reused

	local sound = Instance.new("Sound")
	sound.SoundId = Config.Sound.Hurt
	sound.Volume = Config.Sound.HurtVolume
	sound.Parent = SoundService

	self.PartyService.Hurt:Connect(function(userId: number)
		local plr = Players:GetPlayerByUserId(userId)
		if plr == Players.LocalPlayer then
			sound.PlaybackSpeed = 1 + (math.random() * 2 - 1) * Config.Sound.HurtPitchSpread
			sound:Play()
		end
		local char = plr and plr.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root then
			return
		end

		-- A Highlight, because recolouring does not whiten textured clothes and accessories.
		local flash = Instance.new("Highlight")
		flash.FillColor = hurt.FlashColor
		flash.FillTransparency = 0
		flash.OutlineTransparency = 1
		flash.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop -- the horde would hide it
		flash.Parent = char
		Debris:AddItem(flash, hurt.FlashSeconds)

		local now = os.clock()
		for _ = 1, hurt.Drops do
			at = at % hurt.DropMax + 1
			local drop = ring[at]
			if drop == nil then
				drop = { part = newDrop() }
				ring[at] = drop
			end
			local angle = math.random() * math.pi * 2
			local speed = hurt.Speed * (0.4 + math.random() * 0.6)
			local lift = hurt.Lift * (0.4 + math.random() * 0.6)
			drop.from = root.Position
			drop.velocity = Vector3.new(math.cos(angle) * speed, lift, math.sin(angle) * speed)
			drop.born = now
		end
	end)

	-- A defensive item acted: a short coloured glow over that player, whatever the Hurt flash does.
	local GUARD_COLORS = {
		ward = Color3.fromRGB(110, 220, 255),
		dodge = Color3.new(1, 1, 1),
		phoenix = Color3.fromRGB(255, 150, 40),
	}
	self.PartyService.Guarded:Connect(function(userId: number, kind: string)
		local plr = Players:GetPlayerByUserId(userId)
		local char = plr and plr.Character
		if not char then
			return
		end
		local glow = Instance.new("Highlight")
		glow.FillColor = GUARD_COLORS[kind] or Color3.new(1, 1, 1)
		glow.FillTransparency = 0.35
		glow.OutlineTransparency = 1
		glow.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		glow.Parent = char
		Debris:AddItem(glow, if kind == "phoenix" then 0.8 else 0.35)
	end)

	-- OnRender is one-shot unless it has an Interval; 0 runs it every frame.
	Owl.Util.Scheduler:OnRender(function()
		local now = os.clock()
		for _, drop in ring do
			if drop.born then
				local t = now - drop.born
				if t >= hurt.DropSeconds then
					drop.born = nil
					drop.part.Parent = nil
				else
					local size = hurt.DropSize * (1 - (t / hurt.DropSeconds) ^ 2)
					local pos = drop.from + drop.velocity * t - Vector3.new(0, hurt.Gravity * t * t / 2, 0)
					drop.part.Size = Vector3.one * size
					drop.part.Position = Vector3.new(pos.X, math.max(pos.Y, size / 2), pos.Z)
					drop.part.Parent = folder
				end
			end
		end
	end, { Interval = 0 })
end

return HurtFxController
