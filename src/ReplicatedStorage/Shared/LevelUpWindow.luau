local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)
local SlotFrame = require(ReplicatedStorage.Shared.SlotFrame)

local CARD_RATIO = 0.56 -- card width over height
local GAP = 0.025 -- of the row, between cards

local BANNER = "rbxassetid://118266497031892" -- the slanted title banner with a star, as in the lobby windows
local RAYS = "rbxassetid://138752564928244" -- the light rays turning behind an icon (scripts/ASSETS.md)
local BANNER_RATIO = 0.656 / 0.128 -- width over height of the banner picture

local CARD = Color3.fromRGB(0, 31, 51) -- the lobby windows' navy
local EDGE = Color3.fromRGB(11, 74, 110)
local INK = Color3.fromRGB(8, 8, 18)
local GOLD = Color3.fromRGB(255, 200, 0)
local PIP_OFF = Color3.fromRGB(0, 58, 90)
local PIP_EDGE = Color3.fromRGB(26, 125, 184)
local LEVEL_TEXT = Color3.fromRGB(143, 208, 255)
local SOFT = Color3.fromRGB(188, 215, 234)
local TRACK = Color3.fromRGB(0, 31, 51)
local BANISH_EDGE = Color3.fromRGB(232, 66, 52) -- round the cards that can be banished
local OFF = Color3.fromRGB(0, 66, 100) -- a button that cannot be pressed

-- The buttons under the cards, in order; the key is the one in `charges`.
local CHARGES = {
	{ key = "reroll", id = "Reroll" },
	{ key = "skip", id = "Skip" },
	{ key = "banish", id = "Banish" },
}

-- The level-up screen (stud-ui kit, DEVELOPMENT.md "UI"): three navy cards under the slanted "LEVEL UP!" banner
-- (owner, 2026-12-15 draft). Each card has a pill with its kind (a weapon's blue, an item's green), the icon over turning
-- light rays, the name, what it does and either a gold NEW! or the levels as a row of pips and `Lv 2 → 3`. Under the
-- cards a bar runs down to the random pick. It only shows what the server offered and reports the click; the server
-- decides everything.
-- Used by LevelUpController; it can also be called alone to look at the screen (no run needed).
--
--   local window = LevelUpWindow()
--   window.Show(offers, seconds, function(index) ... end, charges, function(name, index) ... end)
--     offers: { { kind = "weapon" | "item" | "bonus", id, level } }; charges: { reroll, skip, banish } left, a button
--     under the cards for each one given. The last function gets "Reroll", "Skip" or "Banish" (with the card's index).
-- A "bonus" card (nothing left to upgrade, four of them) is a row of Config.LevelUp.Bonus: a gold BONUS pill, no level.
--   window.Hide() · window.IsOpen() · window.Destroy()

-- What the card says it does: a weapon's own sentence, an item's "+15% damage dealt per level".
local function describe(offer, def): string
	if offer.kind ~= "item" then
		return def.Description or ""
	end
	return def.PerLevelText
		or `{string.format("%+d%%", math.round(def.PerLevel * 100))} {def.Info or def.Name} per level`
end

-- "Lv 2 → 3" for something the player already holds.
local function levels(offer): string
	return `Lv {offer.level - 1} → {offer.level}`
end

-- One pip per level up to the top, gold up to the level the offer gives, the new one the brightest.
local function pips(parent: GuiObject, level: number, top: number)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0.03, 0)
	layout.Parent = parent
	for i = 1, top do
		local pip = Instance.new("Frame")
		pip.Size = UDim2.fromScale(0.74 / top, 0.5)
		pip.BorderSizePixel = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = pip
		if i <= level then
			pip.BackgroundColor3 = if i == level then Color3.fromRGB(255, 243, 176) else GOLD
		else
			pip.BackgroundColor3 = PIP_OFF
			local stroke = Instance.new("UIStroke")
			stroke.Color = PIP_EDGE
			stroke.Thickness = 1
			stroke.Parent = pip
		end
		pip.Parent = parent
	end
end

-- A flat box with slightly rounded corners and an edge.
local function box(f: GuiObject, color: Color3, edge: Color3, px: number)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 4)
	corner.Parent = f
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = edge
	stroke.Thickness = px
	stroke.Parent = f
