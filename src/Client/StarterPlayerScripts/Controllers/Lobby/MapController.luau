local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local BannerWindow = require(ReplicatedStorage.Shared.BannerWindow)
local Config = require(ReplicatedStorage.Shared.Config)
local K = require(ReplicatedStorage.Shared.KitUI)
local MapUnlock = require(ReplicatedStorage.Shared.MapUnlock)

local PANEL = Color3.fromRGB(0, 31, 51) -- the same card and edge colours as the Backpack and Upgrades windows
local EDGE = Color3.fromRGB(11, 74, 110)
-- The two chips of a card (owner, 2026-12-15): enemy power is purple, the Gold multiplier is gold.
local PURPLE_CHIP =
	{ fill = Color3.fromRGB(52, 22, 92), edge = Color3.fromRGB(150, 90, 235), color = Color3.fromRGB(220, 190, 255) }
local GOLD_CHIP =
	{ fill = Color3.fromRGB(78, 56, 0), edge = Color3.fromRGB(232, 168, 24), color = Color3.fromRGB(255, 220, 100) }
local GOLD = Color3.fromRGB(255, 200, 0)
local DIM = Color3.fromRGB(127, 166, 194)
local LOCKED = Color3.fromRGB(127, 147, 163)
local BAD = Color3.fromRGB(255, 107, 126)
local WHITE = Color3.new(1, 1, 1)
local INK = Color3.fromRGB(26, 16, 32)

-- A painted stand-in for each map's picture, until a screenshot of the arena is uploaded (scripts/ASSETS.md).
local PREVIEW = {
	Forest = { sky = Color3.fromRGB(159, 214, 255), ground = Color3.fromRGB(79, 176, 67), art = "trees" },
	Farm = { sky = Color3.fromRGB(191, 230, 255), ground = Color3.fromRGB(217, 177, 58), art = "barn" },
	Ninja = { sky = Color3.fromRGB(255, 196, 150), ground = Color3.fromRGB(206, 176, 120), art = "pagoda" },
	Mage = { sky = Color3.fromRGB(34, 26, 74), ground = Color3.fromRGB(58, 52, 96), art = "tower" },
}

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

-- The picture of a card: the map's painted preview, or a grey block with a padlock when it is locked.
local function picture(card: Frame, id: string?)
	local look = id and PREVIEW[id]
	local box = round(card, if look then look.sky else Color3.fromRGB(70, 88, 104), UDim.new(0, 10), INK, 3)
	box.ClipsDescendants = true
	place(box, 0.02, 0.1, 0.29, 0.8)
	if look then
		local ground = round(box, look.ground, UDim.new(0, 0))
		place(ground, 0, 0.6, 1, 0.4)
		if look.art == "trees" then
			for _, t in { { 0.02, 0.34, 0.24 }, { 0.22, 0.24, 0.3 }, { 0.5, 0.32, 0.26 }, { 0.72, 0.22, 0.32 } } do
				local tree = round(box, Color3.fromRGB(47, 154, 62), UDim.new(0.5, 0))
				tree.SizeConstraint = Enum.SizeConstraint.RelativeYY
				place(tree, t[1], t[2], t[3], t[3])
			end
		elseif look.art == "pagoda" then
			local house = round(box, Color3.fromRGB(236, 226, 200), UDim.new(0, 2))
			place(house, 0.36, 0.44, 0.28, 0.3)
			local lower = round(box, Color3.fromRGB(34, 86, 92), UDim.new(0, 2))
			place(lower, 0.28, 0.34, 0.44, 0.12)
			local upper = round(box, Color3.fromRGB(34, 86, 92), UDim.new(0, 2))
			place(upper, 0.34, 0.24, 0.32, 0.11)
			local door = round(box, Color3.fromRGB(92, 60, 38), UDim.new(0, 2))
			place(door, 0.47, 0.56, 0.06, 0.18)
		elseif look.art == "tower" then
			local body = round(box, Color3.fromRGB(96, 90, 140), UDim.new(0, 2))
			place(body, 0.4, 0.3, 0.2, 0.46)
			local roof = round(box, Color3.fromRGB(130, 80, 200), UDim.new(0, 2))
			place(roof, 0.37, 0.18, 0.26, 0.13)
			local window = round(box, Color3.fromRGB(255, 214, 140), UDim.new(0, 2))
			place(window, 0.47, 0.4, 0.06, 0.1)
			local crystal = round(box, Color3.fromRGB(90, 215, 255), UDim.new(0, 2))
			place(crystal, 0.72, 0.5, 0.07, 0.2)
		else
			local barn = round(box, Color3.fromRGB(216, 64, 46), UDim.new(0, 2))
			place(barn, 0.35, 0.42, 0.3, 0.34)
			local roof = round(box, Color3.fromRGB(138, 42, 32), UDim.new(0, 2))
			place(roof, 0.31, 0.3, 0.38, 0.14)
			local door = round(box, Color3.fromRGB(244, 230, 200), UDim.new(0, 2))
			place(door, 0.45, 0.54, 0.1, 0.22)
		end
	end
	return box
