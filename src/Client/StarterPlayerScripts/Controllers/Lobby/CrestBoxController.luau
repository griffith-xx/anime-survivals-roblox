local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TextChatService = game:GetService("TextChatService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local BannerWindow = require(ReplicatedStorage.Shared.BannerWindow)
local Config = require(ReplicatedStorage.Shared.Config)
local CrestBox = require(ReplicatedStorage.Shared.CrestBox)
local CrestEdge = require(ReplicatedStorage.Shared.CrestEdge)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)
local Missions = require(ReplicatedStorage.Shared.Missions)

local BOX_ICON = "rbxassetid://119132290862457" -- TreasureChest_icon (scripts/ASSETS.md), until the owner gives a box icon
local BURST = "rbxassetid://138752564928244" -- the light rays turning behind the icon, the same as the Settings tile

local WHITE = Color3.new(1, 1, 1)
local DIM = Color3.fromRGB(150, 180, 200)
local VALUE = Color3.fromRGB(94, 224, 112) -- the green of the values on the Crests card
local TILE = Color3.fromRGB(0, 20, 34)
local CELL = 110 -- a result tile, in pixels
local GAP = 30
local STEP = 0.12 -- seconds between one tile dropping in and the next
local DROP = TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

-- The crest box of the lobby (docs/superpowers/specs/2026-12-18-crest-box-design.md): a tile under Crests opens a window
-- with the luck, the odds of each tier, the price and the buttons to open 1 or 10 boxes with Gold. What came up shows on
-- a black screen as a grid, already sorted by the server (tier first, then the latest added). The client only shows
-- state and sends intent: PlayerDataService decides the price, the luck, the roll and the copies.
local CrestBoxController = Owl.CreateController({
	Name = "CrestBoxController",
})

function CrestBoxController:OwlInit()
	self.PlayerDataService = Owl.GetService("PlayerDataService")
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
	return label
end

-- A tile of the result screen: the Crests window's look, with `xN` in the corner when more than one came up. The grid
-- owns the holder's place, so the tile inside can be moved: it starts hidden and drops in when its turn comes.
local function resultTile(parent: Instance, group: CrestBox.Group): (Frame, Frame)
	local crest = Config.Crests[group.Id]
	local holder = Instance.new("Frame")
	holder.Name = `{group.Id}:{group.Tier}`
	holder.BackgroundTransparency = 1
	local tile = Instance.new("Frame")
	tile.Size = UDim2.fromScale(1, 1)
	tile.Visible = false
	tile.BackgroundColor3 = TILE
	tile.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 3)
	corner.Parent = tile
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Thickness = 3
	CrestEdge.paint(edge, group.Tier)
	edge.Parent = tile
	CrestEdge.glow(tile, group.Tier, 3, 3)
	local icon = K.icon(tile, crest.Icon or Config.Weapons[crest.Weapon].Icon, UDim2.fromScale(0.72, 0.72))
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	if group.N > 1 then
		local count = K.label(tile, `x{group.N}`, UDim2.fromScale(0.56, 0.2), "small", WHITE)
		count.Position = UDim2.fromScale(0.4, 0.03)
		count.TextXAlignment = Enum.TextXAlignment.Right
	end
	tile.Parent = holder
	holder.Parent = parent
	return holder, tile
