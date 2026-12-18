local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local BannerWindow = require(ReplicatedStorage.Shared.BannerWindow)
local ChestTile = require(ReplicatedStorage.Shared.ChestTile)
local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)
local LobbyVoxel = require(ReplicatedStorage.Shared.LobbyVoxel)

local PANEL = Color3.fromRGB(0, 31, 51) -- the same panel and edge as the Backpack window
local EDGE = Color3.fromRGB(0, 104, 156)
local WHITE = Color3.new(1, 1, 1)
local LEAVE_MARGIN = 2 -- studs past the radius before the window may open again: no flicker on the line

-- The chest shop (owner, 2026-12-18): walking up to the green stall of the lobby opens a window with one card for each
-- kind of crest chest: the tile (with how many the player owns), its name, the price in Gold and a button to buy 1 and
-- one to buy 10. The client only shows state and sends intent: PlayerDataService decides the price and the Gold.
local ShopController = Owl.CreateController({
	Name = "ShopController",
})

local function label(
	parent: Instance,
	value: string,
	x: number,
	y: number,
	w: number,
	h: number,
	role: string,
	color: Color3
)
	local out = K.label(parent, value, UDim2.fromScale(w, h), role, color)
	out.Position = UDim2.fromScale(x, y)
	out.ZIndex = 14
	return out
end

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function ShopController:OwlStart()
	GameStyle.use() -- the kit skin is chosen once for the client; a window built before it would get the plain one
	self.PlayerDataService = Owl.GetService("PlayerDataService")
	local window = BannerWindow(K.screen("ShopWindows", 20), "Shop", 0.95, 0.62)
	local box = Config.CrestBox

	local panel = Instance.new("Frame")
	panel.Position = UDim2.fromScale(0.02, 0.04)
	panel.Size = UDim2.fromScale(0.96, 0.92)
	panel.BackgroundColor3 = PANEL
	panel.BorderSizePixel = 0
	panel.ZIndex = 11
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = panel
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = EDGE
	edge.Thickness = 2
	edge.Parent = panel
	panel.Parent = window.Body

	-- The Gold the player has, top right.
	local coin = Instance.new("ImageLabel")
	coin.AnchorPoint = Vector2.new(1, 0)
	coin.Position = UDim2.fromScale(0.97, 0.03)
	coin.Size = UDim2.fromScale(0.08, 0.08)
	coin.SizeConstraint = Enum.SizeConstraint.RelativeYY
	coin.BackgroundTransparency = 1
	coin.Image = Config.CoinFx.Icon
	coin.ZIndex = 14
	coin.Parent = panel
	local goldText = label(panel, "0", 0.6, 0.03, 0.31, 0.08, "head", Config.CoinFx.Color)
	goldText.TextXAlignment = Enum.TextXAlignment.Right

	local grid = Instance.new("Frame")
	grid.Position = UDim2.fromScale(0.03, 0.14)
	grid.Size = UDim2.fromScale(0.94, 0.82)
	grid.BackgroundTransparency = 1
	grid.ZIndex = 12
	grid.Parent = panel
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromScale(0.235, 1)
	layout.CellPadding = UDim2.fromScale(0.02, 0)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid

	local gold, owned, waiting = 0, {}, false
	local cards = {} -- chest id -> { count = the "xN" label, buys = { { count, button } } }
	local function redraw()
		goldText.Text = K.fmt(gold)
		for id, card in cards do
			card.count.Text = `x{owned[id] or 0}`
			for _, buy in card.buys do
				K.setKind(
					buy.button,
					if not waiting and gold >= box.Chests[id].Price * buy.count then "money" else "off"
				)
			end
		end
	end

	for i, id in box.Order do
		local chest = box.Chests[id]
		local card = Instance.new("Frame")
		card.LayoutOrder = i
		card.BackgroundTransparency = 1
		card.Parent = grid

		local tile, ownedLabel = ChestTile(card, chest, 0)
		tile.Position = UDim2.fromScale(0.07, 0)
		tile.Size = UDim2.fromScale(0.86, 0.5)
		local square = Instance.new("UIAspectRatioConstraint") -- the height follows the width
		square.Parent = tile
		label(card, chest.Title, 0.02, 0.43, 0.96, 0.09, "body", WHITE)
		local price = Instance.new("ImageLabel")
		price.AnchorPoint = Vector2.new(0, 0.5)
		price.Position = UDim2.fromScale(0.22, 0.585)
		price.Size = UDim2.fromScale(0.07, 0.07)
		price.SizeConstraint = Enum.SizeConstraint.RelativeYY
		price.BackgroundTransparency = 1
		price.Image = Config.CoinFx.Icon
		price.ZIndex = 14
		price.Parent = card
		local priceText = label(card, tostring(chest.Price), 0.4, 0.54, 0.45, 0.09, "head", Config.CoinFx.Color)
		priceText.TextXAlignment = Enum.TextXAlignment.Left

		local buys = {}
		for k, count in box.Counts do
			local button = K.button(card, `Buy{count}`, `BUY x{count}`, UDim2.fromScale(0.9, 0.15), "off")
			button.Position = UDim2.fromScale(0.05, 0.66 + (k - 1) * 0.17)
			K.studs(button.Face, 0.55)
			table.insert(buys, { count = count, button = button })
			button.Activated:Connect(function()
				if waiting or gold < chest.Price * count then
					return
				end
				waiting = true -- the buttons are off until the answer comes, so a second press cannot buy twice
				redraw()
				self.PlayerDataService
					:BuyChest(id, count)
					:andThen(function(bought: boolean)
						if not bought then
							warn("[ShopController] the server did not sell the chest")
						end
					end)
					:catch(warn)
					:finally(function()
						waiting = false
						redraw()
					end)
			end)
		end
		cards[id] = { count = ownedLabel, buys = buys }
	end

	self.PlayerDataService.Gold:Observe(function(value: number)
		gold = value
		redraw()
	end)
	self.PlayerDataService.Chests:Observe(function(value: { [string]: number })
		owned = value
		redraw()
	end)

	-- Walking up to the stall opens the window; it opens again only after the player has walked away from it.
	local shopX, shopZ = LobbyVoxel.shopPoint(0, 6)
	local radius = LobbyVoxel.Config.Shop.Radius
	local near = false
	local waited = 0
	RunService.Heartbeat:Connect(function(dt: number)
		waited += dt
		if waited < 0.2 then
			return
		end
		waited = 0
		local character = Players.LocalPlayer.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if root == nil then
			return
		end
		local distance = (Vector2.new(root.Position.X, root.Position.Z) - Vector2.new(shopX, shopZ)).Magnitude
		if not near and distance <= radius then
			near = true
			window.Set(true)
		elseif near and distance > radius + LEAVE_MARGIN then
			near = false
			window.Set(false)
		end
	end)
end

return ShopController
