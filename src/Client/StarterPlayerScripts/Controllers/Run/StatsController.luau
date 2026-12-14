local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)
local StatSheet = require(ReplicatedStorage.Shared.StatSheet)

local CARD = Color3.fromRGB(28, 30, 54) -- the level-up cards' colours
local EDGE = Color3.fromRGB(64, 66, 112)
local WHITE = Color3.new(1, 1, 1)
local DIM = Color3.fromRGB(150, 152, 180) -- a value nothing has changed
local BOOSTED = Color3.fromRGB(110, 235, 120)

-- The Stats panel (owner, 2026-12-14): the player's own numbers on the right side. A button on the right edge opens and
-- closes it at any time without pausing, and it is up by itself while this player chooses a level-up. It only shows
-- what the server sends (LoadoutService.Stats).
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
	GameStyle.use()
	local hud = K.screen("StatsHud", 5)
	local gui = K.screen("StatsPanel", 16) -- over the level-up screen, which is 15
	gui.Enabled = false

	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(1, 0.5) -- placed by apply()
	panel.Size = UDim2.fromScale(0.155, 0.5) -- fits beside the three level-up cards
	panel.BackgroundColor3 = CARD
	panel.BackgroundTransparency = 0.1
	panel.BorderSizePixel = 0
	panel.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = panel
	local edge = Instance.new("UIStroke")
	edge.Color = EDGE
	edge.Thickness = 3
	edge.Parent = panel

	local title = K.label(panel, "STATS", UDim2.fromScale(0.9, 0.09), "head", WHITE)
	title.Position = UDim2.fromScale(0.05, 0.02)

	local base = {
		hp = Config.Player.MaxHp,
		speed = StarterPlayer.CharacterWalkSpeed,
		pickup = Config.Gem.PickupRadius,
	}
	local names, values = {}, {}
	for i, row in StatSheet.rows({}, base) do
		local y = 0.13 + (i - 1) * 0.095
		local name = K.label(panel, row.label, UDim2.fromScale(0.52, 0.07), "body", WHITE)
		name.Position = UDim2.fromScale(0.06, y)
		name.TextXAlignment = Enum.TextXAlignment.Left
		local value = K.label(panel, row.value, UDim2.fromScale(0.36, 0.07), "body", DIM)
		value.Position = UDim2.fromScale(0.58, y)
		value.TextXAlignment = Enum.TextXAlignment.Right
		names[i], values[i] = name, value
	end

	self.LoadoutService.Stats:Observe(function(stats: { [string]: number })
		for i, row in StatSheet.rows(stats, base) do
			values[i].Text = row.value
			values[i].TextColor3 = if row.boosted then BOOSTED else DIM
		end
	end)

	local opened, choosing, running = false, false, false
	local button = K.button(hud, "Stats", "Stats", UDim2.fromScale(0.11, 0.055), "main")
	button.SizeConstraint = Enum.SizeConstraint.RelativeYY
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.new(1, -14, 0.37, 0) -- above the Lobby tile, clear of a phone's jump button

	-- Next to the button, leaving it and the Lobby tile free to press. During a level-up they are under the screen's
	-- wash, so the panel goes to the very edge, clear of the cards.
	local function apply()
		local right = if choosing then 8 else button.AbsoluteSize.X + 38
		panel.Position = UDim2.new(1, -right, 0.5, 0)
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
