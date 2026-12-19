local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local BannerWindow = require(ReplicatedStorage.Shared.BannerWindow)
local Crest = require(ReplicatedStorage.Shared.Crest)
local Missions = require(ReplicatedStorage.Shared.Missions)
local Config = require(ReplicatedStorage.Shared.Config)
local CrestEdge = require(ReplicatedStorage.Shared.CrestEdge)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)

local CREST_ICON = "rbxassetid://100042301381031" -- the Crests tile (scripts/ASSETS.md)
local BURST = "rbxassetid://138752564928244" -- the light rays turning behind the icon, the same as the Settings tile

-- The crests window of the lobby (the look of the Backpack and Maps windows, owner, 2026-12-15): a tile under Settings opens
-- a grid with one tile for each crest and tier the player owns (and a dimmed Basic tile for a crest on sale), a glowing
-- edge in the colour of its tier and the number of copies in the corner (the grid look is the owner's reference,
-- 2026-12-18). The tile that is selected has a card at the side: the weapon the run starts with, the items held from the
-- start, the stat bonus at that tier, and the buttons to equip it, buy a copy or merge 100 copies into the next tier.
-- A crest whose weapon is not unlocked says which mission gives it. The client only shows state and sends intent: the
-- Properties of PlayerDataService decide what the grid says, and the server decides a purchase, an equip and a merge.
local CrestController = Owl.CreateController({
	Name = "CrestController",
})

function CrestController:OwlInit()
	self.PlayerDataService = Owl.GetService("PlayerDataService")
end

local PANEL = Color3.fromRGB(0, 31, 51) -- the same card, pill and edge colours as the Backpack, Upgrades and Maps windows
local EDGE = Color3.fromRGB(11, 74, 110)
local GOLD = Color3.fromRGB(255, 200, 0)
local DIM = Color3.fromRGB(150, 180, 200)
local LOCKED = Color3.fromRGB(127, 147, 163)
local BAD = Color3.fromRGB(255, 107, 126)
local WHITE = Color3.new(1, 1, 1)
local GREEN = Color3.fromRGB(46, 190, 80)
local VALUE = Color3.fromRGB(94, 224, 112) -- the text after the colon on the card
local INK = Color3.fromRGB(26, 16, 32)
local TILE = Color3.fromRGB(0, 20, 34)
local TILE_SELECTED = Color3.fromRGB(14, 56, 84)

local COLUMNS = 3
local DOUBLE_CLICK = 0.4 -- seconds between two clicks on a tile that equip it

-- A frame with rounded corners and, with `px`, an edge.
local function round(parent: Instance, color: Color3, radius: UDim, edge: Color3?, px: number?): Frame
	local f = Instance.new("Frame")
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius
	corner.Parent = f
	if edge then
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Color = edge
		stroke.Thickness = px or 2
		stroke.Parent = f
	end
	f.Parent = parent
	return f
end

local function place(f: GuiObject, x: number, y: number, w: number, h: number)
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
end

local function text(
	parent: Instance,
	value: string,
	role: string,
	color: Color3,
	x: number,
	y: number,
	w: number,
	h: number
)
	local label = K.label(parent, value, UDim2.fromScale(w, h), role, color)
	label.Position = UDim2.fromScale(x, y)
	label.TextXAlignment = Enum.TextXAlignment.Left
	return label
end

local function weaponName(id: string): string
	return Config.Weapons[id].Title or Config.Weapons[id].Name
end

-- What to do to unlock a weapon: its mission's line.
local function unlockText(weapon: string): string
	for _, mission in Config.Missions do
		if mission.Reward.Weapon == weapon then
			return Missions.describe(mission)
		end
	end
	return "Not available yet"
end

