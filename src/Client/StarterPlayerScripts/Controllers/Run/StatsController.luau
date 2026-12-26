local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local UserInputService = game:GetService("UserInputService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)
local StatSheet = require(ReplicatedStorage.Shared.StatSheet)

local CARD = Color3.fromRGB(0, 31, 51) -- the level-up cards' colours (the lobby windows' navy)
local EDGE = Color3.fromRGB(11, 74, 110)
local DIVIDER = Color3.fromRGB(11, 58, 88)
local WHITE = Color3.new(1, 1, 1)
local LABEL = Color3.fromRGB(214, 232, 246) -- a stat something has changed
local DIM = Color3.fromRGB(132, 153, 173) -- a stat nothing has changed
local BOOSTED = Color3.fromRGB(94, 224, 122)
local CHIP = Color3.fromRGB(14, 74, 42)
local CHIP_EDGE = Color3.fromRGB(47, 184, 74)
local FIRST_ROW = 0.135 -- of the panel's height; the rows share what is under it

-- The Stats panel (owner, 2026-12-14): the player's own numbers on the right side. A button beside the HP bar opens and
-- closes it at any time without pausing, and it is up by itself while this player chooses a level-up. It only shows
-- what the server sends (LoadoutService.Stats). Per row (owner, 2026-12-15 draft): the name, the value, and a green
-- chip with what changed it; a stat nothing has changed is grey.
local StatsController = Owl.CreateController({
	Name = "StatsController",
})

function StatsController:OwlInit()
	self.LoadoutService = Owl.GetService("LoadoutService")
	self.LevelUpService = Owl.GetService("LevelUpService")
	self.RunDirectorService = Owl.GetService("RunDirectorService")
end

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function StatsController:OwlStart()
	local palette = GameStyle.use()
	local hud = K.screen("StatsHud", 5)
	local gui = K.screen("StatsPanel", 16) -- over the level-up screen, which is 15
	gui.Enabled = false

	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(1, 0.5)
	panel.Position = UDim2.new(1, -8, 0.5, 0) -- at the right edge, clear of the level-up cards
	panel.Size = UDim2.fromScale(0.16, 0.72) -- fits beside the three level-up cards
	panel.BackgroundColor3 = CARD
	panel.BackgroundTransparency = 0.05
	panel.BorderSizePixel = 0
	panel.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = panel
	local edge = Instance.new("UIStroke")
	edge.Color = EDGE
	edge.Thickness = 3
	edge.Parent = panel

	local pill = Instance.new("Frame")
	pill.AnchorPoint = Vector2.new(0.5, 0)
	pill.Position = UDim2.fromScale(0.5, 0.025)
	pill.Size = UDim2.fromScale(0.42, 0.075)
	pill.BackgroundColor3 = palette.blue
	pill.BorderSizePixel = 0
	pill.Parent = panel
	local pillCorner = Instance.new("UICorner")
	pillCorner.CornerRadius = UDim.new(0.5, 0)
	pillCorner.Parent = pill
	local title = K.label(pill, "STATS", UDim2.fromScale(0.8, 0.72), "head", WHITE)
	title.AnchorPoint = Vector2.new(0.5, 0.5)
	title.Position = UDim2.fromScale(0.5, 0.5)

	local base = {
		hp = Config.Player.MaxHp,
		speed = StarterPlayer.CharacterWalkSpeed,
		pickup = Config.Gem.PickupRadius,
	}
	local names, values, chips, chipTexts = {}, {}, {}, {}
	local rows = StatSheet.rows({}, base)
	local rowHeight = (0.98 - FIRST_ROW) / #rows
	for i, row in rows do
		local line = Instance.new("Frame")
		line.Position = UDim2.fromScale(0.05, FIRST_ROW + (i - 1) * rowHeight)
		line.Size = UDim2.fromScale(0.9, rowHeight)
		line.BackgroundTransparency = 1
		line.Parent = panel
		local divider = Instance.new("Frame") -- a 1 pixel line above the row
		divider.Size = UDim2.new(1, 0, 0, 1)
		divider.BackgroundColor3 = DIVIDER
		divider.BorderSizePixel = 0
		divider.Parent = line

		local name = K.label(line, row.label, UDim2.fromScale(0.46, 0.66), "body", DIM)
		name.Position = UDim2.fromScale(0, 0.17)
		name.TextXAlignment = Enum.TextXAlignment.Left
		local value = K.label(line, row.value, UDim2.fromScale(0.28, 0.7), "head", DIM)
		value.Position = UDim2.fromScale(0.44, 0.15)
		value.TextXAlignment = Enum.TextXAlignment.Right
		local chip = Instance.new("Frame")
		chip.Position = UDim2.fromScale(0.77, 0.2)
		chip.Size = UDim2.fromScale(0.23, 0.6)
		chip.BackgroundColor3 = CHIP
		chip.BorderSizePixel = 0
		chip.Visible = false
		chip.Parent = line
		local chipCorner = Instance.new("UICorner")
		chipCorner.CornerRadius = UDim.new(0.5, 0)
		chipCorner.Parent = chip
		local chipEdge = Instance.new("UIStroke")
		chipEdge.Color = CHIP_EDGE
		chipEdge.Thickness = 1
		chipEdge.Parent = chip
		local chipText = K.label(chip, "", UDim2.fromScale(0.84, 0.74), "body", BOOSTED)
		chipText.AnchorPoint = Vector2.new(0.5, 0.5)
		chipText.Position = UDim2.fromScale(0.5, 0.5)
		names[i], values[i], chips[i], chipTexts[i] = name, value, chip, chipText
	end

	self.LoadoutService.Stats:Observe(function(stats: { [string]: number })
		for i, row in StatSheet.rows(stats, base) do
			values[i].Text = row.value
			-- A stat with a chip keeps its number white; one without shows the change itself in green.
			values[i].TextColor3 = if not row.boosted then DIM elseif row.chip then WHITE else BOOSTED
			names[i].TextColor3 = if row.boosted then LABEL else DIM
			chips[i].Visible = row.chip ~= nil
			chipTexts[i].Text = row.chip or ""
		end
	end)

	local opened, choosing, running = false, false, false
	-- Right of the level, HP and XP block at the bottom middle (HudController: 332 wide, 1.25 times on a mouse screen).
	local scale = if UserInputService.PreferredInput == Enum.PreferredInput.Touch then 1 else 1.25
	local button = K.button(hud, "Stats", "Stats", UDim2.fromOffset(60 * scale, 48 * scale), "main")
	button.AnchorPoint = Vector2.new(0, 1)
	button.Position = UDim2.new(0.5, 166 * scale + 10, 1, -12)

	local function apply()
		button.Visible = not choosing -- the panel is up by itself then, and the level-up buttons are there
		gui.Enabled = running and (opened or choosing)
	end
	button.Activated:Connect(function()
		opened = not opened
		apply()
	end)

	self.LevelUpService.Choosing:Observe(function(userId: number)
		choosing = userId == Players.LocalPlayer.UserId
		apply()
	end)
	self.RunDirectorService.State:Observe(function(state: string)
		running = state == "Running"
		apply()
	end)
end

return StatsController
