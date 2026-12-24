local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")

local BannerWindow = require(ReplicatedStorage.Shared.BannerWindow)
local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)

-- Kit images, uploaded 2026-12-10 (scripts/ASSETS.md).
local GEAR = "rbxassetid://122265599603846" -- the Settings tile icon
local BURST = "rbxassetid://138752564928244" -- the light rays turning behind the icon
local TILE_GREY = Color3.fromRGB(110, 116, 132) -- the Settings tile (owner, 2026-12-10); the palette has no grey
local PANEL = Color3.fromRGB(0, 31, 51) -- a card of the window, the same as the other lobby windows
local EDGE = Color3.fromRGB(11, 74, 110)
local OFF = Color3.fromRGB(96, 108, 122) -- a switch that is off
local INK = Color3.fromRGB(26, 16, 32)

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

	local window = BannerWindow(wins, "Settings", 0.62, 0.46, GEAR, TILE_GREY)
	local rows = Instance.new("UIListLayout")
	rows.Padding = UDim.new(0.04, 0)
	rows.SortOrder = Enum.SortOrder.LayoutOrder
	rows.Parent = window.Body
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight, pad.PaddingTop = UDim.new(0.04, 0), UDim.new(0.04, 0), UDim.new(0.05, 0)
	pad.Parent = window.Body

	-- A navy card (the same as the Backpack, Upgrades and Maps windows) with the name and an ON / OFF switch. Pressing it
	-- keeps the setting for the teleport into a run and sets the LocalPlayer attribute the music and sound read.
	local function toggle(order: number, name: string, key: string)
		local on = toggleValue(key)
		local card = Instance.new("Frame")
		card.LayoutOrder = order
		card.Size = UDim2.fromScale(1, 0.26)
		card.BackgroundColor3 = PANEL
		card.BorderSizePixel = 0
		card.Parent = window.Body
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 12)
		corner.Parent = card
		local edge = Instance.new("UIStroke")
		edge.Color = EDGE
		edge.Thickness = 2
		edge.Parent = card

		local label = K.label(card, name, UDim2.fromScale(0.55, 0.5), "head", Color3.new(1, 1, 1))
		label.AnchorPoint = Vector2.new(0, 0.5)
		label.Position = UDim2.fromScale(0.05, 0.5)
		label.TextXAlignment = Enum.TextXAlignment.Left

		local switch = Instance.new("TextButton")
		switch.Text = ""
		switch.AutoButtonColor = false
		switch.AnchorPoint = Vector2.new(1, 0.5)
		switch.Position = UDim2.fromScale(0.95, 0.5)
		switch.Size = UDim2.fromScale(0.24, 0.58)
		switch.BorderSizePixel = 0
		switch.Parent = card
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = switch
		local ink = Instance.new("UIStroke")
		ink.Color = INK
		ink.Thickness = 3
		ink.Parent = switch
		local state = K.label(switch, "", UDim2.fromScale(0.5, 0.6), "body", Color3.new(1, 1, 1))
		state.AnchorPoint = Vector2.new(0.5, 0.5)
		local knob = Instance.new("Frame")
		knob.AnchorPoint = Vector2.new(0.5, 0.5)
		knob.Size = UDim2.fromScale(0.8, 0.8)
		knob.SizeConstraint = Enum.SizeConstraint.RelativeYY
		knob.BackgroundColor3 = Color3.new(1, 1, 1)
		knob.Parent = switch
		local knobRound = Instance.new("UICorner")
		knobRound.CornerRadius = UDim.new(0.5, 0)
		knobRound.Parent = knob
		local knobInk = Instance.new("UIStroke")
		knobInk.Color = INK
		knobInk.Thickness = 2
		knobInk.Parent = knob

		local function show(instant: boolean)
			switch.BackgroundColor3 = if on then palette.green else OFF
			state.Text = if on then "ON" else "OFF"
			local knobAt = UDim2.fromScale(if on then 0.76 else 0.24, 0.5)
			state.Position = UDim2.fromScale(if on then 0.36 else 0.64, 0.5)
			if instant then
				knob.Position = knobAt
			else
				TweenService:Create(knob, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Position = knobAt }):Play()
			end
		end
		show(true)
		switch.Activated:Connect(function()
			K.play("Click")
			on = not on
			show(false)
			TeleportService:SetTeleportSetting(key, on)
			plr:SetAttribute(key, on)
		end)
	end
	toggle(1, "Music", Config.Pref.Music)
	toggle(2, "SFX", Config.Pref.Sfx)
	toggle(3, "Auto level-up", Config.Pref.Auto)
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
