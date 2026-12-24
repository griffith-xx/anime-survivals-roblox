local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local BannerWindow = require(ReplicatedStorage.Shared.BannerWindow)
local Config = require(ReplicatedStorage.Shared.Config)
local Crest = require(ReplicatedStorage.Shared.Crest)
local Evolution = require(ReplicatedStorage.Shared.Evolution)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local ItemUnlocks = require(ReplicatedStorage.Shared.ItemUnlocks)
local K = require(ReplicatedStorage.Shared.KitUI)
local Missions = require(ReplicatedStorage.Shared.Missions)
local NearStall = require(ReplicatedStorage.Shared.NearStall)
local SlotFrame = require(ReplicatedStorage.Shared.SlotFrame)

local TILE_ICON = "rbxassetid://111199832032941" -- the Index tile (scripts/ASSETS.md)
local BURST = "rbxassetid://138752564928244" -- the light rays turning behind the icon, the same as the other tiles

local PANEL = Color3.fromRGB(0, 31, 51) -- a section panel and the card, a little lighter than the window
local EDGE = Color3.fromRGB(0, 104, 156)
local PILL = Color3.fromRGB(0, 58, 90)
local PILL_EDGE = Color3.fromRGB(26, 125, 184)
local EMPTY = Color3.fromRGB(0, 37, 58)
local EMPTY_EDGE = Color3.fromRGB(11, 74, 110)
local SOFT = Color3.fromRGB(188, 215, 234)
local HINT = Color3.fromRGB(94, 138, 168)
local WHITE = Color3.new(1, 1, 1)
local SLOTS = 24 -- four rows of six on each tab; a slot with nothing in it stays an empty outline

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

