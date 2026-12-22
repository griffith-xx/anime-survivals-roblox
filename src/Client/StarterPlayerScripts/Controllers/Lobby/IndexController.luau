local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local BannerWindow = require(ReplicatedStorage.Shared.BannerWindow)
local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local ItemUnlocks = require(ReplicatedStorage.Shared.ItemUnlocks)
local K = require(ReplicatedStorage.Shared.KitUI)
local Missions = require(ReplicatedStorage.Shared.Missions)
local SlotFrame = require(ReplicatedStorage.Shared.SlotFrame)

local TILE_ICON = "rbxassetid://111199832032941" -- the Index tile (scripts/ASSETS.md)
local BURST = "rbxassetid://138752564928244" -- the light rays turning behind the icon, the same as the other tiles

local PANEL = Color3.fromRGB(0, 31, 51) -- a section panel and the card, a little lighter than the window
local EDGE = Color3.fromRGB(0, 104, 156)
local PILL = Color3.fromRGB(0, 58, 90)
local PILL_EDGE = Color3.fromRGB(26, 125, 184)
local PILL_TEXT = Color3.fromRGB(143, 208, 255)
local EMPTY = Color3.fromRGB(0, 37, 58)
local EMPTY_EDGE = Color3.fromRGB(11, 74, 110)
local SOFT = Color3.fromRGB(188, 215, 234)
local HINT = Color3.fromRGB(94, 138, 168)
local WHITE = Color3.new(1, 1, 1)
local SLOTS = 12 -- two rows of six in each section; a slot with nothing in it stays an empty outline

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
-- It lists every weapon this player has unlocked and every item, which
-- is what a level-up can offer them. Pointing at one (a tap on a phone) shows its card, and the card stays on the last
-- one pointed at. How to unlock a weapon is in the Unlocks window, not here.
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

	-- The card on the right: always there, showing the last weapon or item pointed at.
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
	label(card, "Point at a weapon or item to see it here", 0.05, 0.9, 0.9, 0.05, "small", HINT)

	local function show(id: string)
		local weapon = Config.Weapons[id]
		local def = weapon or Config.Items[id]
		kind.Text = if weapon then "WEAPON" else "ITEM"
		kindPill.BackgroundColor3 = if weapon then palette.blue else palette.green
		for _, child in hero:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local slot = SlotFrame(id)
		slot.Size = UDim2.fromScale(1, 1)
		slot.ZIndex = 15
		slot.Parent = hero
		name.Text = def.Title or def.Name
		body.Text = if weapon
			then def.Description or ""
			else `{def.Description}\n{def.PerLevelText or `{string.format("%+d%%", math.round(def.PerLevel * 100))} {def.Info} per level`}`
	end

	-- A panel with a heading, a count pill and a grid of square slots; returns the grid and the count label.
	local function section(title: string, y: number): (Frame, TextLabel)
		local sect = box(panel, 0.018, y, 0.592, 0.452, PANEL, EDGE, UDim.new(0, 12), 11)
		local heading = label(sect, title, 0.042, 0.065, 0.5, 0.13, "head", WHITE)
		heading.TextXAlignment = Enum.TextXAlignment.Left
		local pill = box(sect, 0.8154, 0.065, 0.142, 0.13, PILL, PILL_EDGE, UDim.new(0.5, 0), 12)
		pill.UIStroke.Thickness = 1
		local count = label(pill, "", 0, 0.12, 1, 0.76, "body", PILL_TEXT)

		local grid = Instance.new("Frame")
		grid.Position = UDim2.fromScale(0.05, 0.2685)
		grid.Size = UDim2.fromScale(0.9, 0.685)
		grid.BackgroundTransparency = 1
		grid.ZIndex = 12
		grid.Parent = sect
		local layout = Instance.new("UIGridLayout")
		-- Made square by the constraint below; two rows of six fit the grid.
		layout.CellSize = UDim2.fromScale(0.1453, 0.4595)
		layout.CellPadding = UDim2.fromScale(0.0256, 0.081)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = grid
		local cell = Instance.new("UIAspectRatioConstraint")
		cell.Parent = layout
		return grid, count
	end

	local function fill(grid: Frame, count: TextLabel, ids: { string }, total: number)
		for _, child in grid:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		count.Text = `{#ids} / {total}`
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
			local slot = SlotFrame(id)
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

	local weapons, weaponCount = section("WEAPONS", 0.0335)
	local items, itemCount = section("ITEMS", 0.515)

	local itemTotal = 0
	for _ in Config.Items do
		itemTotal += 1
	end
	-- The same rule the server offers by (PlayerDataService:UnlockedItems).
	local itemIds = table.clone(Config.Unlocked.Items)
	table.sort(itemIds)
	fill(items, itemCount, itemIds, itemTotal)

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
		fill(weapons, weaponCount, ids, weaponTotal)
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
		fill(items, itemCount, itemIds, itemTotal)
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
end

return IndexController
