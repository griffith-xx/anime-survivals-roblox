local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)

-- A white flash and a sound on a hurt character, and a coloured glow when a defensive item acts.
local HurtFxController = Owl.CreateController({
	Name = "HurtFxController",
})

function HurtFxController:OwlInit()
	self.PartyService = Owl.GetService("PartyService")
end

function HurtFxController:OwlStart()
	local hurt = Config.Hurt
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
		if not char then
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
end

return HurtFxController