end

-- A padlock drawn on a picture: a ring for the shackle behind a rounded body.
local function padlock(box: Frame)
	local shackle = round(box, Color3.new(), UDim.new(0.5, 0), Color3.fromRGB(201, 214, 224), 5)
	shackle.BackgroundTransparency = 1
	place(shackle, 0.42, 0.2, 0.16, 0.34)
	local body = round(box, Color3.fromRGB(201, 214, 224), UDim.new(0.2, 0), INK, 3)
	place(body, 0.38, 0.45, 0.24, 0.3)
end

-- The gold round tick on the picture of the selected map: two bars turned 45 degrees.
local function tick(box: Frame)
	local disc = round(box, GOLD, UDim.new(0.5, 0), INK, 3)
	disc.SizeConstraint = Enum.SizeConstraint.RelativeYY
	place(disc, 0.8, 0.06, 0.24, 0.24)
	-- the short arm and the long arm of the tick: { centre x, centre y, length, turn }
	for _, arm in { { 0.38, 0.58, 0.24, 45 }, { 0.58, 0.5, 0.5, -45 } } do
		local bar = round(disc, INK, UDim.new(0, 2))
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		place(bar, arm[1], arm[2], arm[3], 0.14)
		bar.Rotation = arm[4]
	end
end

local MAPS_ICON = "rbxassetid://107947215945244" -- the map picture in the title bar (scripts/ASSETS.md)
local SKULL = "rbxassetid://108132052655525" -- the enemy power chip's icon (scripts/ASSETS.md)

-- The enemy power chip (owner, 2026-12-15): the map's one Power number next to a skull, no words, "x1.0" is normal. It
-- says nothing of how it is spent (damage by all of it, Hp by less: Shared/Difficulty).
local function strength(map: any): string
	return `x{string.format("%.1f", map.Power)}`
end

-- The Maps window of the lobby (owner, 2026-12-15): it opens by itself when the player steps onto a party pad and becomes its
-- host (LobbyService.IsHost), closes when they step off, and a Select button picks the map the next run is played on and
-- closes it so the Start button shows. There is no Maps tile. One card per map with its picture and enemy strength; the
-- arena size is not shown (owner, 2026-12-15). The pick is a LocalPlayer attribute (Config.Lobby.MapAttribute) that LobbyController sends
-- with Play and Start; the server checks it. The client only shows state and sends intent: a map the server has not
-- unlocked for the player (PlayerDataService.Unlocked) is a locked card with its reason and no Select button.
local MapController = Owl.CreateController({
	Name = "MapController",
})

-- Quick Play (LobbyController): opens the window so the player picks a map, then calls onPick(mapId).
function MapController:Pick(onPick: (string) -> ())
	self._pick(onPick)
