local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local BannerWindow = require(ReplicatedStorage.Shared.BannerWindow)
local Crest = require(ReplicatedStorage.Shared.Crest)
local Config = require(ReplicatedStorage.Shared.Config)
local CrestEdge = require(ReplicatedStorage.Shared.CrestEdge)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)
local NearStall = require(ReplicatedStorage.Shared.NearStall)
local WindowKit = require(ReplicatedStorage.Shared.WindowKit)

local CREST_ICON = "rbxassetid://100042301381031" -- the Crests tile (scripts/ASSETS.md)
local BURST = "rbxassetid://138752564928244" -- the light rays turning behind the icon, the same as the Settings tile

-- The crests window of the lobby (the look of the Backpack and Maps windows, owner, 2026-12-15): a tile under Settings opens
-- a grid with one tile for each crest and tier the player owns, a glowing edge in the colour of its tier and the number
-- of copies in the corner (the grid look is the owner's reference, 2026-12-18). The tile that is selected has a card at
-- the side: the weapon the run starts with, the items held from the start, the stat bonus at that tier, and the buttons
-- to equip it or merge copies (Config.CrestTiers.MergeCost) into the next tier. A crest not owned is not shown: how to get one is in the Unlocks
-- window (owner, 2026-12-22). The client only shows state and sends intent: the Properties of PlayerDataService decide
-- what the grid says, and the server decides an equip and a merge.
local CrestController = Owl.CreateController({
	Name = "CrestController",
})

function CrestController:OwlInit()
	self.PlayerDataService = Owl.GetService("PlayerDataService")
	self.PurchaseService = Owl.GetService("PurchaseService")
end

local WHITE = Color3.new(1, 1, 1)
local GREEN = Color3.fromRGB(34, 190, 60) -- the disc on the equipped crest
local VALUE = Color3.fromRGB(94, 224, 112) -- the value of a fact on the card
local INK = WindowKit.INK
local BASIC_BADGE = Color3.fromRGB(120, 130, 150) -- the white tier word needs a darker badge than Basic's white

local COLUMNS = 4
local DOUBLE_CLICK = 0.4 -- seconds between two clicks on a tile that equip it

local function weaponName(id: string): string
	return Config.Weapons[id].Title or Config.Weapons[id].Name
end

-- The crests the window shows: the ones owned, the free ones first.
local function shownIds(copies: { [string]: any }): { string }
	local ids = {}
	for id in Config.Crests do
		if copies[id] ~= nil then
			table.insert(ids, id)
		end
	end
	table.sort(ids, function(a, b)
		local x, y = Config.Crests[a].Free == true, Config.Crests[b].Free == true
		return if x == y then a < b else x
	end)
	return ids
end

-- One line per fact, so the card says what a run starts with and what the tier gives.
local function details(crest, tier: string): { string }
	local tiers = Config.CrestTiers
	local names = {}
	for _, id in crest.Weapons or { crest.Weapon } do
		table.insert(names, weaponName(id))
	end
	local out = { `{if #names > 1 then "Weapons" else "Weapon"}: {table.concat(names, ", ")}` }
	local items = {}
	for id, level in crest.Items or {} do
		table.insert(items, `{id} Lv{level}`)
	end
	table.sort(items)
	if #items > 0 then
		table.insert(out, `Starts with: {table.concat(items, ", ")}`)
	end
	local bonus = Crest.bonusLines(Crest.bonusAt(crest.Bonus, tier, tiers), Config.Items)
	if #bonus > 0 then
		table.insert(out, `Bonus: {table.concat(bonus, ", ")}`)
	end
	return out
end

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function CrestController:OwlStart()
	local palette = GameStyle.use()
	local hud = K.screen("CrestHud", 5)
	local wins = K.screen("CrestWindows", 20)
	local window = BannerWindow(wins, "Crests", 1.28, 0.77, CREST_ICON, palette.green)
	local tiers = Config.CrestTiers

	local theme = WindowKit.navy(palette.green)
	window.Paint(theme.back, theme.rim)

	-- Left: the grid of tiles in COLUMNS columns.
	local grid = WindowKit.grid(window.Body, 0.015, 0.01, 0.685, 0.98, COLUMNS, 1.02, 0.035, theme.line)
	grid.Name = "Grid"
	local cells = grid:FindFirstChildOfClass("UIGridLayout") :: UIGridLayout
	cells.CellPadding = UDim2.new(0.035, 0, 0, 20) -- the glows of neighbours kept apart (owner, 2026-12-24)
	local padding = grid:FindFirstChildOfClass("UIPadding") :: UIPadding
	padding.PaddingTop, padding.PaddingLeft = UDim.new(0, 14), UDim.new(0, 14) -- room for the glow and the gold ring
	padding.PaddingBottom, padding.PaddingRight = UDim.new(0, 14), UDim.new(0, 18)

	-- Right: the card of the selected tile.
	local card = WindowKit.box(window.Body, 0.715, 0.02, 0.27, 0.96, theme.card, 12, INK, 3)
	local cardBody = Instance.new("Frame")
	cardBody.BackgroundTransparency = 1
	cardBody.Size = UDim2.fromScale(1, 1)
	cardBody.Parent = card

	local copies: { [string]: { [string]: number } } = {} -- crest id -> tier -> copies
	local equipped = ""
	local equippedTier = ""
	local selId: string? = nil
	local lastClick, lastAt = "", 0 -- the tile clicked last and when: a second click on it soon after equips it
	local selTier: string? = nil
	local second, secondTier = "", "" -- the second crest (Second Crest pass)
	local hasSecond = false

	local function rebuild()
		for _, child in grid:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		for _, child in cardBody:GetChildren() do
			child:Destroy()
		end
		if equipped == "" or equippedTier == "" then
			return -- the data has not arrived yet
		end

		-- One tile for each tier the player has copies of.
		local list = {}
		for _, id in shownIds(copies) do
			local mine = copies[id]
			for _, tier in tiers.Order do
				local n = mine[tier] or 0
				if n > 0 then
					table.insert(list, { id = id, tier = tier, n = n })
				end
			end
		end
		local function find(id: string?, tier: string?)
			for _, t in list do
				if t.id == id and t.tier == tier then
					return t
				end
			end
			return nil
		end
		-- The selected tile, or after a merge the same crest one tier up, or the equipped one.
		local current = find(selId, selTier)
		if current == nil and selTier ~= nil then
			current = find(selId, Crest.nextTier(selTier, tiers))
		end
		current = current or find(equipped, equippedTier) or list[1]
		if current == nil then
			return
		end
		selId, selTier = current.id, current.tier

		for order, t in list do
			local crest = Config.Crests[t.id]
			local isEquipped = t.id == equipped and t.tier == equippedTier
			local selected = t == current

			local tile = Instance.new("TextButton")
			tile.Name = `{t.id}:{t.tier}`
			tile.LayoutOrder = order
			tile.Text = ""
			tile.AutoButtonColor = false
			local edge = WindowKit.dress(tile, theme.card, 12, WHITE, 4)
			CrestEdge.paint(edge, t.tier)
			CrestEdge.glow(tile, t.tier, 4, 12)
			if selected then
				-- A gold ring round the tile: the edge itself keeps the tier's colour.
				local ring = WindowKit.box(tile, 0, 0, 1, 1, theme.card, 16, WindowKit.GOLD, 4)
				ring.BackgroundTransparency = 1
				ring.Position = UDim2.fromOffset(-8, -8)
				ring.Size = UDim2.new(1, 16, 1, 16)
			end

			WindowKit.image(tile, crest.Icon or Config.Weapons[crest.Weapon].Icon, 0.5, 0.38, 0.6)
			WindowKit.label(tile, crest.Name, 0.04, 0.66, 0.92, 0.18, "head", WHITE)
			WindowKit.label(tile, string.upper(t.tier), 0.04, 0.83, 0.92, 0.13, "small", CrestEdge.TierColor[t.tier])
			WindowKit.label(tile, `x{t.n}`, 0.44, 0.03, 0.51, 0.17, "head", WHITE).TextXAlignment =
				Enum.TextXAlignment.Right
			if isEquipped then
				-- A green disc with a tick in the top left corner: the crest the player holds.
				local disc = WindowKit.box(tile, 0.05, 0.05, 0.2, 0.2, GREEN, 100, INK, 2)
				disc.SizeConstraint = Enum.SizeConstraint.RelativeXX
				disc.ZIndex = 3
				-- The tick is two bars, each { middle x, middle y, length, angle }, the first three as parts of the disc.
				for _, arm in { { 0.335, 0.6, 0.25, 43 }, { 0.585, 0.505, 0.5, -47 } } do
					local bar = WindowKit.box(disc, arm[1], arm[2], arm[3], 0.14, WHITE, 100, INK, 0)
					bar.AnchorPoint = Vector2.new(0.5, 0.5)
					bar.Rotation = arm[4]
				end
			end
			if t.id == second and t.tier == secondTier then
				local disc = WindowKit.box(tile, 0.05, 0.05, 0.2, 0.2, GREEN, 100, INK, 2)
				disc.SizeConstraint = Enum.SizeConstraint.RelativeXX
				disc.ZIndex = 3
				WindowKit.label(disc, "2", 0.1, 0.05, 0.8, 0.9, "head", WHITE).ZIndex = 4
			end
			tile.Activated:Connect(function()
				-- Clicking rebuilds the tiles, so the pair of clicks is counted here and not on a tile.
				local key, now = `{t.id}:{t.tier}`, os.clock()
				if key == lastClick and now - lastAt < DOUBLE_CLICK and t.n > 0 and not isEquipped then
					self.PlayerDataService:Equip(t.id, t.tier):catch(warn)
				end
				lastClick, lastAt = key, now
				selId, selTier = t.id, t.tier
				rebuild()
			end)
			tile.Parent = grid
		end

		-- The card of the selected tile.
		local crest = Config.Crests[current.id]
		WindowKit.image(cardBody, crest.Icon or Config.Weapons[crest.Weapon].Icon, 0.5, 0.15, 0.27)
		WindowKit.label(cardBody, crest.Name, 0.04, 0.295, 0.92, 0.08, "head", WHITE)

		local tierColor = if current.tier == "Basic" then BASIC_BADGE else CrestEdge.TierColor[current.tier]
		local badge = WindowKit.box(cardBody, 0.3, 0.385, 0.4, 0.05, tierColor, 8, INK, 3)
		K.studs(badge, 0.55)
		WindowKit.label(badge, string.upper(current.tier), 0.05, 0.08, 0.9, 0.84, "head", WHITE)

		-- One box for each fact: what it is over its value.
		for i, line in details(crest, current.tier) do
			local head, value = string.match(line, "^(.-): (.*)$")
			local y = 0.455 + (i - 1) * 0.11
			local fact = WindowKit.box(cardBody, 0.04, y, 0.92, 0.1, theme.dark, 8, theme.line, 2)
			WindowKit.label(fact, head, 0.05, 0.08, 0.9, 0.34, "small", theme.soft).TextXAlignment =
				Enum.TextXAlignment.Left
			WindowKit.label(fact, value, 0.05, 0.44, 0.9, 0.48, "body", VALUE).TextXAlignment = Enum.TextXAlignment.Left
		end

		-- Equip, and under it the copies on the way to the next tier: a bar, then the Merge button when they are enough.
		local equippedNow = current.id == equipped and current.tier == equippedTier
		local nextTier = Crest.nextTier(current.tier, tiers)
		local equipY = if nextTier then 0.775 else 0.885
		local equip = WindowKit.button(
			cardBody,
			if equippedNow then "EQUIPPED" else "EQUIP",
			0.05,
			equipY,
			if hasSecond then 0.43 else 0.9,
			0.09,
			if equippedNow then "off" else "money"
		)
		if hasSecond then
			-- Beside EQUIP: put this one in the second slot, or take it out. The first crest cannot be in both.
			local inSecond = current.id == second and current.tier == secondTier
			local first = current.id == equipped
			local button = WindowKit.button(
				cardBody,
				if inSecond then "REMOVE 2" else "SLOT 2",
				0.52,
				equipY,
				0.43,
				0.09,
				if first then "off" else "main"
			)
			if not first then
				button.Activated:Connect(function()
					self.PlayerDataService:EquipSecond(if inSecond then "" else current.id, current.tier):catch(warn)
				end)
			end
		end
		if not equippedNow then
			equip.Activated:Connect(function()
				self.PlayerDataService:Equip(current.id, current.tier):catch(warn)
			end)
		end
		if nextTier then
			WindowKit.label(cardBody, `Merge into {nextTier}`, 0.05, 0.875, 0.9, 0.04, "small", theme.soft)
			if current.n >= tiers.MergeCost then
				local merge = WindowKit.button(cardBody, "MERGE", 0.05, 0.92, 0.9, 0.07, "money")
				merge.Activated:Connect(function()
					self.PlayerDataService:MergeCrest(current.id, current.tier):catch(warn)
				end)
			else
				WindowKit.bar(cardBody, 0.05, 0.925, 0.9, 0.06, theme.dark, current.n / tiers.MergeCost)
				WindowKit.label(cardBody, `{current.n} / {tiers.MergeCost}`, 0.05, 0.93, 0.9, 0.05, "head", WHITE).ZIndex =
					3
			end
		end
	end

	self.PlayerDataService.Copies:Observe(function(value: { [string]: { [string]: number } })
		copies = value
		rebuild()
	end)
	self.PlayerDataService.Equipped:Observe(function(id: string)
		equipped = id
		rebuild()
	end)
	self.PlayerDataService.EquippedTier:Observe(function(tier: string)
		equippedTier = tier
		rebuild()
	end)
	self.PlayerDataService.Equipped2:Observe(function(id: string)
		second = id
		rebuild()
	end)
	self.PlayerDataService.Equipped2Tier:Observe(function(tier: string)
		secondTier = tier
		rebuild()
	end)
	self.PurchaseService.Passes:Observe(function(value: { [string]: boolean })
		hasSecond = value.SecondCrest == true
		rebuild()
	end)

	K.tile(hud, "Crests", {
		slot = 1,
		caption = "Crests",
		icon = CREST_ICON,
		burst = BURST,
		color = palette.green,
		onClick = function()
			window.Toggle()
		end,
	})
	NearStall("Crests", window)
end

return CrestController
