local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TeleportService = game:GetService("TeleportService")

local BannerWindow = require(ReplicatedStorage.Shared.BannerWindow)
local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)
local WindowKit = require(ReplicatedStorage.Shared.WindowKit)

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
	GameStyle.use()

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

	local window = BannerWindow(wins, "Settings", 0.74, 0.445, GEAR, TILE_GREY)
	local theme = WindowKit.theme(TILE_GREY)
	window.Paint(theme.back, theme.rim)

	-- A card with the name, what it does and an ON / OFF button. Pressing it keeps the setting for the teleport into a run
	-- and sets the LocalPlayer attribute the music and sound read.
	local function toggle(order: number, name: string, about: string, key: string)
		local on = toggleValue(key)
		local y = 0.01 + (order - 1) * 0.33
		local card = WindowKit.box(window.Body, 0.027, y, 0.946, 0.31, theme.card, 12, WindowKit.INK, 2)
		local function line(value: string, at: number, h: number, role: string, color: Color3)
			local out = WindowKit.label(card, value, 0.035, at, 0.72, h, role, color)
			out.TextXAlignment = Enum.TextXAlignment.Left
		end
		line(name, 0.14, 0.42, "head", Color3.new(1, 1, 1))
		line(about, 0.6, 0.26, "body", theme.soft)

		local switch = WindowKit.button(card, "", 0.78, 0.2, 0.19, 0.6, "off")
		local function show()
			switch.Text = if on then "ON" else "OFF"
			K.setKind(switch, if on then "money" else "off")
		end
		show()
		switch.Activated:Connect(function()
			on = not on
			show()
			TeleportService:SetTeleportSetting(key, on)
			plr:SetAttribute(key, on)
		end)
	end
	toggle(1, "Music", "The songs in the lobby and in a run.", Config.Pref.Music)
	toggle(2, "Sound effects", "Hits, pickups and buttons.", Config.Pref.Sfx)
	toggle(3, "Auto level-up", "Picks an upgrade for you. The game never stops.", Config.Pref.Auto)
	K.tile(hud, "Settings", {
		slot = 1, -- in a run Exit goes under it
		col = if ReplicatedStorage:GetAttribute("Mode") == "Lobby" then 2 else 1, -- the lobby's 2 x 3 block: beside Crests
		caption = "Settings",
		icon = GEAR,
		burst = BURST,
		color = TILE_GREY,
		onClick = function()
			window.Toggle()
		end,
	})
end
