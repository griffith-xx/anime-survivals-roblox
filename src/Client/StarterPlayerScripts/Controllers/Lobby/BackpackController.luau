local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local BannerWindow = require(ReplicatedStorage.Shared.BannerWindow)
local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local ChestTile = require(ReplicatedStorage.Shared.ChestTile)
local K = require(ReplicatedStorage.Shared.KitUI)

local TILE_ICON = "rbxassetid://87666993815558" -- the Backpack tile (scripts/ASSETS.md)
local BURST = "rbxassetid://138752564928244" -- the light rays turning behind the icon, the same as the other tiles

local PANEL = Color3.fromRGB(0, 31, 51) -- a section panel and the card, a little lighter than the window
local EDGE = Color3.fromRGB(0, 104, 156)
local HINT = Color3.fromRGB(94, 138, 168)
local WHITE = Color3.new(1, 1, 1)
local POPUP = Color3.fromRGB(24, 24, 28) -- the menu that a press opens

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
	out.TextWrapped = true
	out.ZIndex = 14
	return out
end

-- A box with rounded corners and an edge; sizes are parts of its parent.
local function box(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3,
	edgeColor: Color3,
	round: UDim,
	z: number
)
	local f = Instance.new("Frame")
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.ZIndex = z
	local corner = Instance.new("UICorner")
	corner.CornerRadius = round
	corner.Parent = f
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = edgeColor
	stroke.Thickness = 2
	stroke.Parent = f
	f.Parent = parent
	return f
end

-- The Backpack window of the lobby (owner, 2026-12-18): a grid of the chests the player owns, one tile for each kind of
-- Config.CrestBox.Chests they have, with how many (the look of the owner's reference). Pointing at a tile shows its
-- name and what it does; pressing it opens a small menu beside it: Chances (the odds, in the chest window of
-- CrestBoxController), Use 1x, 5x, 10x (dim while fewer are owned) and Use All xN (all N owned). The weapon and item list that was
-- here is the Index. How a chest is got is not decided, so a new player's grid is empty.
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
	local window = BannerWindow(wins, "Backpack", 0.95, 0.5, TILE_ICON, palette.orange)
	local panel = box(window.Body, 0.02, 0.04, 0.96, 0.92, PANEL, EDGE, UDim.new(0, 12), 11)

	local grid = Instance.new("Frame")
	grid.Position = UDim2.fromScale(0.03, 0.08)
	grid.Size = UDim2.fromScale(0.94, 0.84)
	grid.BackgroundTransparency = 1
	grid.ZIndex = 12
	grid.Parent = panel
	local layout = Instance.new("UIGridLayout")
	-- Made square by the constraint below; six tiles in a row.
	layout.CellSize = UDim2.fromScale(0.1453, 0.4595)
	layout.CellPadding = UDim2.fromScale(0.0256, 0.063)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	local cell = Instance.new("UIAspectRatioConstraint")
	cell.Parent = layout
	local none = label(panel, "No chests yet", 0.05, 0.42, 0.9, 0.16, "head", HINT)

	-- Pointing at a tile: its name and what it does, under the tile.
	local tip = box(panel, 0, 0, 0.26, 0.4, POPUP, EDGE, UDim.new(0, 10), 30)
	tip.Visible = false
	local tipTitle = label(tip, "", 0.06, 0.1, 0.88, 0.4, "head", WHITE)
	tipTitle.TextXAlignment = Enum.TextXAlignment.Left
	tipTitle.ZIndex = 31
	local tipBody = label(tip, "", 0.06, 0.52, 0.88, 0.36, "small", WHITE)
	tipBody.TextXAlignment = Enum.TextXAlignment.Left
	tipBody.ZIndex = 31

	-- Pressing a tile: a menu beside it. The catcher under it closes the menu on a press anywhere else.
	local catcher = Instance.new("TextButton")
	catcher.Size = UDim2.fromScale(1, 1)
	catcher.BackgroundTransparency = 1
	catcher.Text = ""
	catcher.Visible = false
	catcher.ZIndex = 20
	catcher.Parent = panel
	local menu = box(panel, 0, 0, 0.21, 0.62, POPUP, Color3.fromRGB(70, 70, 78), UDim.new(0, 10), 40)
	menu.Visible = false
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0.025, 0)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = menu
	local chances = K.button(menu, "Chances", "Chances", UDim2.fromScale(0.88, 0.155), "main")
	chances.LayoutOrder = 1
	local uses = {}
	local useCounts = table.clone(Config.CrestBox.UseCounts)
	table.insert(useCounts, 0) -- 0: every chest of the kind that is owned
	for i, count in useCounts do
		local use = K.button(menu, `Use{count}`, `Use {count}x`, UDim2.fromScale(0.88, 0.155), "money")
		use.LayoutOrder = i + 1
		table.insert(uses, { count = count, button = use })
	end

	local owned: { [string]: number } = {}
	local chosen = "" -- the chest the menu is for
	local function closeMenu()
		menu.Visible = false
		catcher.Visible = false
	end
	catcher.Activated:Connect(closeMenu)
	-- Where a box of `size` (parts of the panel) goes so that it starts at the tile's lower right and stays inside the panel.
	local function place(frame: Frame, tile: GuiObject, dx: number, dy: number)
		local at = tile.AbsolutePosition - panel.AbsolutePosition
		local room = panel.AbsoluteSize
		local x = math.min(at.X + tile.AbsoluteSize.X * dx, room.X - room.X * frame.Size.X.Scale)
		local y = math.min(at.Y + tile.AbsoluteSize.Y * dy, room.Y - room.Y * frame.Size.Y.Scale)
		frame.Position = UDim2.fromOffset(x, y)
	end
	chances.Activated:Connect(function()
		closeMenu()
		window.Set(false)
		self.CrestBoxController:Show(chosen, function()
			window.Set(true)
		end)
	end)
	for _, entry in uses do
		entry.button.Activated:Connect(function()
			local n = owned[chosen] or 0
			local count = if entry.count == 0 then n else entry.count
			if count < 1 or n < count then
				return
			end
			closeMenu()
			self.CrestBoxController:Open(chosen, count)
		end)
	end

	local function rebuild()
		for _, child in grid:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local any = false
		for i, id in Config.CrestBox.Order do
			local n = owned[id] or 0
			if n < 1 then
				continue
			end
			any = true
			local chest = Config.CrestBox.Chests[id]
			local tile = ChestTile(grid, chest, n)
			tile.Name = id
			tile.LayoutOrder = i
			tile.MouseEnter:Connect(function()
				if menu.Visible or UserInputService.PreferredInput == Enum.PreferredInput.Touch then
					return
				end
				tipTitle.Text = chest.Title
				tipBody.Text = chest.Description
				place(tip, tile, 1, 1)
				tip.Visible = true
			end)
			tile.MouseLeave:Connect(function()
				tip.Visible = false
			end)
			tile.Activated:Connect(function()
				tip.Visible = false
				chosen = id
				for _, entry in uses do
					local count = if entry.count == 0 then n else entry.count
					if entry.count == 0 then
						entry.button.Text = `Use All x{n}`
					end
					entry.button.Visible = n >= count -- a button for more chests than owned is not shown
				end
				place(menu, tile, 0.6, 0.5)
				catcher.Visible = true
				menu.Visible = true
			end)
		end
		none.Visible = not any
	end
	self.PlayerDataService.Chests:Observe(function(value: { [string]: number })
		owned = value
		closeMenu()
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
