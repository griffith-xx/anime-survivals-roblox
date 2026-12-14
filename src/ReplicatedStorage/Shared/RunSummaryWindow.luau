local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)

local CARD = Color3.fromRGB(28, 30, 54) -- the level-up card colours
local WELL = Color3.fromRGB(18, 19, 36)
local EDGE = Color3.fromRGB(64, 66, 112)
local INK = Color3.fromRGB(8, 8, 18)
local GOLD = Color3.fromRGB(255, 208, 64)
local WHITE = Color3.new(1, 1, 1)

-- The end of a run (owner, 2026-12-14): won or not, time survived, kills, level, Gold, what the player held and what
-- was unlocked. It only shows what it is given. Used by RunSummaryController; it can also be called alone to look at
-- the screen.
--
--   local window = RunSummaryWindow()
--   window.Show(run, returnSeconds)
--   -- run: { won, seconds, kills, level, gold, weapons, items, unlocked }
--   -- weapons and items are flat arrays (id, level, ...), unlocked is a list of weapon ids

local function box(f: GuiObject, color: Color3, edge: Color3, px: number)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = f
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = edge
	stroke.Thickness = px
	stroke.Parent = f
end

-- A line of text centred on (x, y), allowed to grow past the kit's cap.
local function line(parent: GuiObject, text: string, x: number, y: number, size: UDim2, color: Color3): TextLabel
	local label = K.label(parent, text, size, "title", color)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(x, y)
	local cap = label:FindFirstChildOfClass("UITextSizeConstraint")
	if cap then
		cap.MaxTextSize = 90
	end
	return label
end

-- A row of things side by side, centred on y.
local function row(parent: GuiObject, y: number, height: number): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, y)
	f.Size = UDim2.fromScale(0.94, height)
	f.BackgroundTransparency = 1
	f.Parent = parent
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0.012, 0)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = f
	return f
end

-- A square icon as high as its row; a def with no icon shows its name.
local function slot(parent: Frame, def, order: number, level: number?)
	local f = Instance.new("Frame")
	f.LayoutOrder = order
	f.Size = UDim2.fromScale(1, 1)
	f.SizeConstraint = Enum.SizeConstraint.RelativeYY
	box(f, WELL, EDGE, 2)
	f.Parent = parent
	local icon = Instance.new("ImageLabel")
	icon.BackgroundTransparency = 1
	icon.Size = UDim2.fromScale(1, 1)
	icon.ScaleType = Enum.ScaleType.Fit
	icon.Image = def.Icon or ""
	icon.Parent = f
	if not def.Icon then
		line(f, def.Name, 0.5, 0.35, UDim2.fromScale(0.9, 0.4), WHITE)
	end
	if level then
		line(f, `Lv {level}`, 0.66, 0.8, UDim2.fromScale(0.66, 0.36), WHITE)
	end
end

return function()
	GameStyle.use()
	-- Under ExitHud (5), so the Lobby tile stays bright and can be pressed.
	local gui = K.screen("RunSummary", 4)
	gui.Enabled = false

	local wash = Instance.new("Frame")
	wash.Size = UDim2.fromScale(1, 1)
	wash.BackgroundColor3 = Color3.new(0, 0, 0)
	wash.BackgroundTransparency = 0.35
	wash.BorderSizePixel = 0
	wash.Parent = gui

	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromScale(0.9, 0.82)
	box(panel, CARD, INK, 4)
	panel.Parent = gui
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.AspectRatio = 0.85
	ratio.Parent = panel

	local window = {}

	-- Shown once: the server sends everyone home after returnSeconds.
	function window.Show(run, returnSeconds: number)
		gui.Enabled = true

		line(
			panel,
			if run.won then "YOU WIN!" else "RUN OVER",
			0.5,
			0.09,
			UDim2.fromScale(0.9, 0.11),
			if run.won then GOLD else WHITE
		)
		line(
			panel,
			string.format("SURVIVED  %02d:%02d", run.seconds // 60, run.seconds % 60),
			0.5,
			0.21,
			UDim2.fromScale(0.9, 0.09),
			WHITE
		)

		for i, stat in { { "KILLS", run.kills }, { "LEVEL", run.level } } do
			local f = Instance.new("Frame")
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.Position = UDim2.fromScale(if i == 1 then 0.29 else 0.71, 0.36)
			f.Size = UDim2.fromScale(0.38, 0.15)
			box(f, WELL, EDGE, 3)
			f.Parent = panel
			line(f, stat[1], 0.5, 0.26, UDim2.fromScale(0.9, 0.34), EDGE:Lerp(WHITE, 0.6))
			line(f, K.fmt(stat[2]), 0.5, 0.68, UDim2.fromScale(0.9, 0.54), WHITE)
		end

		-- The number, then the coin, as on the run HUD, centred together. The label is as wide as its text, so its
		-- size is in pixels of the panel.
		local money = row(panel, 0.525, 0.11)
		local amount = K.label(money, "+0", UDim2.fromScale(0, 1), "title", GOLD)
		amount.TextScaled = false
		amount.TextSize = math.floor(panel.AbsoluteSize.Y * 0.095)
		amount.AutomaticSize = Enum.AutomaticSize.X
		amount.LayoutOrder = 1
		local coin = Instance.new("ImageLabel")
		coin.Size = UDim2.fromScale(1, 1)
		coin.SizeConstraint = Enum.SizeConstraint.RelativeYY
		coin.BackgroundTransparency = 1
		coin.Image = Config.CoinFx.Icon
		coin.LayoutOrder = 2
		coin.Parent = money
		-- Counted by a thread: a NumberValue with a tween that nothing held stopped part of the way.
		task.spawn(function()
			local from = os.clock()
			local done = 0
			repeat
				task.wait()
				done = math.min(os.clock() - from, 1)
				amount.Text = `+{K.fmt(run.gold * done)}`
			until done == 1
		end)

		for _, held in
			{
				{ flat = run.weapons, defs = Config.Weapons, y = 0.645, height = 0.1 },
				{ flat = run.items, defs = Config.Items, y = 0.75, height = 0.08 },
			}
		do
			local f = row(panel, held.y, held.height)
			for k = 1, #held.flat, 2 do
				slot(f, held.defs[held.flat[k]], k, held.flat[k + 1])
			end
		end

		if #run.unlocked > 0 then
			local f = row(panel, 0.85, 0.07)
			local title = K.label(f, "UNLOCKED!", UDim2.fromScale(0.25, 1), "title", GOLD)
			title.LayoutOrder = 0
			for i, id in run.unlocked do
				local def = Config.Weapons[id]
				slot(f, def, i * 2 - 1)
				local name = K.label(f, def.Name, UDim2.fromScale(0.12, 0.8), "title", WHITE)
				name.LayoutOrder = i * 2
			end
		end

		local countdown = line(panel, "", 0.5, 0.945, UDim2.fromScale(0.9, 0.055), WHITE)
		task.spawn(function()
			for left = returnSeconds, 0, -1 do
				countdown.Text = `Back to lobby in {left}`
				task.wait(1)
			end
		end)
	end

	return window
end
