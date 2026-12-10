local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TeleportService = game:GetService("TeleportService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)

-- Copies the Settings switches the player set in the lobby (teleport settings) onto LocalPlayer attributes, and
-- applies the SFX switch. MusicController reads the Music one itself. OwlInit runs before every OwlStart, so they
-- see the value.
local PrefsController = Owl.CreateController({
	Name = "PrefsController",
})

function PrefsController:OwlInit()
	local player = Players.LocalPlayer
	for _, key in Config.Pref do
		player:SetAttribute(key, TeleportService:GetTeleportSetting(key) ~= false)
	end

	-- SFX off mutes every Sound in SoundService except the music, whenever it is created, through one SoundGroup.
	local sfx = Instance.new("SoundGroup")
	sfx.Name = "Sfx"
	sfx.Parent = SoundService
	local function adopt(sound: Instance)
		if sound:IsA("Sound") and sound.Name ~= "RunMusic" then
			sound.SoundGroup = sfx
		end
	end
	for _, child in SoundService:GetChildren() do
		adopt(child)
	end
	SoundService.ChildAdded:Connect(adopt)

	local function setSfx()
		sfx.Volume = if player:GetAttribute(Config.Pref.Sfx) == false then 0 else 1
	end
	setSfx()
	player:GetAttributeChangedSignal(Config.Pref.Sfx):Connect(setSfx)
end

return PrefsController