end

-- A frame centred on (0.5, y) of its parent.
local function frame(parent: GuiObject, y: number, size: UDim2): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, y)
	f.Size = size
	f.Parent = parent
	return f
end

-- A line of card text centred on (0.5, y).
local function line(parent: GuiObject, text: string, y: number, size: UDim2, role: string, color: Color3): TextLabel
	local label = K.label(parent, text, size, role, color)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, y)
	return label
end

return function()
	local palette = GameStyle.use()
	local gui = K.screen("LevelUp", 15)
	gui.Enabled = false

	-- A dark wash so the cards read over the arena.
	local wash = Instance.new("Frame")
	wash.Size = UDim2.fromScale(1, 1)
	wash.BackgroundColor3 = Color3.new(0, 0, 0)
	wash.BackgroundTransparency = 0.25
	wash.BorderSizePixel = 0
	wash.Parent = gui

	-- The same banner as the lobby windows, over the middle of the cards.
	local title = Instance.new("ImageLabel")
	title.AnchorPoint = Vector2.new(0.5, 0)
	title.Position = UDim2.fromScale(0.5, 0.045)
	title.Size = UDim2.fromScale(0.11 * BANNER_RATIO, 0.11)
	title.SizeConstraint = Enum.SizeConstraint.RelativeYY
	title.BackgroundTransparency = 1
	title.Image = BANNER
	title.Parent = gui
	local titleText = K.label(title, "<i>LEVEL UP!</i>", UDim2.fromScale(0.6, 0.56), "title", Color3.new(1, 1, 1))
	titleText.Position = UDim2.fromScale(0.24, 0.22)
	titleText.TextXAlignment = Enum.TextXAlignment.Left

	local row = Instance.new("Frame")
	row.AnchorPoint = Vector2.new(0.5, 0.5)
	row.Position = UDim2.fromScale(0.5, 0.47)
	row.Size = UDim2.fromScale(0.66, 0.62) -- leaves the right side for the Stats panel, and room for the buttons below
	row.BackgroundTransparency = 1
	row.Parent = gui
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.AspectRatio = 3 * CARD_RATIO + 2 * GAP * 3 * CARD_RATIO
	ratio.Parent = row
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(GAP, 0)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = row

	-- A bar that runs down to the random pick, and the seconds under it.
	local track = Instance.new("Frame")
	track.AnchorPoint = Vector2.new(0.5, 0)
	track.Position = UDim2.fromScale(0.5, 0.885) -- clear of the cards, also one under the pointer (scaled 1.05)
	track.Size = UDim2.fromScale(0.3, 0.016)
	track.BackgroundColor3 = TRACK
	track.BorderSizePixel = 0
	local trackCorner = Instance.new("UICorner")
	trackCorner.CornerRadius = UDim.new(0.5, 0)
	trackCorner.Parent = track
	local trackStroke = Instance.new("UIStroke")
	trackStroke.Color = EDGE
	trackStroke.Thickness = 2
	trackStroke.Parent = track
	track.Parent = gui
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = palette.blue
	fill.BorderSizePixel = 0
	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0.5, 0)
	fillCorner.Parent = fill
	fill.Parent = track
	local countdown = K.label(gui, "", UDim2.fromScale(0.5, 0.04), "small", Color3.fromRGB(207, 227, 243))
	countdown.AnchorPoint = Vector2.new(0.5, 0)
	countdown.Position = UDim2.fromScale(0.5, 0.915)

	-- Reroll, Skip and Banish, under the cards.
	local buttons = Instance.new("Frame")
	buttons.AnchorPoint = Vector2.new(0.5, 0.5)
	buttons.Position = UDim2.fromScale(0.5, 0.832)
	buttons.Size = UDim2.fromScale(0.66, 0.065)
	buttons.BackgroundTransparency = 1
	buttons.Parent = gui
	local buttonLayout = Instance.new("UIListLayout")
	buttonLayout.FillDirection = Enum.FillDirection.Horizontal
	buttonLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	buttonLayout.Padding = UDim.new(0.02, 0)
	buttonLayout.SortOrder = Enum.SortOrder.LayoutOrder
	buttonLayout.Parent = buttons

	local cards = {}
	local banishable = {} -- index of a card that can be banished -> its edge
	local banishing = false
	local onAct: ((string, number?) -> ())? = nil
	local deadline = 0
	local total = 1 -- the seconds the open choice lasts
	local open = false -- the cards are showing

	local function apply()
		gui.Enabled = open
		for _, shown in { wash, title, row, buttons, track, countdown } do
			shown.Visible = open
		end
	end

	local function clear()
		for _, card in cards do
			card:Destroy()
		end
		table.clear(cards)
		table.clear(banishable)
		banishing = false
		for _, child in buttons:GetChildren() do
			if child:IsA("GuiButton") then
				child:Destroy()
			end
		end
	end

	-- The cards that can be banished get a red edge while Banish waits for one.
	local function setBanishing(on: boolean)
		banishing = on
		for _, stroke in banishable do
			stroke.Color = if on then BANISH_EDGE else INK
		end
	end

	-- "Reroll 2" with its icon; grey and dead at 0.
	local function chargeButton(order: number, id: string, left: number, on: boolean)
		local def = Config.Upgrades.Rows[id]
		local b = Instance.new("TextButton")
		b.Name = id
		b.LayoutOrder = order
		b.Size = UDim2.fromScale(0.24, 1)
		b.AutoButtonColor = false
		b.Text = ""
		box(b, if on then CARD else OFF, if on then PIP_EDGE else EDGE, 3)
		b.Parent = buttons
		local icon = Instance.new("ImageLabel")
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.fromScale(0.07, 0.5)
		icon.Size = UDim2.fromScale(0.82, 0.82)
		icon.SizeConstraint = Enum.SizeConstraint.RelativeYY
		icon.BackgroundTransparency = 1
		icon.Image = def.Icon
		icon.ImageTransparency = if on then 0 else 0.5
		icon.Parent = b
		local label = K.label(b, `{def.Name} {left}`, UDim2.fromScale(0.64, 0.66), "head", Color3.new(1, 1, 1))
		label.Position = UDim2.fromScale(0.32, 0.17)
		label.TextTransparency = if on then 0 else 0.5
		if on then
			b.Activated:Connect(function()
				K.play("Click")
				if id == "Banish" then
					setBanishing(not banishing) -- pressing it again cancels
				elseif onAct then
					onAct(id)
				end
			end)
		end
	end

	local function aspect(n: number): number
		return n * CARD_RATIO + (n - 1) * GAP * n * CARD_RATIO
	end

	local function makeCard(offer, index: number, count: number, onPick: (number) -> ())
		local bonus = offer.kind == "bonus"
		local def = if bonus
			then Config.LevelUp.Bonus[offer.id]
			else (if offer.kind == "weapon" then Config.Weapons else Config.Items)[offer.id]
		local color = if bonus then GOLD elseif offer.kind == "weapon" then palette.blue else palette.green

		local card = Instance.new("TextButton")
		card.Name = "Card" .. index
		card.AutoButtonColor = false
		card.Text = ""
		card.LayoutOrder = index
		card.Size = UDim2.fromScale(CARD_RATIO / aspect(count), 1)
		box(card, CARD, INK, 4)
		card.Parent = row

		local inner = frame(card, 0.5, UDim2.new(1, -8, 1, -8))
		box(inner, CARD, EDGE, 3)

		local pill = frame(card, 0.075, UDim2.fromScale(0.4, 0.065))
		pill.BackgroundColor3 = color
		pill.BorderSizePixel = 0
		local pillCorner = Instance.new("UICorner")
		pillCorner.CornerRadius = UDim.new(0.5, 0)
		pillCorner.Parent = pill
		line(
			pill,
			if bonus then "BONUS" elseif offer.kind == "weapon" then "WEAPON" else "ITEM",
			0.5,
			UDim2.fromScale(0.8, 0.7),
			"body",
			Color3.new(1, 1, 1)
		)

		local rays = Instance.new("ImageLabel")
		rays.AnchorPoint = Vector2.new(0.5, 0.5)
		rays.Position = UDim2.fromScale(0.5, 0.255)
		rays.Size = UDim2.fromScale(0.86, 0.86)
		rays.SizeConstraint = Enum.SizeConstraint.RelativeXX
		rays.BackgroundTransparency = 1
		rays.Image = RAYS
		rays.ImageColor3 = LEVEL_TEXT
		rays.ImageTransparency = 0.55
		rays.Parent = card
		TweenService
			:Create(rays, TweenInfo.new(18, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), { Rotation = 360 })
			:Play()

		local slot, icon = SlotFrame(offer.id, offer.level)
		slot.AnchorPoint = Vector2.new(0.5, 0.5)
		slot.Position = UDim2.fromScale(0.5, 0.255)
		slot.Size = UDim2.fromScale(0.38, 0.38)
		slot.Parent = card
		local square = Instance.new("UIAspectRatioConstraint")
		square.Parent = slot
		K.bob(icon, 4, 2) -- floats up and down while the choice is open (owner, 2026-12-14)

		line(card, def.Title or def.Name, 0.45, UDim2.fromScale(0.88, 0.08), "head", Color3.new(1, 1, 1))
		local body = line(card, describe(offer, def), 0.615, UDim2.fromScale(0.84, 0.22), "body", SOFT)
		body.TextWrapped = true
		body.TextYAlignment = Enum.TextYAlignment.Top
		if offer.level == 1 then
			local badge = frame(card, 0.89, UDim2.fromScale(0.42, 0.085))
			badge.BackgroundColor3 = GOLD
			badge.BorderSizePixel = 0
			local badgeCorner = Instance.new("UICorner")
			badgeCorner.CornerRadius = UDim.new(0.5, 0)
			badgeCorner.Parent = badge
			line(badge, "NEW!", 0.5, UDim2.fromScale(0.8, 0.72), "body", Color3.new(1, 1, 1))
		elseif not bonus then -- a bonus has no level to show
			local pipRow = frame(card, 0.835, UDim2.fromScale(0.84, 0.04))
			pipRow.BackgroundTransparency = 1
			pips(pipRow, offer.level, Config.maxLevel(offer.id))
			line(card, levels(offer), 0.915, UDim2.fromScale(0.84, 0.055), "body", LEVEL_TEXT)
		end

		local grow = Instance.new("UIScale")
		grow.Parent = card
		local edge = inner:FindFirstChildOfClass("UIStroke") :: UIStroke
		card.MouseEnter:Connect(function()
			K.tween(grow, 0.12, { Scale = 1.05 })
			edge.Color = GOLD
			K.play("Hover")
		end)
		card.MouseLeave:Connect(function()
			K.tween(grow, 0.12, { Scale = 1 })
			edge.Color = EDGE
		end)
		-- Only a new weapon or item can be banished (level 1; a bonus is level 0).
		if offer.level == 1 then
			banishable[index] = card:FindFirstChildOfClass("UIStroke")
		end
		card.Activated:Connect(function()
			if not banishing then
				K.play("Click")
				onPick(index)
			elseif banishable[index] and onAct then
				K.play("Click")
				onAct("Banish", index)
			end
		end)
		table.insert(cards, card)
	end

	local window = {}

	function window.Show(
		offers,
		seconds: number,
		onPick: (number) -> (),
		charges: { [string]: number }?,
		onAction: ((string, number?) -> ())?
	)
		clear()
		onAct = onAction
		ratio.AspectRatio = aspect(#offers)
		for index, offer in offers do
			makeCard(offer, index, #offers, onPick)
		end
		for order, charge in CHARGES do
			local left = charges and charges[charge.key]
			if left then
				-- Banish also needs a card it can take.
				local on = left > 0 and (charge.key ~= "banish" or next(banishable) ~= nil)
				chargeButton(order, charge.id, left, on)
			end
		end
		deadline = os.clock() + seconds
		total = math.max(seconds, 0.001)
		open = true
		apply()
		K.popIn(cards, 0.08, 0.6)
	end

	function window.Hide()
		open = false
		apply()
	end

	function window.IsOpen(): boolean
		return open
	end

	-- Called a few times a second by the controller; the text says how long is left before the random pick.
	function window.Tick()
		if open then
			local left = math.max(0, deadline - os.clock())
			countdown.Text = `{math.ceil(left)} s left, then a random pick`
			fill.Size = UDim2.fromScale(math.min(1, left / total), 1)
		end
	end

	function window.Destroy()
		gui:Destroy()
	end

	return window
end