-- The crests the window shows, the cheapest first (a free one costs nothing): the ones for sale and the ones owned.
local function shownIds(copies: { [string]: any }): { string }
	local ids = {}
	for id, crest in Config.Crests do
		if crest.Price or copies[id] ~= nil then
			table.insert(ids, id)
		end
	end
	table.sort(ids, function(a, b)
		local x, y = Config.Crests[a].Price or 0, Config.Crests[b].Price or 0
		return if x == y then a < b else x < y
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
	local window = BannerWindow(wins, "Crests", 0.95, 0.74)
	local tiers = Config.CrestTiers

	-- Left: the grid of tiles, square cells in COLUMNS columns.
	local grid = Instance.new("ScrollingFrame")
	grid.Name = "Grid"
	grid.BackgroundTransparency = 1
	grid.BorderSizePixel = 0
	grid.ScrollBarThickness = 6
	grid.ScrollBarImageColor3 = EDGE
	place(grid, 0.02, 0.02, 0.6, 0.96)
	grid.Parent = window.Body
	local layout = Instance.new("UIGridLayout")
	local gap = 0.08
	local cell = (1 - gap * (COLUMNS - 1)) / COLUMNS
	layout.CellSize = UDim2.fromScale(cell, cell) -- made square by the constraint below
	layout.CellPadding = UDim2.new(gap, 0, 0, 34)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	local square = Instance.new("UIAspectRatioConstraint")
	square.Parent = layout
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 18)
	padding.PaddingBottom = UDim.new(0, 18)
	padding.PaddingLeft = UDim.new(0, 18)
	padding.PaddingRight = UDim.new(0, 24)
	padding.Parent = grid
	-- The tiles are a part of the width, and the window grows while it opens, so the automatic canvas stays too short:
	-- the canvas follows the content instead (as in the Upgrades window).
	local function fit()
		grid.CanvasSize =
			UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + padding.PaddingTop.Offset + padding.PaddingBottom.Offset)
	end
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)
	fit()

	-- Right: the card of the selected tile.
	local card = round(window.Body, PANEL, UDim.new(0, 3), EDGE, 2)
	place(card, 0.64, 0.02, 0.34, 0.96)
	local cardBody = Instance.new("Frame")
	cardBody.BackgroundTransparency = 1
	cardBody.Size = UDim2.fromScale(1, 1)
	cardBody.Parent = card

	local copies: { [string]: { [string]: number } } = {} -- crest id -> tier -> copies
	local equipped = ""
	local equippedTier = ""
	local gold = 0
	local done: { [string]: boolean } = {} -- finished missions
	local selId: string? = nil
	local lastClick, lastAt = "", 0 -- the tile clicked last and when: a second click on it soon after equips it
	local selTier: string? = nil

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
		local weapons = Missions.weapons(Config.Unlocked.Weapons, done, Config.Missions)

		-- One tile for each tier the player has copies of, and a Basic one for a crest that is on sale.
		local list = {}
		for _, id in shownIds(copies) do
			local mine = copies[id] or {}
			for i, tier in tiers.Order do
				local n = mine[tier] or 0
				if n > 0 or (i == 1 and Config.Crests[id].Price) then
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
			local isOwned = copies[t.id] ~= nil
			local locked = not isOwned and not Crest.available(crest, weapons)
			local isEquipped = t.id == equipped and t.tier == equippedTier
			local selected = t == current

			local tile = Instance.new("TextButton")
			tile.Name = `{t.id}:{t.tier}`
			tile.LayoutOrder = order
			tile.Text = ""
			tile.AutoButtonColor = false
			tile.BackgroundColor3 = if selected then TILE_SELECTED else TILE
			tile.BorderSizePixel = 0
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0, 3)
			corner.Parent = tile
			local edge = Instance.new("UIStroke")
			edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			edge.Thickness = if selected then 5 else 3
			edge.Transparency = if t.n == 0 then 0.5 else 0
			CrestEdge.paint(edge, t.tier)
			edge.Parent = tile
			if t.n > 0 then
				CrestEdge.glow(tile, t.tier, edge.Thickness, 3)
			end

			local icon = K.icon(tile, crest.Icon or Config.Weapons[crest.Weapon].Icon, UDim2.fromScale(0.72, 0.72))
			icon.AnchorPoint = Vector2.new(0.5, 0.5)
			icon.Position = UDim2.fromScale(0.5, 0.45)
			if t.n == 0 then
				icon.ImageTransparency = 0.6
			end
			if t.n > 0 then
				local count = K.label(tile, `x{t.n}`, UDim2.fromScale(0.56, 0.2), "small", WHITE)
				count.Position = UDim2.fromScale(0.4, 0.03)
				count.TextXAlignment = Enum.TextXAlignment.Right
			end
			if isEquipped then
				-- A green disc with a tick in the bottom right corner: the crest the player holds.
				local disc = round(tile, GREEN, UDim.new(0.5, 0), INK, 2)
				disc.AnchorPoint = Vector2.new(1, 1)
				disc.Position = UDim2.fromScale(0.94, 0.94)
				disc.Size = UDim2.fromScale(0.28, 0.28)
				disc.SizeConstraint = Enum.SizeConstraint.RelativeXX
				-- The tick is two bars, each { middle x, middle y, length, angle }, the first three as parts of the disc.
				for _, arm in { { 0.335, 0.6, 0.25, 43 }, { 0.585, 0.505, 0.5, -47 } } do
					local bar = round(disc, WHITE, UDim.new(0.5, 0))
					bar.AnchorPoint = Vector2.new(0.5, 0.5)
					bar.Position = UDim2.fromScale(arm[1], arm[2])
					bar.Size = UDim2.fromScale(arm[3], 0.14)
					bar.Rotation = arm[4]
				end
			elseif locked then
				local word = K.label(tile, "LOCKED", UDim2.fromScale(0.84, 0.18), "small", LOCKED)
				word.Position = UDim2.fromScale(0.08, 0.78)
			elseif t.n == 0 then
				local coin = Instance.new("ImageLabel")
				coin.BackgroundTransparency = 1
				coin.Image = Config.CoinFx.Icon
				coin.Position = UDim2.fromScale(0.1, 0.78)
				coin.Size = UDim2.fromScale(0.18, 0.18)
				coin.Parent = tile
				local price = K.label(tile, tostring(crest.Price), UDim2.fromScale(0.58, 0.18), "small", GOLD)
				price.Position = UDim2.fromScale(0.32, 0.78)
				price.TextXAlignment = Enum.TextXAlignment.Left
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
		local isOwned = copies[current.id] ~= nil
		local locked = not isOwned and not Crest.available(crest, weapons)
		local box = round(cardBody, TILE, UDim.new(0, 3), INK, 4)
		local boxEdge = box:FindFirstChildOfClass("UIStroke") :: UIStroke
		CrestEdge.paint(boxEdge, current.tier)
		boxEdge.Transparency = if current.n == 0 then 0.5 else 0
		if current.n > 0 then
			CrestEdge.glow(box, current.tier, 4, 3)
		end
		box.AnchorPoint = Vector2.new(0.5, 0)
		box.Position = UDim2.fromScale(0.5, 0.03)
		box.Size = UDim2.fromScale(0.5, 0.5)
		box.SizeConstraint = Enum.SizeConstraint.RelativeXX
		local picture = K.icon(box, crest.Icon or Config.Weapons[crest.Weapon].Icon, UDim2.fromScale(0.82, 0.82))
		picture.AnchorPoint = Vector2.new(0.5, 0.5)
		picture.Position = UDim2.fromScale(0.5, 0.5)
		if locked then
			picture.ImageTransparency = 0.6
		end
		if current.n > 0 then
			-- The number of copies in the top right corner, as on the tiles.
			local count = K.label(box, `x{current.n}`, UDim2.fromScale(0.56, 0.2), "small", WHITE)
			count.Position = UDim2.fromScale(0.4, 0.03)
			count.TextXAlignment = Enum.TextXAlignment.Right
		end
		local name = text(cardBody, crest.Name, "head", if locked then LOCKED else WHITE, 0.04, 0.31, 0.92, 0.065)
		name.TextXAlignment = Enum.TextXAlignment.Center
		local tierWord = text(
			cardBody,
			string.upper(current.tier),
			"small",
			CrestEdge.TierColor[current.tier],
			0.04,
			0.375,
			0.92,
			0.035
		)
		tierWord.TextXAlignment = Enum.TextXAlignment.Center
		local at = 0.42
		local lines = details(crest, current.tier)
		for _, line in lines do
			-- What comes after the colon is green; the label is rich text.
			local head, value = string.match(line, "^(.-: )(.*)$")
			if head then
				line = `{head}<font color="#{VALUE:ToHex()}">{value}</font>`
			end
			text(cardBody, line, "small", DIM, 0.06, at, 0.88, 0.036)
			at += 0.043
		end
		if locked then
			text(cardBody, `To unlock: {unlockText(crest.Weapon)}`, "small", BAD, 0.06, at, 0.88, 0.036)
		end

		-- The buttons stand at the bottom, the last one lowest.
		local buttons = {}
		if current.n > 0 then
			if current.id == equipped and current.tier == equippedTier then
				table.insert(buttons, { name = "Equipped", label = "EQUIPPED", kind = "off" })
			else
				table.insert(buttons, {
					name = "Equip",
					label = "EQUIP",
					kind = "money",
					click = function()
						self.PlayerDataService:Equip(current.id, current.tier):catch(warn)
					end,
				})
			end
		end
		if tiers.Order[1] == current.tier and crest.Price and Crest.available(crest, weapons) then
			table.insert(buttons, {
				name = "Buy",
				label = `{crest.Price} Gold`,
				kind = if gold >= crest.Price then "money" else "off",
				click = if gold >= crest.Price
					then function()
						self.PlayerDataService:BuyCrest(current.id):catch(warn)
					end
					else nil,
			})
		end
		if Crest.nextTier(current.tier, tiers) then
			local ready = current.n >= tiers.MergeCost
			table.insert(buttons, {
				name = "Merge",
				label = `MERGE {current.n} / {tiers.MergeCost}`,
				kind = if ready then "money" else "off",
				click = if ready
					then function()
						self.PlayerDataService:MergeCrest(current.id, current.tier):catch(warn)
					end
					else nil,
			})
		end
		for i, spec in buttons do
			local b = K.button(cardBody, spec.name, spec.label, UDim2.fromScale(0.84, 0.085), spec.kind)
			b.AnchorPoint = Vector2.new(0.5, 0)
			b.Position = UDim2.fromScale(0.5, 0.9 - (#buttons - i) * 0.1)
			K.studs(b.Face, 0.55)
			if spec.click then
				b.Activated:Connect(spec.click)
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
	self.PlayerDataService.Gold:Observe(function(value: number)
		gold = value
		rebuild()
	end)
	self.PlayerDataService.Missions:Observe(function(ids: { string })
		done = {}
		for _, id in ids do
			done[id] = true
		end
		rebuild()
	end)

	K.tile(hud, "Crests", {
		slot = 1,
		caption = "Crests",
		icon = CREST_ICON,
		burst = BURST,
		color = palette.violet,
		onClick = function()
			window.Toggle()
		end,
	})
end

return CrestController
