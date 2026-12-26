local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local BannerWindow = require(ReplicatedStorage.Shared.BannerWindow)
local Config = require(ReplicatedStorage.Shared.Config)
local NearStall = require(ReplicatedStorage.Shared.NearStall)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)
local WindowKit = require(ReplicatedStorage.Shared.WindowKit)

local TILE_ICON = "rbxassetid://104092606612092" -- the Upgrades tile (scripts/ASSETS.md)
local BURST = "rbxassetid://138752564928244" -- the light rays turning behind the icon, the same as the Settings tile

local WHITE = Color3.new(1, 1, 1)
local BONUS = Color3.fromRGB(94, 224, 112) -- what the player has now
local COLUMNS = 4
local TOUCH_COLUMNS = 3 -- on a phone 4 cards leave a text box lower than the smallest text, which then spills

-- The upgrade shop of the lobby: every permanent upgrade, 4 across, scrolling down (owner, 2026-12-24). A card says what
-- the player has now, what the next level gives and has its own buy button with the price: green when the Gold is
-- enough, grey when not. The client only shows state and sends the id to buy: the server decides.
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
	local window = BannerWindow(wins, "Upgrades", 1.09, 0.77, TILE_ICON, palette.violet)
	local theme = WindowKit.theme(palette.violet)
	window.Paint(theme.back, theme.rim)

	WindowKit.label(
		window.Body,
		"Upgrades last forever. They count in every run.",
		0.022,
		0.012,
		0.66,
		0.05,
		"body",
		theme.soft
	).TextXAlignment =
		Enum.TextXAlignment.Left
	local pill = WindowKit.box(window.Body, 0.763, 0, 0.22, 0.075, theme.dark, 28, WindowKit.INK, 2)
	WindowKit.image(pill, Config.CoinFx.Icon, 0.13, 0.5, 0.8)
	local balance = WindowKit.label(pill, "", 0.25, 0.1, 0.68, 0.8, "head", WindowKit.GOLD)
	balance.TextXAlignment = Enum.TextXAlignment.Right

	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local columns = if touch then TOUCH_COLUMNS else COLUMNS
	local cards = WindowKit.grid(window.Body, 0.012, 0.094, 0.976, 0.896, columns, 0.84, 0.012, theme.line)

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

	-- The coin and the price on a buy button.
	local function priceTag(b: TextButton)
		local face = (b :: any).Face
		face.Label.Position = UDim2.fromScale(0.6, 0.5)
		face.Label.Size = UDim2.fromScale(0.54, 0.7)
		WindowKit.image(face, Config.CoinFx.Icon, 0.24, 0.5, 0.68).ZIndex = face.ZIndex + 2
	end

	local function card(id: string, order: number)
		local upgrade = cfg.Rows[id]
		local level = Upgrades.level(levels, id, upgrade.Prices)
		local price = Upgrades.price(level, upgrade.Prices)
		local max = #upgrade.Prices
		-- Info is the bonus of one level: its number times a level is what the player has at that level.
		local function bonus(at: number): string
			return (upgrade.Info:gsub("[%d%.]+", function(n)
				return string.format("%g", tonumber(n) * at)
			end))
		end

		local f = WindowKit.box(cards, 0, 0, 1, 1, theme.card, 12, WindowKit.INK, 2)
		f.Name = id
		f.LayoutOrder = order
		local count = WindowKit.label(f, `{level}/{max}`, 0.62, 0.025, 0.33, 0.085, "body", theme.soft)
		count.TextXAlignment = Enum.TextXAlignment.Right
		WindowKit.image(f, upgrade.Icon, 0.5, 0.185, 0.3)
		WindowKit.label(f, upgrade.Name, 0.05, 0.345, 0.9, 0.12, "head", WHITE)
		WindowKit.label(
			f,
			if level == 0 then "no bonus yet" else bonus(level),
			0.05,
			0.465,
			0.9,
			0.08,
			"body",
			if level == 0 then theme.soft else BONUS
		)
		if price then
			WindowKit.label(f, `next: {bonus(level + 1)}`, 0.05, 0.545, 0.9, 0.065, "small", theme.soft)
		end
		WindowKit.bar(f, 0.05, 0.625, 0.9, 0.045, theme.dark, level / max)
		WindowKit.label(f, upgrade.Description, 0.05, 0.685, 0.9, 0.075, "small", theme.soft)

		if price then
			local on = gold >= price
			local b = WindowKit.button(f, K.fmt(price), 0.05, 0.775, 0.9, 0.19, if on then "money" else "off")
			priceTag(b)
			b.Activated:Connect(function()
				if on then
					self.PlayerDataService:Buy(id):catch(warn)
				end
			end)
		else
			WindowKit.button(f, "MAXED", 0.05, 0.775, 0.9, 0.19, "tabOn")
		end
	end

	local function rebuild()
		local scrolled = cards.CanvasPosition -- buying a card far down must not jump back to the top
		for _, child in cards:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		balance.Text = K.fmt(gold)
		for i, id in ids do
			card(id, i)
		end
		cards.CanvasPosition = scrolled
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
