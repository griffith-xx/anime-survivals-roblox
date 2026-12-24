local ReplicatedStorage = game:GetService("ReplicatedStorage")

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

-- The upgrade shop of the lobby: every permanent upgrade on one screen, 4 across (layout picked by the owner from a mock,
-- 2026-12-24). A card says what the player has now, what the next level gives and has its own buy button with the price:
-- green when the Gold is enough, grey when not. The client only shows state and sends the id to buy: the server decides.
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

	local cards = Instance.new("Frame")
	cards.Position = UDim2.fromScale(0, 0.094)
	cards.Size = UDim2.fromScale(1, 0.896)
	cards.BackgroundTransparency = 1
	cards.Parent = window.Body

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

	local function card(id: string, x: number, y: number, w: number, h: number)
		local upgrade = cfg.Rows[id]
		local level = Upgrades.level(levels, id, cfg.Prices)
		local price = Upgrades.price(level, cfg.Prices)
		local max = #cfg.Prices
		-- Info is the bonus of one level: its number times a level is what the player has at that level.
		local function bonus(at: number): string
			return (upgrade.Info:gsub("%d+", function(n)
				return tostring(tonumber(n) * at)
			end))
		end

		local f = WindowKit.box(cards, x, y, w, h, theme.card, 12, WindowKit.INK, 2)
		f.Name = id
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
		local part = (0.9 - 0.015 * (max - 1)) / max
		for i = 1, max do
			local color = if i <= level then WindowKit.GREEN else theme.dark
			WindowKit.box(f, 0.05 + (i - 1) * (part + 0.015), 0.625, part, 0.045, color, 4, WindowKit.INK, 1)
		end
		WindowKit.label(f, upgrade.Description, 0.05, 0.685, 0.9, 0.075, "small", theme.soft)

		if price then
			local on = gold >= price
			local b = WindowKit.button(f, tostring(price), 0.05, 0.775, 0.9, 0.19, if on then "money" else "off")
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
		for _, child in cards:GetChildren() do
			child:Destroy()
		end
		balance.Text = K.fmt(gold)
		local side, gapX, gapY = 0.017, 0.012, 0.021
		local rows = math.ceil(#ids / COLUMNS)
		local w = (1 - 2 * side - gapX * (COLUMNS - 1)) / COLUMNS
		local h = (1 - gapY * (rows - 1)) / rows
		for i, id in ids do
			local column, row = (i - 1) % COLUMNS, (i - 1) // COLUMNS
			card(id, side + column * (w + gapX), row * (h + gapY), w, h)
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
