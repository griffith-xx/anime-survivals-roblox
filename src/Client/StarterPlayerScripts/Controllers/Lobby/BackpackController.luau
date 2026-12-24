local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local BannerWindow = require(ReplicatedStorage.Shared.BannerWindow)
local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)
local WindowKit = require(ReplicatedStorage.Shared.WindowKit)

local TILE_ICON = "rbxassetid://87666993815558" -- the Backpack tile (scripts/ASSETS.md)
local BURST = "rbxassetid://138752564928244" -- the light rays turning behind the icon, the same as the other tiles

local WHITE = Color3.new(1, 1, 1)

-- The Backpack window of the lobby (layout picked by the owner from a mock, 2026-12-24): a card for every kind of
-- Config.CrestBox.Chests with how many the player owns, none included, and at the side the picked one: what it does,
-- Chances (the odds, in the window of CrestBoxController), and buttons that open 1, 5, 10 or all of them (grey when the
-- player owns fewer). The client only shows state and sends intent: the server decides what a chest gives.
local BackpackController = Owl.CreateController({
	Name = "BackpackController",
})

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function BackpackController:OwlStart()
	self.PlayerDataService = Owl.GetService("PlayerDataService")
	self.CrestBoxController = Owl.GetController("CrestBoxController")
	local palette = GameStyle.use()
	local hud = K.screen("BackpackHud", 5)
	local wins = K.screen("BackpackWindows", 20)
	local window = BannerWindow(wins, "Backpack", 1.09, 0.586, TILE_ICON, palette.orange)
	local theme = WindowKit.charcoal(palette.orange)
	window.Paint(theme.back, theme.rim)

	local cards = Instance.new("Frame")
	cards.Position = UDim2.fromScale(0.017, 0)
	cards.Size = UDim2.fromScale(0.633, 0.975)
	cards.BackgroundTransparency = 1
	cards.Parent = window.Body

	local side = WindowKit.box(window.Body, 0.664, 0, 0.319, 0.975, theme.card, 12, WindowKit.INK, 3)
	local picture = WindowKit.image(side, "", 0.5, 0.145, 0.25)
	local title = WindowKit.label(side, "", 0.05, 0.28, 0.9, 0.085, "head", WHITE)
	local about = WindowKit.label(side, "", 0.05, 0.368, 0.9, 0.065, "body", theme.soft)
	local chances = WindowKit.button(side, "CHANCES", 0.12, 0.45, 0.76, 0.09, "main")
	WindowKit.label(side, "OPEN", 0.05, 0.575, 0.9, 0.065, "head", theme.soft)

	local owned: { [string]: number } = {}
	local chosen = Config.CrestBox.Order[1] -- the chest the side shows
	local picked = false -- whether the player has pressed a card; until then the side shows one they own

	-- One button per count, then one for all of them.
	local uses: { { count: number, button: TextButton } } = {}
	for i, count in Config.CrestBox.UseCounts do
		local x = 0.04 + (i - 1) * 0.31
		table.insert(uses, { count = count, button = WindowKit.button(side, `{count}x`, x, 0.65, 0.3, 0.15, "off") })
	end
	table.insert(uses, { count = 0, button = WindowKit.button(side, "OPEN ALL", 0.04, 0.825, 0.92, 0.15, "off") })

	local function enough(count: number): boolean
		local n = owned[chosen] or 0
		return n >= math.max(count, 1)
	end

	local function rebuild()
		for _, child in cards:GetChildren() do
			child:Destroy()
		end
		if not picked then
			for _, id in Config.CrestBox.Order do
				if (owned[id] or 0) > 0 then
					chosen = id
					break
				end
			end
		end

		for i, id in Config.CrestBox.Order do
			local chest = Config.CrestBox.Chests[id]
			local n = owned[id] or 0
			local color = Color3.fromRGB(table.unpack(chest.Color))
			local column, row = (i - 1) % 2, (i - 1) // 2
			local button = Instance.new("TextButton")
			button.Name = id
			button.Text = ""
			button.AutoButtonColor = false
			button.Position = UDim2.fromScale(column * 0.51, row * 0.5125)
			button.Size = UDim2.fromScale(0.49, 0.4875)
			WindowKit.dress(
				button,
				if n > 0 then theme.card else theme.dark,
				12,
				if id == chosen then WindowKit.GOLD else color,
				if id == chosen then 6 else 3
			)
			button.Parent = cards
			local icon = WindowKit.image(button, chest.Icon, 0.5, 0.41, 0.66)
			icon.ImageTransparency = if n > 0 then 0 else 0.75
			WindowKit.label(button, chest.Title, 0.05, 0.77, 0.9, 0.18, "head", if n > 0 then color else theme.faded)
			local pill = WindowKit.box(button, 0.76, 0.05, 0.21, 0.18, theme.dark, 20, WindowKit.INK, 1)
			WindowKit.label(pill, `x{n}`, 0.05, 0.05, 0.9, 0.9, "head", WHITE)
			button.Activated:Connect(function()
				K.play("Click")
				chosen, picked = id, true
				rebuild()
			end)
		end

		local chest = Config.CrestBox.Chests[chosen]
		local n = owned[chosen] or 0
		picture.Image = chest.Icon
		title.Text = chest.Title
		about.Text = if n > 0 then chest.Description else "You have none. Buy chests at the Shop."
		for _, entry in uses do
			K.setKind(entry.button, if enough(entry.count) then "money" else "off")
			if entry.count == 0 then
				entry.button.Text = `OPEN ALL ({n})`
			end
		end
	end

	chances.Activated:Connect(function()
		window.Set(false)
		self.CrestBoxController:Show(chosen, function()
			window.Set(true)
		end)
	end)
	for _, entry in uses do
		entry.button.Activated:Connect(function()
			if enough(entry.count) then
				self.CrestBoxController:Open(chosen, if entry.count == 0 then owned[chosen] else entry.count)
			end
		end)
	end

	self.PlayerDataService.Chests:Observe(function(value: { [string]: number })
		owned = value
		rebuild()
	end)

	-- The top left of the 2 x 3 block of lobby tiles (Backpack, Index, Upgrades, Unlocks, Crests, Settings).
	K.tile(hud, "Backpack", {
		slot = -1,
		col = 1,
		caption = "Backpack",
		icon = TILE_ICON,
		burst = BURST,
		color = palette.orange,
		onClick = function()
			window.Toggle()
		end,
	})
end

return BackpackController
