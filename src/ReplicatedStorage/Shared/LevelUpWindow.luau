local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)

local CARD_RATIO = 0.56 -- card width over height
local GAP = 0.025 -- of the row, between cards

local CARD = Color3.fromRGB(28, 30, 54)
local WELL = Color3.fromRGB(18, 19, 36) -- the icon box and the banner's middle
local EDGE = Color3.fromRGB(64, 66, 112)
local INK = Color3.fromRGB(8, 8, 18)
local NEW = Color3.fromRGB(255, 208, 64)

-- The level-up screen (stud-ui kit, DEVELOPMENT.md "UI"): three dark cards, a weapon's banner blue and an item's
-- green (owner, 2026-12-14). Each card has a banner with its kind, the icon in a box, the name, what it does and a
-- level badge. It only shows what the server offered and reports the click; the server decides everything.
-- Used by LevelUpController; it can also be called alone to look at the screen (no run needed).
--
--   local window = LevelUpWindow()
--   window.Show(offers, seconds, function(index) ... end) -- offers: { { kind = "weapon" | "item", id, level } }
--   window.Hide() · window.IsOpen() · window.SetWaiting(boolean) · window.Destroy()

-- What the card says it does: a weapon's own sentence, an item's "+15% damage dealt per level".
local function describe(offer, def): string
	if offer.kind == "weapon" then
		return def.Description or ""
	end
	return `{string.format("%+d%%", math.round(def.PerLevel * 100))} {def.Info or def.Name} per level`
end

-- "NEW!" for something the player does not hold, else "Lv 2 → 3".
local function badge(offer): string
	if offer.level == 1 then
		return "NEW!"
	end
	return `Lv {offer.level - 1} → {offer.level}`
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

	local title = K.label(gui, "LEVEL UP!", UDim2.fromScale(0.4, 0.1), "title")
	title.AnchorPoint = Vector2.new(0.5, 0)
	title.Position = UDim2.fromScale(0.5, 0.05)

	local row = Instance.new("Frame")
	row.AnchorPoint = Vector2.new(0.5, 0.5)
	row.Position = UDim2.fromScale(0.5, 0.5)
	row.Size = UDim2.fromScale(0.86, 0.66)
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

	local countdown = K.label(gui, "", UDim2.fromScale(0.5, 0.05), "small")
	countdown.AnchorPoint = Vector2.new(0.5, 0)
	countdown.Position = UDim2.fromScale(0.5, 0.85)

	local waiting = K.label(gui, "Another player is choosing...", UDim2.fromScale(0.4, 0.07), "body")
	waiting.AnchorPoint = Vector2.new(0.5, 0)
	waiting.Position = UDim2.fromScale(0.5, 0.06)
	waiting.Visible = false

	local cards = {}
	local deadline = 0
	local open = false -- the cards are showing
	local others = false -- another player is choosing

	local function apply()
		gui.Enabled = open or others
		for _, shown in { wash, title, row, countdown } do
			shown.Visible = open
		end
		waiting.Visible = others and not open
	end

	local function clear()
		for _, card in cards do
			card:Destroy()
		end
		table.clear(cards)
	end

	local function makeCard(offer, index: number, onPick: (number) -> ())
		local def = (if offer.kind == "weapon" then Config.Weapons else Config.Items)[offer.id]
		local color = if offer.kind == "weapon" then palette.blue else palette.green

		local card = Instance.new("TextButton")
		card.Name = "Card" .. index
		card.AutoButtonColor = false
		card.Text = ""
		card.LayoutOrder = index
		card.Size = UDim2.fromScale(CARD_RATIO / (3 * CARD_RATIO + 2 * GAP * 3 * CARD_RATIO), 1)
		box(card, CARD, INK, 4)
		card.Parent = row

		local inner = frame(card, 0.5, UDim2.new(1, -8, 1, -8))
		box(inner, CARD, EDGE, 3)

		local banner = frame(card, 0.075, UDim2.fromScale(0.54, 0.065))
		box(banner, color, INK, 2)
		local stripe = frame(banner, 0.14, UDim2.fromScale(1, 0.14))
		stripe.BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), 0.75)
		stripe.BorderSizePixel = 0
		local middle = frame(banner, 0.52, UDim2.fromScale(0.9, 0.62))
		middle.BackgroundColor3 = WELL
		middle.BorderSizePixel = 0
		local kind = if offer.kind == "weapon" then "Weapon" else "Item"
		line(banner, kind, 0.52, UDim2.fromScale(0.86, 0.72), "body", Color3.new(1, 1, 1))

		local slot = frame(card, 0.255, UDim2.fromScale(0.38, 0.38))
		box(slot, WELL, EDGE, 4)
		local square = Instance.new("UIAspectRatioConstraint")
		square.Parent = slot
		local icon = Instance.new("ImageLabel")
		icon.BackgroundTransparency = 1
		icon.Image = def.Icon or ""
		icon.ScaleType = Enum.ScaleType.Fit
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		icon.Size = UDim2.fromScale(0.82, 0.82)
		icon.Parent = slot
		K.bob(icon, 4, 2) -- floats up and down while the choice is open (owner, 2026-12-14)

		line(card, def.Name, 0.45, UDim2.fromScale(0.88, 0.08), "head", Color3.new(1, 1, 1))
		local body = line(card, describe(offer, def), 0.615, UDim2.fromScale(0.84, 0.22), "body", Color3.new(1, 1, 1))
		body.TextWrapped = true
		body.TextYAlignment = Enum.TextYAlignment.Top
		line(
			card,
			badge(offer),
			0.88,
			UDim2.fromScale(0.84, 0.055),
			"body",
			if offer.level == 1 then NEW else Color3.new(1, 1, 1)
		)

		local grow = Instance.new("UIScale")
		grow.Parent = card
		card.MouseEnter:Connect(function()
			K.tween(grow, 0.12, { Scale = 1.05 })
			K.play("Hover")
		end)
		card.MouseLeave:Connect(function()
			K.tween(grow, 0.12, { Scale = 1 })
		end)
		card.Activated:Connect(function()
			K.play("Click")
			onPick(index)
		end)
		table.insert(cards, card)
	end

	local window = {}

	function window.Show(offers, seconds: number, onPick: (number) -> ())
		clear()
		for index, offer in offers do
			makeCard(offer, index, onPick)
		end
		deadline = os.clock() + seconds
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

	function window.SetWaiting(on: boolean)
		others = on
		apply()
	end

	-- Called a few times a second by the controller; the text says how long is left before the random pick.
	function window.Tick()
		if open then
			countdown.Text = `{math.max(0, math.ceil(deadline - os.clock()))} s left, then a random pick`
		end
	end

	function window.Destroy()
		gui:Destroy()
	end

	return window
end
