local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local BannerWindow = require(ReplicatedStorage.Shared.BannerWindow)
local Config = require(ReplicatedStorage.Shared.Config)
local NearStall = require(ReplicatedStorage.Shared.NearStall)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)

local TILE_ICON = "rbxassetid://104092606612092" -- the Upgrades tile (scripts/ASSETS.md)
local BURST = "rbxassetid://138752564928244" -- the light rays turning behind the icon, the same as the Settings tile

local EMPTY = Color3.fromRGB(34, 46, 58) -- a level not bought yet
local GREY = Color3.fromRGB(196, 200, 204)
-- The bar of each upgrade's card.
local COLORS = {
	Hp = Color3.fromRGB(74, 170, 74),
	Might = Color3.fromRGB(232, 66, 52),
	Haste = Color3.fromRGB(36, 158, 232),
	Swift = Color3.fromRGB(150, 96, 228),
	Greed = Color3.fromRGB(226, 164, 32),
	Reroll = Color3.fromRGB(36, 118, 232),
	Skip = Color3.fromRGB(232, 122, 32),
	Banish = Color3.fromRGB(196, 52, 92),
}
local EDGE = Color3.fromRGB(0, 104, 156)
local PANEL = Color3.fromRGB(0, 31, 51) -- an upgrade's card; the same panel, pill and edge colours as the Backpack window
local PILL = Color3.fromRGB(0, 58, 90)
local PILL_EDGE = Color3.fromRGB(26, 125, 184)
local PILL_TEXT = Color3.fromRGB(143, 208, 255)
local GLOW = Color3.fromRGB(110, 196, 255)
local BLUE = Color3.fromRGB(20, 168, 244)
local OFF = Color3.fromRGB(0, 66, 100) -- a pill that cannot be pressed
local DIM = Color3.fromRGB(120, 160, 184)
local WHITE = Color3.new(1, 1, 1)
local INK = Color3.fromRGB(8, 8, 18)

-- A frame or button with rounded corners and, with `px`, an edge.
local function round(parent: Instance, class: string, color: Color3, radius: UDim, edge: Color3?, px: number?): any
	local f = Instance.new(class) :: any
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius
	corner.Parent = f
	if edge then
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Color = edge
		stroke.Thickness = px or 3
		stroke.Parent = f
	end
	f.Parent = parent
	return f
end

local function button(parent: Instance, color: Color3, edge: Color3?): TextButton
	local b = round(parent, "TextButton", color, UDim.new(0.5, 0), edge, 2)
	b.Text = ""
	b.AutoButtonColor = false
	return b
end

local function text(parent: Instance, value: string, role: string, color: Color3, x, y, w, h): TextLabel
	local label = K.label(parent, value, UDim2.fromScale(w, h), role, color)
	label.Position = UDim2.fromScale(x, y)
	return label
end