end

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function CrestBoxController:OwlStart()
	local palette = GameStyle.use()
	local hud = K.screen("CrestBoxHud", 5)
	local wins = K.screen("CrestBoxWindows", 20)
	local window = BannerWindow(wins, "Crest Box", 0.7, 0.7)
	local body = window.Body
	local order = Config.CrestTiers.Order
	local box = Config.CrestBox

	-- The result screen: black, a little see-through, a title, the grid and a "click anywhere" hint.
	local resultGui = K.screen("CrestBoxResult", 30)
	resultGui.Enabled = false
	local black = Instance.new("Frame")
	black.Size = UDim2.fromScale(1, 1)
	black.BackgroundColor3 = Color3.new(0, 0, 0)
	black.BackgroundTransparency = 0.1
	black.BorderSizePixel = 0
	black.Active = true -- a click does not reach what is under it
	black.Parent = resultGui
	local title = text(black, "NEW CRESTS", "title", WHITE, 0.2, 0.03, 0.6, 0.09)
	title.TextXAlignment = Enum.TextXAlignment.Center
	local opened = text(black, "", "head", WHITE, 0.2, 0.12, 0.6, 0.05)
	opened.TextXAlignment = Enum.TextXAlignment.Center
	local scroll = Instance.new("ScrollingFrame")
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.fromScale(0, 0)
	scroll.Position = UDim2.fromScale(0.08, 0.18)
	scroll.Size = UDim2.fromScale(0.84, 0.62)
	scroll.Parent = black
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(CELL, CELL)
	layout.CellPadding = UDim2.fromOffset(GAP, GAP)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = scroll
	local pad = Instance.new("UIPadding") -- room for the glow
	pad.PaddingTop = UDim.new(0, 20)
	pad.PaddingBottom = UDim.new(0, 20)
	pad.PaddingLeft = UDim.new(0, 20)
	pad.PaddingRight = UDim.new(0, 20)
	pad.Parent = scroll
	local hint = text(black, "Click anywhere to close", "head", WHITE, 0.2, 0.76, 0.6, 0.06)
	hint.TextXAlignment = Enum.TextXAlignment.Center

	local actions = Owl.Util.Action.CreateActionMap({
		Name = "CrestBox",
		Priority = Enum.ContextActionPriority.High.Value,
		CreateTouchButtons = false, -- the screen has its own button
		Actions = { Confirm = { Enum.KeyCode.Space, Enum.KeyCode.ButtonA } },
	})
	local function closeResult()
		resultGui.Enabled = false
		actions:Disable()
	end
	-- A click or tap anywhere closes it. Not the wheel, so the grid can still scroll.
	UserInputService.InputBegan:Connect(function(input: InputObject)
		if
			resultGui.Enabled
			and (
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			)
		then
			closeResult()
		end
	end)
	actions:Bind("Confirm", function(state: string)
		if state == "Begin" then
			closeResult()
		end
	end)
	-- The drop sound sits in SoundService, so the Settings SFX switch mutes it. A copy plays each time, because the next
	-- tile drops before the last sound has ended.
	local dropSound = Instance.new("Sound")
	dropSound.Name = "CrestDrop"
	dropSound.SoundId = Config.Sound.CrestDrop
	dropSound.Volume = Config.Sound.CrestDropVolume
	dropSound.Parent = SoundService
	local function playDrop()
		local copy = dropSound:Clone()
		copy.PlaybackSpeed = 1 + (math.random() * 2 - 1) * Config.Sound.CrestDropPitchSpread
		copy.Parent = SoundService
		copy:Play()
		Debris:AddItem(copy, 3)
	end
	local shown = 0 -- counts the results shown, so a drop-in that is still running stops when a new one comes
	local function showResult(groups: { CrestBox.Group }, count: number)
		opened.Text = if count == 1 then "Opened 1 box" else `Opened {count} boxes`
		for _, child in scroll:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		local tiles = {}
		for i, group in groups do
			local holder, tile = resultTile(scroll, group)
			holder.LayoutOrder = i
			tiles[i] = tile
		end
		scroll.CanvasPosition = Vector2.zero
		resultGui.Enabled = true
		actions:Enable()
		-- Drop the tiles in one after another, in the order the server sorted them (like the instant rolls of other games).
		shown += 1
		local mine = shown
		task.spawn(function()
			for _, tile in tiles do
				task.wait(STEP)
				if shown ~= mine or not resultGui.Enabled then
					return
				end
				tile.Position = UDim2.fromScale(0, -0.7)
				tile.Visible = true
				playDrop()
				TweenService:Create(tile, DROP, { Position = UDim2.fromScale(0, 0) }):Play()
			end
		end)
	end

	-- Chat command /boxdemo [1-50] [luck 0-100]: the result screen with a made-up roll, to judge its look and sound.
	-- Client only: nothing is charged, rolled by the server or given. Every crest can come up, locked or not, and luck
	-- is the number given as a percent (0 if none).
	local command = Instance.new("TextChatCommand")
	command.Name = "BoxDemo"
	command.PrimaryAlias = "/boxdemo"
	command.Triggered:Connect(function(_, line: string)
		local numbers = {}
		for word in string.gmatch(line, "%S+") do
			if tonumber(word) then
				table.insert(numbers, tonumber(word) :: number)
			end
		end
		local count = math.clamp(math.floor(numbers[1] or 10), 1, 50)
		local luckNow = math.clamp((numbers[2] or 0) / 100, 0, 1)
		local weapons = {}
		for id in Config.Weapons do
			table.insert(weapons, id)
		end
		local odds = CrestBox.odds(box.Odds, order, luckNow)
		local pool = CrestBox.pool(Config.Crests, weapons)
		showResult(CrestBox.group(CrestBox.rollMany(count, odds, order, pool, math.random), {}, order), count)
	end)
	command.Parent = TextChatService

	-- The window: luck, the odds of each tier, how many crests a tier picks from, the price and the two buttons.
	local luckLine = text(body, "", "head", VALUE, 0.1, 0.03, 0.8, 0.09)
	luckLine.TextXAlignment = Enum.TextXAlignment.Center
	local oddsLabels = {}
	for i, tier in order do
		local y = 0.15 + (i - 1) * 0.1
		local word = text(body, string.upper(tier), "head", CrestEdge.TierColor[tier], 0.2, y, 0.3, 0.08)
		word.TextXAlignment = Enum.TextXAlignment.Left
		local percent = text(body, "", "head", WHITE, 0.5, y, 0.3, 0.08)
		percent.TextXAlignment = Enum.TextXAlignment.Right
		oddsLabels[tier] = percent
	end
	local poolLine = text(body, "", "small", DIM, 0.05, 0.57, 0.9, 0.05)
	poolLine.TextXAlignment = Enum.TextXAlignment.Center

	local buttons = {}
	for i, count in box.Counts do
		local centre = 0.25 + (i - 1) * 0.5 -- the buttons side by side, each with its price under it
		local button = K.button(body, `Open{count}`, `OPEN x{count}`, UDim2.fromScale(0.4, 0.13), "money")
		button.AnchorPoint = Vector2.new(0.5, 0)
		button.Position = UDim2.fromScale(centre, 0.68)
		K.studs(button.Face, 0.55)
		local coin = Instance.new("ImageLabel")
		coin.AnchorPoint = Vector2.new(0, 0.5)
		coin.Position = UDim2.fromScale(centre - 0.12, 0.9)
		coin.Size = UDim2.fromScale(0.05, 0.05)
		coin.SizeConstraint = Enum.SizeConstraint.RelativeXX
		coin.BackgroundTransparency = 1
		coin.Image = Config.CoinFx.Icon
		coin.Parent = body
		local price =
			text(body, tostring(box.Price * count), "head", Config.CoinFx.Color, centre - 0.05, 0.87, 0.25, 0.07)
		price.TextXAlignment = Enum.TextXAlignment.Left
		table.insert(buttons, { count = count, button = button })
	end

	local luck, gold, done, waiting = 0, 0, {}, false
	local function redraw()
		luckLine.Text = `Luck +{math.floor(luck * 100 + 0.5)}%`
		local odds = CrestBox.odds(box.Odds, order, luck)
		for tier, label in oddsLabels do
			label.Text = string.format("%.2f%%", odds[tier])
		end
		local weapons = Missions.weapons(Config.Unlocked.Weapons, done, Config.Missions)
		poolLine.Text = `Each tier picks one of {#CrestBox.pool(Config.Crests, weapons)} crests at random`
		for _, entry in buttons do
			K.setKind(entry.button, if not waiting and gold >= box.Price * entry.count then "money" else "off")
		end
	end

	for _, entry in buttons do
		entry.button.Activated:Connect(function()
			if waiting or gold < box.Price * entry.count then
				return
			end
			waiting = true -- both buttons are off until the answer comes, so a second click cannot open another box
			redraw()
			self.PlayerDataService
				:OpenBox(entry.count)
				:andThen(function(groups: { CrestBox.Group }?)
					if groups then
						window.Toggle() -- the window closes behind the result screen
						showResult(groups, entry.count)
					else
						warn("[CrestBoxController] the server did not open a box")
					end
				end)
				:catch(warn)
				:finally(function()
					waiting = false
					redraw()
				end)
		end)
	end

	self.PlayerDataService.Luck:Observe(function(value: number)
		luck = value
		redraw()
	end)
	self.PlayerDataService.Gold:Observe(function(value: number)
		gold = value
		redraw()
	end)
	self.PlayerDataService.Missions:Observe(function(ids: { string })
		done = {}
		for _, id in ids do
			done[id] = true
		end
		redraw()
	end)

	K.tile(hud, "Box", {
		slot = 3,
		caption = "Box",
		icon = BOX_ICON,
		burst = BURST,
		color = palette.violet,
		onClick = function()
			window.Toggle()
		end,
	})
end

return CrestBoxController
