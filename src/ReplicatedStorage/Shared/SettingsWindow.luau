local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)

-- Kit images, uploaded 2026-12-10 (scripts/ASSETS.md).
local GEAR = "rbxassetid://122265599603846" -- the Settings tile icon
local BURST = "rbxassetid://138752564928244" -- the light rays turning behind the icon

-- A Settings tile at the top left that opens a window with the Music and SFX switches (stud-ui kit, DEVELOPMENT.md "UI").
-- Used by the SettingsController of the lobby and of the run, so the window is the same in both.
-- A switch is two things (names in Config.Pref): a teleport setting, which the client keeps across the teleport into a
-- run (PrefsController reads it there), and a LocalPlayer attribute, which MusicController and PrefsController read.
-- Not saved: it starts on again when the player rejoins the game.
-- Call it from OwlStart, not a player hook (MISTAKE.md 3).
return function()
	local plr = Players.LocalPlayer
	local palette = GameStyle.use()

	local hud = K.screen("SettingsHud", 5)
	local wins = K.screen("SettingsWindows", 20)

	local function toggle(name: string, color: Color3, key: string)
		return {
			kind = "toggle",
			name = name,
			color = color,
			value = TeleportService:GetTeleportSetting(key) ~= false,
			onChange = function(on: boolean)
				TeleportService:SetTeleportSetting(key, on)
				plr:SetAttribute(key, on)
			end,
		}
	end

	local window = K.settings(wins, "Settings", {
		title = "Settings",
		color = palette.blue,
		height = 0.5,
		items = {
			toggle("Music", palette.violet, Config.Pref.Music),
			toggle("SFX", palette.orange, Config.Pref.Sfx),
		},
	})
	K.tile(hud, "Settings", {
		slot = 1,
		caption = "Settings",
		icon = GEAR,
		burst = BURST,
		color = palette.red,
		onClick = function()
			window.Toggle()
		end,
	})
end
