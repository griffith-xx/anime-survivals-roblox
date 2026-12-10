local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TeleportService = game:GetService("TeleportService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)

-- One track loops in the lobby. The Settings Music switch mutes it, as it mutes the run's music. The name ends in
-- "Music", which keeps it out of the SFX group (SettingsWindow).
local LobbyMusicController = Owl.CreateController({
	Name = "LobbyMusicController",
})

function LobbyMusicController:OwlStart()
	local music = Instance.new("Sound")
	music.Name = "LobbyMusic"
	music.SoundId = Config.Sound.LobbyMusic
	music.Looped = true
	music.Parent = SoundService

	-- The lobby has no PrefsController: before the first change of the switch, the setting kept from a run is the value.
	local player = Players.LocalPlayer
	local function setVolume()
		local on = player:GetAttribute(Config.Pref.Music)
		if on == nil then
			on = TeleportService:GetTeleportSetting(Config.Pref.Music)
		end
		music.Volume = if on == false then 0 else Config.Sound.LobbyMusicVolume
	end
	setVolume()
	player:GetAttributeChangedSignal(Config.Pref.Music):Connect(setVolume)
	music:Play()
end

return LobbyMusicController
