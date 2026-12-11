local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)

local BURST = "rbxassetid://138752564928244" -- the light rays turning behind the icon (scripts/ASSETS.md)
local CARD_RATIO = 0.74 -- card width over height
local GAP = 0.025 -- of the row, between cards

-- The level-up screen (stud-ui kit, DEVELOPMENT.md "UI"): three cards, a weapon blue and an item green (owner,
-- 2026-12-11). Each card has the icon over a turning burst, a banner with its kind, the name, what it does and a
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

-- "NEW" for something the player does not hold, else "Lv 2 → 3".
local function badge(offer): string
	if offer.level == 1 then
		return "NEW"
	end
	return `Lv {offer.level - 1} → {offer.level}`
end

local function lighten(c: Color3, k: number): Color3
	return c:Lerp(Color3.new(1, 1, 1), k)
end

local function darken(c: Color3, k: number): Color3
	return c:Lerp(Color3.new(0, 0, 0), k)
end

return function()
	local palette = GameStyle.use()
	local gui = K.screen("LevelUp", 15)
	gui.Enabled = false

	-- A soft dark wash so the cards read over the arena.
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
	row.Size = UDim2.fromScale(0.86, 0.56)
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

	local countdown = K.label(gui, "", UDim2.fromScale(0.5, 0.06), "small")
	countdown.AnchorPoint = Vector2.new(0.5, 0)
	countdown.Position = UDim2.fromScale(0.5, 0.8)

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
		card.ZIndex = 2
		card.Parent = row
		K.block(card, color, 18, 4)

		-- Everything on the card sits above the block's face (ZIndex 1), in sibling order.
		local function add(inst: GuiObject, z: number?): GuiObject
			inst.ZIndex = z or 4
			inst.Parent = card
			return inst
		end

		local rays = Instance.new("ImageLabel")
		rays.BackgroundTransparency = 1
		rays.Image = BURST
		rays.ImageColor3 = lighten(color, 0.55)
		rays.ImageTransparency = 0.35
		rays.AnchorPoint = Vector2.new(0.5, 0.5)
		rays.Position = UDim2.fromScale(0.5, 0.25)
		rays.Size = UDim2.fromScale(0.95, 0.95)
		add(rays, 3)
		local rayRatio = Instance.new("UIAspectRatioConstraint")
		rayRatio.Parent = rays
		K.spin(rays, 12)

		local icon = Instance.new("ImageLabel")
		icon.BackgroundTransparency = 1
		icon.Image = def.Icon or ""
		icon.ScaleType = Enum.ScaleType.Fit
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.25)
		icon.Size = UDim2.fromScale(0.62, 0.62)
		add(icon, 5)
		local iconRatio = Instance.new("UIAspectRatioConstraint")
		iconRatio.Parent = icon
		K.bob(icon, 4, 2)

		local levelBack = Instance.new("Frame")
		levelBack.AnchorPoint = Vector2.new(1, 0)
		levelBack.Position = UDim2.fromScale(0.96, 0.03)
		levelBack.Size = UDim2.fromScale(0.2, 0.0425)
		add(levelBack, 6)
		K.block(levelBack, if offer.level == 1 then palette.orange else darken(color, 0.25), 6, 2)
		local level = Instance.new("TextLabel")
		level.Text = badge(offer)
		level.Size = UDim2.fromScale(1, 0.84)
		level.ZIndex = 7
		K.text(level, "body")
		level.Parent = levelBack

		local kind = Instance.new("TextLabel")
		kind.Text = if offer.kind == "weapon" then "WEAPON" else "ITEM"
		K.text(kind, "small", Color3.new(1, 1, 1))
		local banner = Instance.new("Frame")
		banner.AnchorPoint = Vector2.new(0.5, 0.5)
		banner.Position = UDim2.fromScale(0.5, 0.55)
		banner.Size = UDim2.fromScale(0.86, 0.085)
		add(banner, 4)
		K.block(banner, lighten(color, 0.25), 8, 3)
		kind.Size = UDim2.fromScale(1, 0.8)
		kind.Position = UDim2.fromScale(0, 0.04)
		kind.ZIndex = 5
		kind.Parent = banner

		local name = Instance.new("TextLabel")
		name.Text = def.Name
		name.AnchorPoint = Vector2.new(0.5, 0.5)
		name.Position = UDim2.fromScale(0.5, 0.67)
		name.Size = UDim2.fromScale(0.92, 0.11)
		K.text(name, "head")
		add(name, 5)

		local body = Instance.new("TextLabel")
		body.Text = describe(offer, def)
		body.TextWrapped = true
		body.AnchorPoint = Vector2.new(0.5, 0)
		body.Position = UDim2.fromScale(0.5, 0.76)
		body.Size = UDim2.fromScale(0.86, 0.19)
		K.text(body, "body")
		add(body, 5)

		K.shine(card, 4, index * 0.6)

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
