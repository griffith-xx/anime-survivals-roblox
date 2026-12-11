local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)

-- Copies the Settings switches the player set in the lobby (teleport settings) onto LocalPlayer attributes, where
-- MusicController and the SFX group of SettingsWindow read them. OwlInit runs before every OwlStart, so they see
-- the value.
local PrefsController = Owl.CreateController({
	Name = "PrefsController",
})

function PrefsController:OwlInit()
	for _, key in Config.Pref do
		local saved = TeleportService:GetTeleportSetting(key)
		Players.LocalPlayer:SetAttribute(key, if saved == nil then not Config.PrefOffByDefault[key] else saved ~= false)
	end
end

return PrefsController
