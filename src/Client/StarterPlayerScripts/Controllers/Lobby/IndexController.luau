local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local BannerWindow = require(ReplicatedStorage.Shared.BannerWindow)
local Config = require(ReplicatedStorage.Shared.Config)
local Crest = require(ReplicatedStorage.Shared.Crest)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local ItemUnlocks = require(ReplicatedStorage.Shared.ItemUnlocks)
local K = require(ReplicatedStorage.Shared.KitUI)
local Missions = require(ReplicatedStorage.Shared.Missions)
local NearStall = require(ReplicatedStorage.Shared.NearStall)
local SlotFrame = require(ReplicatedStorage.Shared.SlotFrame)

local TILE_ICON = "rbxassetid://111199832032941" -- the Index tile (scripts/ASSETS.md)
local BURST = "rbxassetid://138752564928244" -- the light rays turning behind the icon, the same as the other tiles

-- Warm and dark, to go with the red title bar (owner, 2026-12-24).
local BACK = Color3.fromRGB(38, 28, 34)
local RIM = Color3.fromRGB(255, 90, 110)
local CARD = Color3.fromRGB(58, 44, 52)
local CARD_LOCKED = Color3.fromRGB(44, 34, 40)
local DARK = Color3.fromRGB(30, 22, 28)
local LINE = Color3.fromRGB(96, 70, 82)
local INK = Color3.fromRGB(8, 6, 14)
local SOFT = Color3.fromRGB(214, 196, 204)
local FADED = Color3.fromRGB(150, 125, 138)
local BAR = Color3.fromRGB(50, 225, 20)
local WHITE = Color3.new(1, 1, 1)
local COLUMNS = 4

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
	out.ZIndex = 2
	return out
end

-- Rounded corners, a colour and an edge `px` thick.
local function dress(f: GuiObject, color: Color3, radius: number, edge: Color3, px: number): UIStroke
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = f
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = edge
	stroke.Thickness = px
	stroke.Parent = f
	return stroke
end

-- A dressed Frame; sizes are parts of its parent.
local function box(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3,
	radius: number,
	edge: Color3,
	px: number
): Frame
	local f = Instance.new("Frame")
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	dress(f, color, radius, edge, px)
	f.Parent = parent
	return f
end

-- What stands where the picture of a locked entry would be, filling its parent.
local function mystery(parent: Instance)
	local f = box(parent, 0, 0, 1, 1, DARK, 6, LINE, 2)
	label(f, "?", 0.1, 0.12, 0.8, 0.76, "title", FADED)
end