-- The upgrade shop of the lobby: a tile at the middle of the right edge opens a dark glowing window with one card per
-- permanent upgrade (the look is the owner's reference picture, 2026-12-15). The button with the coin and the price
-- buys the next level. The client only shows state and sends the id to buy: the server decides.
local UpgradeController = Owl.CreateController({
	Name = "UpgradeController",
})

function UpgradeController:OwlInit()
	self.PlayerDataService = Owl.GetService("PlayerDataService")
end

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function UpgradeController:OwlStart()
	local palette = GameStyle.use()
	local hud = K.screen("UpgradeHud", 5)
	local wins = K.screen("UpgradeWindows", 20)
	local window = BannerWindow(wins, "Upgrades", 0.8, 0.72, TILE_ICON, palette.violet)

	-- A heading and the Gold in a pill straight on the window (no panel around the list: the window is the box).
	text(window.Body, "PERMANENT UPGRADES", "head", WHITE, 0.04, 0.005, 0.55, 0.075).TextXAlignment =
		Enum.TextXAlignment.Left

	local pill = round(window.Body, "Frame", PILL, UDim.new(0.5, 0), PILL_EDGE, 1)
	pill.Position = UDim2.fromScale(0.74, 0.005)
	pill.Size = UDim2.fromScale(0.23, 0.075)
	local goldIcon = Instance.new("ImageLabel")
	goldIcon.AnchorPoint = Vector2.new(0, 0.5)
	goldIcon.Position = UDim2.fromScale(0.08, 0.5)
	goldIcon.Size = UDim2.fromScale(0.85, 0.85)
	goldIcon.SizeConstraint = Enum.SizeConstraint.RelativeYY
	goldIcon.BackgroundTransparency = 1
	goldIcon.Image = Config.CoinFx.Icon
	goldIcon.Parent = pill
	local balance = text(pill, "", "head", PILL_TEXT, 0.3, 0.1, 0.62, 0.8)

	local list = K.list(window.Body, 0, 14)
	list.Position = UDim2.fromScale(0.02, 0.1)
	list.Size = UDim2.fromScale(0.96, 0.89)
	list.ScrollBarImageColor3 = EDGE
	-- The cards are as tall as a part of their width, and the window grows while it opens, so the automatic canvas
	-- stays too short (the last card was cut off): the canvas follows the content instead.
	local layout = list:FindFirstChildOfClass("UIListLayout") :: UIListLayout
	local padding = list:FindFirstChildOfClass("UIPadding") :: UIPadding
	list.AutomaticCanvasSize = Enum.AutomaticSize.None
	local function fit()
		list.CanvasSize =
			UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + padding.PaddingTop.Offset + padding.PaddingBottom.Offset)
	end
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)
	fit()

	local cfg = Config.Upgrades
	local ids = {}
	for id in cfg.Rows do
		table.insert(ids, id)
	end
	table.sort(ids, function(a, b)
		return cfg.Rows[a].Order < cfg.Rows[b].Order
	end)

	local gold = 0
	local levels: { [string]: number } = {}

	-- One part per level, the bought ones in the upgrade's colour, with the level written over them.
	local function segments(row: Instance, level: number, max: number, color: Color3)
		local bar = round(row, "Frame", EMPTY, UDim.new(0.5, 0), INK, 2)
		bar.Position = UDim2.fromScale(0.035, 0.52)
		bar.Size = UDim2.fromScale(0.93, 0.17)
		if level > 0 then
			local fill = round(bar, "Frame", color, UDim.new(0.5, 0))
			fill.Size = UDim2.fromScale(level / max, 1)
		end
		for i = 1, max - 1 do
			local line = Instance.new("Frame")
			line.AnchorPoint = Vector2.new(0.5, 0)
			line.Position = UDim2.fromScale(i / max, 0)
			line.Size = UDim2.new(0, 2, 1, 0)
			line.BackgroundColor3 = INK
			line.BorderSizePixel = 0
			line.ZIndex = 2
			line.Parent = bar
		end
		text(bar, `Tier {level}/{max}`, "head", WHITE, 0, -0.05, 1, 1.1).ZIndex = 3
	end

	-- The buy button in the bottom right of a card: the coin and the price of the next level.
	local function pricePill(row: Instance, price: number, on: boolean, click: () -> ())
		local b = button(row, if on then BLUE else OFF, if on then GLOW else EDGE)
		b.Position = UDim2.fromScale(0.765, 0.75)
		b.Size = UDim2.fromScale(0.2, 0.19)
		local coin = Instance.new("ImageLabel")
		coin.AnchorPoint = Vector2.new(0, 0.5)
		coin.Position = UDim2.fromScale(0.1, 0.5)
		coin.Size = UDim2.fromScale(0.9, 0.9)
		coin.SizeConstraint = Enum.SizeConstraint.RelativeYY
		coin.BackgroundTransparency = 1
		coin.Image = Config.CoinFx.Icon
		coin.ImageTransparency = if on then 0 else 0.4
		coin.Parent = b
		text(b, tostring(price), "head", if on then WHITE else DIM, 0.38, 0.08, 0.54, 0.84)
		b.Activated:Connect(function()
			if on then
				click()
			end
		end)
	end

	local function rebuild()
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		balance.Text = tostring(gold)

		for i, id in ids do
			local upgrade = cfg.Rows[id]
			local level = Upgrades.level(levels, id, cfg.Prices)
			local price = Upgrades.price(level, cfg.Prices)
			local on = price ~= nil and gold >= price

			local row = round(list, "Frame", PANEL, UDim.new(0, 12), EDGE, 2)
			row.Name = id
			row.LayoutOrder = i
			row.Size = UDim2.fromScale(0.95, 0.26)
			row.SizeConstraint = Enum.SizeConstraint.RelativeXX

			-- Info is the bonus of one level: its number times the level is what the player has now.
			local total = upgrade.Info:gsub("%d+", function(n)
				return tostring(tonumber(n) * level)
			end)
			text(row, upgrade.Name, "head", WHITE, 0.035, 0.08, 0.5, 0.23).TextXAlignment = Enum.TextXAlignment.Left
			text(row, total, "head", BLUE, 0.555, 0.11, 0.41, 0.15).TextXAlignment = Enum.TextXAlignment.Right
			text(row, `{upgrade.Description} {upgrade.Info} per tier.`, "body", GREY, 0.035, 0.33, 0.93, 0.13).TextXAlignment =
				Enum.TextXAlignment.Left

			segments(row, level, #cfg.Prices, COLORS[id] or BLUE)

			if price then
				pricePill(row, price, on, function()
					K.play("Click")
					self.PlayerDataService:Buy(id):catch(warn)
				end)
			else
				text(row, "Maxed", "head", BLUE, 0.55, 0.77, 0.415, 0.15).TextXAlignment = Enum.TextXAlignment.Right
			end
		end
	end

	self.PlayerDataService.Gold:Observe(function(value: number)
		gold = value
		rebuild()
	end)
	self.PlayerDataService.Upgrades:Observe(function(value: { [string]: number })
		levels = value
		rebuild()
	end)

	-- The middle left of the 2 x 3 block of lobby tiles (see the Backpack tile).
	K.tile(hud, "Upgrades", {
		slot = 0,
		col = 1,
		caption = "Upgrades",
		icon = TILE_ICON,
		burst = BURST,
		color = palette.violet,
		onClick = function()
			window.Toggle()
		end,
	})
	NearStall("Upgrades", window)
end

return UpgradeController
