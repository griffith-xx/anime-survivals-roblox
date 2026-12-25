local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local BannerWindow = require(ReplicatedStorage.Shared.BannerWindow)
local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)
local WindowKit = require(ReplicatedStorage.Shared.WindowKit)

local BURST = "rbxassetid://138752564928244" -- the light rays turning behind the icon, the same as the other tiles
local ICON = "rbxassetid://124943051579644" -- Shop_icon_ink (scripts/ASSETS.md)
local WHITE = Color3.new(1, 1, 1)

-- The game passes of the lobby (Config.Products.Passes): a card for each with its price and BUY, or OWNED. A pass with
-- no id yet is left out, and with none at all there is no tile. What a pass gives is the server's (PurchaseService).
local PassController = Owl.CreateController({
	Name = "PassController",
})

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function PassController:OwlStart()
	self.PurchaseService = Owl.GetService("PurchaseService")
	local sold = {}
	for key, pass in Config.Products.Passes do
		if pass.Id ~= 0 then
			table.insert(sold, { key = key, pass = pass })
		end
	end
	if #sold == 0 then
		return
	end
	table.sort(sold, function(a, b)
		return a.pass.Order < b.pass.Order
	end)

	local palette = GameStyle.use()
	local hud = K.screen("PassHud", 5)
	local wins = K.screen("PassWindows", 20)
	local window = BannerWindow(wins, "Passes", 0.9, 0.5, ICON, palette.violet)
	local theme = WindowKit.theme(palette.violet)
	window.Paint(theme.back, theme.rim)

	local cards = {}
	local GAP = 0.03
	local width = (1 - GAP * (#sold + 1)) / #sold
	for i, entry in sold do
		local card = WindowKit.box(
			window.Body,
			GAP + (i - 1) * (width + GAP),
			0.03,
			width,
			0.92,
			theme.card,
			12,
			WindowKit.INK,
			3
		)
		WindowKit.label(card, entry.pass.Title, 0.05, 0.08, 0.9, 0.16, "head", WHITE)
		WindowKit.label(card, entry.pass.Description, 0.06, 0.28, 0.88, 0.4, "body", theme.soft)
		local button = WindowKit.button(card, "BUY", 0.14, 0.72, 0.72, 0.2, "money")
		cards[entry.key] = { button = button, price = nil :: number? }
		button.Activated:Connect(function()
			if button:GetAttribute("Kind") ~= "off" then
				MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, entry.pass.Id)
			end
		end)
	end

	local owned: { [string]: boolean } = {}
	local function render()
		for key, card in cards do
			card.button.Text = if owned[key] then "OWNED" else `{K.ROBUX}{card.price or "..."}`
			K.setKind(card.button, if owned[key] then "off" else "money")
		end
	end
	render()
	self.PurchaseService.Passes:Observe(function(value: { [string]: boolean })
		owned = value
		render()
	end)
	for _, entry in sold do
		task.spawn(function()
			local ok, info =
				pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, entry.pass.Id, Enum.InfoType.GamePass)
			if ok then
				cards[entry.key].price = info.PriceInRobux
				render()
			end
		end)
	end

	K.tile(hud, "Passes", {
		slot = 0,
		col = 3, -- under the Daily tile
		caption = "Passes",
		icon = ICON,
		burst = BURST,
		color = palette.violet,
		onClick = function()
			window.Toggle()
		end,
	})
end

return PassController