-- The Index window of the lobby (layout picked by the owner from a mock, 2026-12-24). Three tabs: the weapons, the items
-- and the crests, each tab with how many of them are unlocked. A grid of named cards, the unlocked ones first; a locked
-- one is a "?" card. Weapons and items unlocked are what a level-up can offer; a crest is unlocked when its weapons are,
-- which is what a crest box can give (owner, 2026-12-22). Pointing at a card (a tap on a phone) shows it at the side, and
-- the side stays on the last one pointed at. A weapon or an item in an evolution recipe shows the recipe in pictures. How
-- to unlock one is in the Unlocks window, not here.
local IndexController = Owl.CreateController({
	Name = "IndexController",
})

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function IndexController:OwlStart()
	self.PlayerDataService = Owl.GetService("PlayerDataService")
	local palette = GameStyle.use()
	local hud = K.screen("IndexHud", 5)
	local wins = K.screen("IndexWindows", 20)
	local window = BannerWindow(wins, "Index", 1.04, 0.65, TILE_ICON, palette.red)
	window.Paint(BACK, RIM)
	local panel = window.Body

	local lockedIds: { [string]: boolean } = {}
	local rims: { [string]: UIStroke } = {} -- the edge of each card, to mark the one shown
	local selected: string? = nil

	-- The frame of a weapon or an item; a crest has the frame of its first weapon with its own picture.
	local function frame(id: string): Frame
		local crest = Config.Crests[id]
		local slot, icon = SlotFrame(if crest then crest.Weapon else id)
		if crest and crest.Icon then
			icon.Image = crest.Icon
		end
		return slot
	end

	local function titleOf(id: string): string
		local def = Config.Crests[id] or Config.Weapons[id] or Config.Items[id]
		return def.Title or def.Name
	end

	-- The side: always there, showing the last card pointed at.
	local side = box(panel, 0.679, 0, 0.303, 0.975, CARD, 12, INK, 3)
	local hero = Instance.new("Frame")
	hero.AnchorPoint = Vector2.new(0.5, 0)
	hero.Position = UDim2.fromScale(0.5, 0.03)
	hero.Size = UDim2.fromScale(0.26, 0.26)
	hero.SizeConstraint = Enum.SizeConstraint.RelativeYY
	hero.BackgroundTransparency = 1
	hero.Parent = side
	local name = label(side, "", 0.05, 0.305, 0.9, 0.085, "head", WHITE)
	local badge = box(side, 0.3, 0.4, 0.4, 0.058, palette.blue, 8, INK, 3)
	K.studs(badge, 0.55)
	local kind = label(badge, "", 0.05, 0.1, 0.9, 0.8, "head", WHITE)
	local body = label(side, "", 0.07, 0.48, 0.86, 0.24, "body", SOFT)
	body.TextYAlignment = Enum.TextYAlignment.Top
	local recipeBox = box(side, 0.035, 0.745, 0.93, 0.24, DARK, 10, palette.yellow, 2)

	-- "a + b = c" in pictures. A weapon the recipe takes must be at its maximum; an item only has to be held.
	local function showRecipe(id: string)
		local found = nil
		for _, recipe in Config.Evolutions do
			local weapons = recipe.Weapons or { recipe.Weapon }
			if recipe.Item == id or table.find(weapons, id) then
				found = recipe
				break
			end
		end
		recipeBox.Visible = found ~= nil
		body.Size = UDim2.fromScale(0.86, if found then 0.24 else 0.48)
		for _, child in recipeBox:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		if not found then
			return
		end
		label(recipeBox, "EVOLVES IN A CHEST", 0.04, 0.04, 0.92, 0.17, "head", palette.yellow)
		local weapons = found.Weapons or { found.Weapon }
		local parts = {
			{ id = weapons[1], text = `{titleOf(weapons[1])} (max)` },
			if found.Item
				then { id = found.Item, text = titleOf(found.Item) }
				else { id = weapons[2], text = `{titleOf(weapons[2])} (max)` },
			{ id = found.To, text = titleOf(found.To) },
		}
		for i, part in parts do
			local x = 0.04 + (i - 1) * 0.34
			local slot = frame(part.id)
			slot.Position = UDim2.fromScale(x, 0.25)
			slot.Size = UDim2.fromScale(0.24, 0.24)
			slot.SizeConstraint = Enum.SizeConstraint.RelativeXX
			slot.Parent = recipeBox
			label(recipeBox, part.text, x - 0.045, 0.79, 0.33, 0.16, "body", WHITE)
		end
		label(recipeBox, "+", 0.29, 0.38, 0.08, 0.26, "head", WHITE)
		label(recipeBox, "=", 0.63, 0.38, 0.08, 0.26, "head", WHITE)
	end

	local function mark(id: string?, on: boolean)
		local rim = if id then rims[id] else nil
		if rim then
			rim.Color = if on then palette.yellow else INK
			rim.Thickness = if on then 5 else 2
		end
	end

	local function show(id: string)
		mark(selected, false)
		selected = id
		mark(id, true)
		local crest, weapon = Config.Crests[id], Config.Weapons[id]
		local def = crest or weapon or Config.Items[id]
		kind.Text = if crest then "CREST" elseif weapon then "WEAPON" else "ITEM"
		badge.BackgroundColor3 = if crest then palette.violet elseif weapon then palette.blue else palette.green
		for _, child in hero:GetChildren() do
			child:Destroy()
		end
		if lockedIds[id] then
			mystery(hero)
			name.Text = "Locked"
			body.Text = "How to get it is in the Unlocks window."
			recipeBox.Visible = false
			return
		end
		local slot = frame(id)
		slot.Size = UDim2.fromScale(1, 1)
		slot.Parent = hero
		name.Text = titleOf(id)
		body.Text = if crest
			then Crest.describe(crest, Config.Weapons, Config.Items)
			elseif weapon then def.Description or ""
			else `{def.Description}\n{def.PerLevelText or `{string.format("%+d%%", math.round(def.PerLevel * 100))} {def.Info} per level`}`
		showRecipe(id)
	end

	-- The left side: a row of tabs, and under it the grid of the open tab.
	type Tab = {
		title: string,
		button: TextButton,
		studs: ImageLabel?,
		text: TextLabel,
		bar: Frame,
		grid: ScrollingFrame,
		first: string?,
	}
	local tabs: { Tab } = {}

	local function open(index: number)
		for i, tab in tabs do
			tab.grid.Visible = i == index
			tab.button.BackgroundColor3 = if i == index then palette.red else CARD
			if tab.studs then
				tab.studs.Visible = i == index
			end
		end
		local first = tabs[index].first
		if first then
			show(first)
		end
	end

	local function newTab(title: string): Tab
		local index = #tabs + 1
		local button = Instance.new("TextButton")
		button.Name = title
		button.Text = ""
		button.AutoButtonColor = false
		button.Position = UDim2.fromScale(0.018 + (index - 1) * 0.219, 0)
		button.Size = UDim2.fromScale(0.209, 0.105)
		dress(button, CARD, 10, INK, 3)
		button.Parent = panel
		local studs = K.studs(button, 0.55)
		local text = label(button, title, 0.05, 0.1, 0.9, 0.48, "head", WHITE)
		local track = box(button, 0.07, 0.67, 0.86, 0.18, DARK, 6, INK, 2)
		track.ZIndex = 2
		local bar = box(track, 0, 0, 0, 1, BAR, 6, INK, 0)

		local grid = Instance.new("ScrollingFrame")
		grid.Name = title
		grid.Position = UDim2.fromScale(0.018, 0.127)
		grid.Size = UDim2.fromScale(0.647, 0.848)
		grid.BackgroundTransparency = 1
		grid.BorderSizePixel = 0
		grid.ScrollBarThickness = 6
		grid.ScrollBarImageColor3 = LINE
		grid.Parent = panel
		local layout = Instance.new("UIGridLayout")
		local gap = 0.014
		-- The constraint below makes each card as wide as the cell.
		layout.CellSize = UDim2.fromScale((1 - gap * (COLUMNS - 1)) / COLUMNS, 1)
		layout.CellPadding = UDim2.new(gap, 0, 0, 10)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = grid
		local shape = Instance.new("UIAspectRatioConstraint")
		shape.AspectRatio = 1.1
		shape.Parent = layout
		local padding = Instance.new("UIPadding")
		padding.PaddingTop = UDim.new(0, 5) -- room for the edge of the marked card
		padding.PaddingBottom = UDim.new(0, 5)
		padding.PaddingLeft = UDim.new(0, 5)
		padding.PaddingRight = UDim.new(0, 10)
		padding.Parent = grid
		local function fit()
			grid.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + 10)
		end
		layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)

		local tab: Tab = { title = title, button = button, studs = studs, text = text, bar = bar, grid = grid }
		tabs[index] = tab
		button.Activated:Connect(function()
			open(index)
		end)
		return tab
	end

	local function card(tab: Tab, id: string, order: number)
		local locked = lockedIds[id]
		local button = Instance.new("TextButton")
		button.Name = id
		button.LayoutOrder = order
		button.Text = ""
		button.AutoButtonColor = false
		rims[id] = dress(button, if locked then CARD_LOCKED else CARD, 10, INK, 2)
		button.Parent = tab.grid

		local picture = Instance.new("Frame")
		picture.AnchorPoint = Vector2.new(0.5, 0)
		picture.Position = UDim2.fromScale(0.5, 0.05)
		picture.Size = UDim2.fromScale(0.64, 0.64)
		picture.SizeConstraint = Enum.SizeConstraint.RelativeYY
		picture.BackgroundTransparency = 1
		picture.Parent = button
		if locked then
			mystery(picture)
		else
			local slot = frame(id)
			slot.Size = UDim2.fromScale(1, 1)
			slot.Parent = picture
		end
		local caption = if locked then "Locked" else titleOf(id)
		label(button, caption, 0.03, 0.76, 0.94, 0.17, "body", if locked then FADED else WHITE)

		local function point()
			show(id)
		end
		button.MouseEnter:Connect(function()
			if UserInputService.PreferredInput ~= Enum.PreferredInput.Touch then
				point()
			end
		end)
		button.SelectionGained:Connect(point)
		button.Activated:Connect(point)
	end

	-- `ids` are the unlocked ones, in their order; the rest of `all` follow as locked cards.
	local function fill(tab: Tab, ids: { string }, all: { string })
		for _, child in tab.grid:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local order = table.clone(ids)
		local rest = {}
		for _, id in all do
			local locked = table.find(ids, id) == nil
			lockedIds[id] = locked
			if locked then
				table.insert(rest, id)
			end
		end
		table.sort(rest)
		table.move(rest, 1, #rest, #order + 1, order)
		tab.text.Text = `{tab.title} {#ids}/{#order}`
		tab.bar.Size = UDim2.fromScale(#ids / #order, 1)
		tab.first = order[1]
		for i, id in order do
			card(tab, id, i)
		end
		if selected then
			show(selected)
		end
	end

	local weapons = newTab("WEAPONS")
	local items = newTab("ITEMS")
	local crests = newTab("CRESTS")

	local allItems: { string } = {}
	for id in Config.Items do
		table.insert(allItems, id)
	end
	local allCrests: { string } = {}
	for id in Config.Crests do
		table.insert(allCrests, id)
	end
	-- What a player can unlock: every weapon but the ones an evolution makes.
	local evolved: { [string]: boolean } = {}
	for _, recipe in Config.Evolutions do
		evolved[recipe.To] = true
	end
	local allWeapons: { string } = {}
	for id in Config.Weapons do
		if not evolved[id] then
			table.insert(allWeapons, id)
		end
	end

	-- The same rule the server offers by (PlayerDataService:UnlockedItems).
	local itemIds = table.clone(Config.Unlocked.Items)
	table.sort(itemIds)
	fill(items, itemIds, allItems)

	-- The same rule the server offers by (PlayerDataService:UnlockedWeapons).
	local done: { [string]: boolean } = {}
	local locked: { string } = {}
	local function refresh()
		local ids = Missions.weapons(Config.Unlocked.Weapons, done, Config.Missions, locked)
		fill(weapons, ids, allWeapons)

		-- The crests a box can give (CrestBox.pool uses the same rule).
		local crestIds = {}
		for id, row in Config.Crests do
			if Crest.available(row, ids) then
				table.insert(crestIds, id)
			end
		end
		table.sort(crestIds)
		fill(crests, crestIds, allCrests)
	end
	refresh()
	open(1)
	self.PlayerDataService.LockedMissions:Observe(function(ids: { string })
		-- The server sends mission ids; Missions.weapons wants the weapons they give.
		locked = {}
		for _, id in ids do
			local mission = Config.Missions[id]
			if mission and mission.Reward.Weapon then
				table.insert(locked, mission.Reward.Weapon)
			end
		end
		refresh()
	end)
	-- The same rule the server offers by (PlayerDataService:UnlockedItems): lifetime goals, then mission rewards.
	local stats: { [string]: number } = {}
	local function refreshItems()
		itemIds = ItemUnlocks.items(Config.Unlocked.Items, stats, Config.ItemUnlocks)
		for _, id in Missions.items(done, Config.Missions) do
			if table.find(itemIds, id) == nil then
				table.insert(itemIds, id)
			end
		end
		table.sort(itemIds)
		fill(items, itemIds, allItems)
	end
	self.PlayerDataService.Missions:Observe(function(ids: { string })
		done = {}
		for _, id in ids do
			done[id] = true
		end
		refresh()
		refreshItems()
	end)
	self.PlayerDataService.Stats:Observe(function(values: { [string]: number })
		stats = values
		refreshItems()
	end)

	-- The top right of the 2 x 3 block of lobby tiles (see the Backpack tile).
	K.tile(hud, "Index", {
		slot = -1,
		col = 2,
		caption = "Index",
		icon = TILE_ICON,
		burst = BURST,
		color = palette.red,
		onClick = function()
			open(1)
			window.Toggle()
		end,
	})
	NearStall("Index", window, function()
		open(1)
	end)
end

return IndexController