end

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function MapController:OwlStart()
	self.PlayerDataService = Owl.GetService("PlayerDataService")
	self.LobbyService = Owl.GetService("LobbyService")
	local unlocked: { [string]: boolean } = {} -- ids the server says the player may play, empty until it has sent them
	local plr = Players.LocalPlayer
	local wins = K.screen("MapWindows", 20)
	local window = BannerWindow(wins, "Maps", 0.82, 0.65, MAPS_ICON)
	local quick: ((string) -> ())? = nil -- set while Quick Play has the window open: what to do with the map picked
	local list = K.list(window.Body, 0, 14)
	list.ScrollBarImageColor3 = EDGE
	-- The cards are as tall as a part of their width, and the window grows while it opens, so the automatic canvas
	-- stays too short: the canvas follows the content instead (as in the Upgrades window).
	local layout = list:FindFirstChildOfClass("UIListLayout") :: UIListLayout
	local padding = list:FindFirstChildOfClass("UIPadding") :: UIPadding
	list.AutomaticCanvasSize = Enum.AutomaticSize.None
	local function fit()
		list.CanvasSize =
			UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + padding.PaddingTop.Offset + padding.PaddingBottom.Offset)
	end
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)
	fit()

	-- How many maps lie before this one in the chain of Unlock.After; the first map is 0.
	local function depth(id: string): number
		local n, row = 0, Config.Maps[id]
		while row.Unlock do
			n += 1
			row = Config.Maps[row.Unlock.After]
		end
		return n
	end

	plr:SetAttribute(Config.Lobby.MapAttribute, Config.Run.Map)

	-- One card: its picture, name, chips, a line under them and a button or tag on the right.
	local function card(order: number, id: string, o: any): Frame
		local selected = o.state == "selected"
		local f = round(
			list,
			if o.state == "soon" then Color3.fromRGB(0, 26, 43) else PANEL,
			UDim.new(0, 12),
			if selected then GOLD else EDGE,
			if selected then 4 else 2
		)
		f.Name = id
		f.LayoutOrder = order
		f.Size = UDim2.fromScale(0.95, 0.213)
		f.SizeConstraint = Enum.SizeConstraint.RelativeXX

		local box = picture(f, if o.state == "locked" or o.state == "soon" then nil else id)
		if o.state == "locked" or o.state == "soon" then
			padlock(box)
		end
		if selected then
			tick(box)
		end
		text(f, o.name, "head", if o.state == "soon" then LOCKED else WHITE, 0.34, 0.05, 0.4, 0.24)

		-- The chips side by side: { text, icon?, fill, edge, color }, with the picture on its left when it has one.
		local chipX = 0.34
		for _, chip in o.chips or {} do
			local w = 0.0115 * (utf8.len(chip.text) :: number) + 0.045 + (if chip.icon then 0.035 else 0)
			local pill = round(f, chip.fill, UDim.new(0.5, 0), chip.edge, 2)
			place(pill, chipX, 0.4, w, 0.24)
			chipX += w + 0.015
			local left = 0.07
			if chip.icon then
				local icon = K.icon(pill, chip.icon, UDim2.fromScale(0.8, 0.8))
				icon.SizeConstraint = Enum.SizeConstraint.RelativeYY
				icon.AnchorPoint = Vector2.new(0, 0.5)
				icon.Position = UDim2.fromScale(0.04, 0.5)
				left = 0.07 + 0.043 / w -- the picture is as wide as 80% of the chip is tall (a card is about 4.5 times wider than tall)
			end
			local label = K.label(pill, chip.text, UDim2.fromScale(0.93 - left, 0.7), "small", chip.color)
			label.AnchorPoint = Vector2.new(0, 0.5)
			label.Position = UDim2.fromScale(left, 0.5)
		end
		if o.line then
			text(f, o.line, "body", o.lineColor, 0.34, 0.79, 0.4, 0.14)
		end

		if o.action then
			-- Opened by Quick Play, every open map is a PLAY button: it picks the map and starts a run alone.
			local playNow = quick ~= nil
			local b = K.button(
				f,
				"Select",
				if playNow then "PLAY" else o.action,
				UDim2.fromScale(0.225, 0.4),
				if selected and not playNow then "off" else "money"
			)
			b.AnchorPoint = Vector2.new(0, 0.5)
			b.Position = UDim2.fromScale(0.755, 0.5)
			K.studs(b.Face, 0.55)
			if playNow or not selected then
				b.Activated:Connect(function()
					local start = quick
					plr:SetAttribute(Config.Lobby.MapAttribute, id)
					window.Set(false)
					if start then
						start(id)
					end
				end)
			end
		else
			local tag = round(f, Color3.fromRGB(14, 42, 61), UDim.new(0, 12), EDGE, 2)
			place(tag, 0.755, 0.3, 0.225, 0.3)
			local label = K.label(tag, "LOCKED", UDim2.fromScale(0.8, 0.5), "head", LOCKED)
			label.AnchorPoint = Vector2.new(0.5, 0.5)
			label.Position = UDim2.fromScale(0.5, 0.5)
		end
		return f
	end

	local function rebuild()
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local picked = plr:GetAttribute(Config.Lobby.MapAttribute)
		local ids = {}
		for id in Config.Maps do
			table.insert(ids, id)
		end
		table.sort(ids, function(a, b) -- a map comes after the one that unlocks it
			local depthA, depthB = depth(a), depth(b)
			return if depthA ~= depthB then depthA < depthB else a < b
		end)
		for i, id in ids do
			local map = Config.Maps[id]
			local chips = {
				{
					text = strength(map),
					icon = SKULL,
					fill = PURPLE_CHIP.fill,
					edge = PURPLE_CHIP.edge,
					color = PURPLE_CHIP.color,
				},
				{
					text = `x{string.format("%.1f", map.GoldMultiplier)}`,
					icon = Config.CoinFx.Icon,
					fill = GOLD_CHIP.fill,
					edge = GOLD_CHIP.edge,
					color = GOLD_CHIP.color,
				},
			}
			if unlocked[id] then
				local isPicked = id == picked
				card(i, id, {
					name = map.Name,
					chips = chips,
					state = if isPicked then "selected" else "open",
					action = if isPicked then "SELECTED" else "SELECT",
					line = if isPicked then "Next run is played here" else "Select to play here",
					lineColor = if isPicked then GOLD else DIM,
				})
			else
				card(i, id, {
					name = map.Name,
					chips = chips,
					state = "locked",
					line = `Locked: {MapUnlock.reason(id, Config.Maps) or ""}`,
					lineColor = BAD,
				})
			end
		end
		-- A placeholder: more maps come later, and they unlock one at a time (GAME_DESIGN.md, Maps).
		card(#ids + 1, "Soon", {
			name = "More maps soon",
			state = "soon",
			line = "New maps unlock one at a time",
			lineColor = BAD,
		})
	end
	rebuild()
	plr:GetAttributeChangedSignal(Config.Lobby.MapAttribute):Connect(rebuild)
	self.PlayerDataService.Unlocked:Observe(function(ids: { string })
		unlocked = {}
		for _, id in ids do
			unlocked[id] = true
		end
		if not unlocked[plr:GetAttribute(Config.Lobby.MapAttribute)] then
			plr:SetAttribute(Config.Lobby.MapAttribute, Config.Run.Map) -- never keep a locked pick; this also rebuilds
		end
		rebuild()
	end)

	-- A window that closes any way (X, a click outside, a pick) forgets Quick Play.
	wins:GetPropertyChangedSignal("Enabled"):Connect(function()
		if not wins.Enabled and quick then
			quick = nil
			rebuild()
		end
	end)
	self._pick = function(onPick: (string) -> ())
		quick = onPick
		rebuild()
		window.Set(true)
	end

	-- Only the host of a pad picks the map, it is the party's (GAME_DESIGN.md); the window follows the pad.
	self.LobbyService.IsHost:Observe(function(isHost: boolean)
		window.Set(isHost == true)
	end)
end

return MapController