-- The Index window of the lobby: a copy of the Backpack window (owner, 2026-12-18), which is to become the box storage.
-- Three tabs: the weapons and items this player has unlocked, which is what a level-up can offer them, and the crests
-- whose weapons they have all unlocked, which is what a crest box can give them (owner, 2026-12-22). Pointing at one (a tap on a phone) shows its card, and the card stays on the last
-- one pointed at. The card of a weapon or an item in an evolution recipe tells the recipe. How to unlock one is in the
-- Unlocks window, not here.
local IndexController = Owl.CreateController({
	Name = "IndexController",
})

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function IndexController:OwlStart()
	self.PlayerDataService = Owl.GetService("PlayerDataService")
	local palette = GameStyle.use()
	local hud = K.screen("IndexHud", 5)
	local wins = K.screen("IndexWindows", 20)
	local window = BannerWindow(wins, "Index", 1.04, 0.65)
	local panel = window.Body

	-- The card on the right: always there, showing the last one pointed at.
	local card = box(panel, 0.629, 0.0335, 0.353, 0.933, PANEL, EDGE, UDim.new(0, 12), 13)
	local kindPill = box(card, 0.323, 0.04, 0.355, 0.063, palette.blue, WHITE, UDim.new(0.5, 0), 14)
	kindPill.UIStroke.Enabled = false
	local kind = label(kindPill, "", 0, 0.1, 1, 0.8, "body", WHITE)
	local hero = Instance.new("Frame")
	hero.AnchorPoint = Vector2.new(0.5, 0)
	hero.Position = UDim2.fromScale(0.5, 0.139)
	hero.Size = UDim2.fromScale(0.387, 0.27)
	hero.BackgroundTransparency = 1
	hero.ZIndex = 14
	hero.Parent = card
	local square = Instance.new("UIAspectRatioConstraint")
	square.Parent = hero
	local name = label(card, "", 0.05, 0.455, 0.9, 0.1, "head", WHITE)
	local divider = box(card, 0.129, 0.58, 0.742, 0.004, EDGE, EDGE, UDim.new(0, 0), 14)
	divider.UIStroke.Enabled = false
	local body = label(card, "", 0.08, 0.615, 0.84, 0.27, "body", SOFT)
	body.TextYAlignment = Enum.TextYAlignment.Top
	-- The evolution recipe, under a shorter description; only a weapon or an item in one has it.
	local hintLabel = label(card, "", 0.08, 0.775, 0.84, 0.115, "body", palette.yellow)
	label(card, "Point at one to see it here", 0.05, 0.9, 0.9, 0.05, "small", HINT)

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
		local def = Config.Weapons[id] or Config.Items[id]
		return def.Title or def.Name
	end

	local function show(id: string)
		local crest, weapon = Config.Crests[id], Config.Weapons[id]
		local def = crest or weapon or Config.Items[id]
		kind.Text = if crest then "CREST" elseif weapon then "WEAPON" else "ITEM"
		kindPill.BackgroundColor3 = if crest then palette.violet elseif weapon then palette.blue else palette.green
		for _, child in hero:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local slot = frame(id)
		slot.Size = UDim2.fromScale(1, 1)
		slot.ZIndex = 15
		slot.Parent = hero
		name.Text = def.Title or def.Name
		body.Text = if crest
			then Crest.describe(crest, Config.Weapons, Config.Items)
			elseif weapon then def.Description or ""
			else `{def.Description}\n{def.PerLevelText or `{string.format("%+d%%", math.round(def.PerLevel * 100))} {def.Info} per level`}`
		local hint = if crest then nil else Evolution.hint(id, Config.Evolutions, titleOf)
		hintLabel.Text = hint or ""
		body.Size = UDim2.fromScale(0.84, if hint then 0.15 else 0.27)
	end

	-- The left side: a row of tabs, and under it the grid of the open tab. A tab's text holds its count.
	local sect = box(panel, 0.018, 0.0335, 0.592, 0.933, PANEL, EDGE, UDim.new(0, 12), 11)
	local tabs: { { button: TextButton, text: TextLabel, grid: Frame, title: string } } = {}

	local function open(index: number)
		for i, tab in tabs do
			tab.grid.Visible = i == index
			tab.button.BackgroundColor3 = if i == index then palette.blue else PILL
		end
	end

	local function newTab(title: string): { button: TextButton, text: TextLabel, grid: Frame, title: string }
		local index = #tabs + 1
		local button = Instance.new("TextButton")
		button.Name = title
		button.Text = ""
		button.AutoButtonColor = false
		button.Position = UDim2.fromScale(0.05 + (index - 1) * 0.305, 0.03)
		button.Size = UDim2.fromScale(0.29, 0.085)
		button.BorderSizePixel = 0
		button.ZIndex = 12
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = button
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Color = PILL_EDGE
		stroke.Parent = button
		button.Parent = sect
		local text = label(button, title, 0.05, 0.18, 0.9, 0.64, "body", WHITE)

		local grid = Instance.new("Frame")
		grid.Position = UDim2.fromScale(0.05, 0.15)
		grid.Size = UDim2.fromScale(0.9, 0.82)
		grid.BackgroundTransparency = 1
		grid.ZIndex = 12
		grid.Parent = sect
		local layout = Instance.new("UIGridLayout")
		-- Made square by the constraint below; four rows of six fit the grid.
		layout.CellSize = UDim2.fromScale(0.1453, 0.181)
		layout.CellPadding = UDim2.fromScale(0.0256, 0.032)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = grid
		local cell = Instance.new("UIAspectRatioConstraint")
		cell.Parent = layout

		local tab = { button = button, text = text, grid = grid, title = title }
		tabs[index] = tab
		button.Activated:Connect(function()
			open(index)
		end)
		return tab
	end

	local function fill(tab: { text: TextLabel, grid: Frame, title: string }, ids: { string }, total: number)
		local grid = tab.grid
		for _, child in grid:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		tab.text.Text = `{tab.title} {#ids}/{total}`
		for i = 1, SLOTS do
			local id = ids[i]
			if not id then
				local empty = box(grid, 0, 0, 1, 1, EMPTY, EMPTY_EDGE, UDim.new(0, 8), 12)
				empty.LayoutOrder = i
				continue
			end
			local button = Instance.new("TextButton")
			button.Name = id
			button.LayoutOrder = i
			button.Text = ""
			button.BackgroundTransparency = 1
			button.ZIndex = 12
			button.Parent = grid
			local slot = frame(id)
			slot.Size = UDim2.fromScale(1, 1)
			slot.ZIndex = 13
			slot.Parent = button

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
	end

	local weapons = newTab("WEAPONS")
	local items = newTab("ITEMS")
	local crests = newTab("CRESTS")
	open(1)

	local itemTotal = 0
	for _ in Config.Items do
		itemTotal += 1
	end
	-- The same rule the server offers by (PlayerDataService:UnlockedItems).
	local itemIds = table.clone(Config.Unlocked.Items)
	table.sort(itemIds)
	fill(items, itemIds, itemTotal)

	-- What a player can unlock: every weapon but the ones an evolution makes.
	local evolved: { [string]: boolean } = {}
	for _, recipe in Config.Evolutions do
		evolved[recipe.To] = true
	end
	local weaponTotal = 0
	for id in Config.Weapons do
		if not evolved[id] then
			weaponTotal += 1
		end
	end

	-- The same rule the server offers by (PlayerDataService:UnlockedWeapons).
	local done: { [string]: boolean } = {}
	local locked: { string } = {}
	local first = itemIds[1]
	local function refresh()
		local ids = Missions.weapons(Config.Unlocked.Weapons, done, Config.Missions, locked)
		first = ids[1] or itemIds[1]
		fill(weapons, ids, weaponTotal)

		-- The crests a box can give (CrestBox.pool uses the same rule).
		local crestIds, crestTotal = {}, 0
		for id, row in Config.Crests do
			crestTotal += 1
			if Crest.available(row, ids) then
				table.insert(crestIds, id)
			end
		end
		table.sort(crestIds)
		fill(crests, crestIds, crestTotal)
	end
	refresh()
	show(first)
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
		fill(items, itemIds, itemTotal)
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
		color = palette.yellow,
		onClick = function()
			show(first)
			window.Toggle()
		end,
	})
	NearStall("Index", window, function()
		show(first)
	end)
end

return IndexController
