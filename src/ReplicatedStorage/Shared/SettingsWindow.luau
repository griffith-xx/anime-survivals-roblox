local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TeleportService = game:GetService("TeleportService")

local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)

-- Kit images, uploaded 2026-12-10 (scripts/ASSETS.md).
local GEAR = "rbxassetid://122265599603846" -- the Settings tile icon
local BURST = "rbxassetid://138752564928244" -- the light rays turning behind the icon
local TILE_GREY = Color3.fromRGB(110, 116, 132) -- the Settings tile (owner, 2026-12-10); the palette has no grey

-- A Settings tile at the top left that opens a window with the Music, SFX and Auto level-up switches (stud-ui kit, DEVELOPMENT.md "UI").
-- Used by the SettingsController of the lobby and of the run, so the window is the same in both.
-- A switch is two things (names in Config.Pref): a teleport setting, which the client keeps across the teleport into a
-- run (PrefsController reads it there), and a LocalPlayer attribute, which MusicController and the SFX group below read.
-- SFX off mutes every Sound in SoundService except the music (a name ending in "Music": "RunMusic", "LobbyMusic"), whenever it is created, through
-- one SoundGroup. That covers the weapon, hurt and pickup sounds of a run and the button sounds of the kit.
-- Not saved: it starts on again when the player rejoins the game.
-- Call it from OwlStart, not a player hook (MISTAKE.md 3).
return function()
	local plr = Players.LocalPlayer
	local palette = GameStyle.use()

	local sfx = Instance.new("SoundGroup")
	sfx.Name = "Sfx"
	sfx.Parent = SoundService
	local function adopt(sound: Instance)
		if sound:IsA("Sound") and not sound.Name:match("Music$") then
			sound.SoundGroup = sfx
		end
	end
	for _, child in SoundService:GetChildren() do
		adopt(child)
	end
	SoundService.ChildAdded:Connect(adopt)
	local function setSfx()
		local on = plr:GetAttribute(Config.Pref.Sfx) -- a run's PrefsController sets it first; the lobby has only the setting
		if on == nil then
			on = TeleportService:GetTeleportSetting(Config.Pref.Sfx)
		end
		sfx.Volume = if on == false then 0 else 1
	end
	setSfx()
	plr:GetAttributeChangedSignal(Config.Pref.Sfx):Connect(setSfx)

	local hud = K.screen("SettingsHud", 5)
	local wins = K.screen("SettingsWindows", 20)

	local function toggleValue(key: string): boolean
		local saved = TeleportService:GetTeleportSetting(key)
		if saved == nil then
			return not Config.PrefOffByDefault[key]
		end
		return saved ~= false
	end

	local function toggle(name: string, color: Color3, key: string)
		return {
			kind = "toggle",
			name = name,
			color = color,
			value = toggleValue(key),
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
			toggle("Auto level-up", palette.green, Config.Pref.Auto),
		},
	})
	K.tile(hud, "Settings", {
		slot = 1,
		caption = "Settings",
		icon = GEAR,
		burst = BURST,
		color = TILE_GREY,
		onClick = function()
			window.Toggle()
		end,
	})
end
