local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local SettingsWindow = require(ReplicatedStorage.Shared.SettingsWindow)

local SettingsController = Owl.CreateController({
	Name = "SettingsController",
})

function SettingsController:OwlStart()
	SettingsWindow()
end

return SettingsController
