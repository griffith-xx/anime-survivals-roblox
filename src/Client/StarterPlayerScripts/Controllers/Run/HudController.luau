local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)
local SlotFrame = require(ReplicatedStorage.Shared.SlotFrame)

-- The run's HUD (docs/UI_DESIGN.md).
local HudController = Owl.CreateController({
	Name = "HudController",
})

function HudController:OwlInit()
	self.PartyService = Owl.GetService("PartyService")
	self.RunDirectorService = Owl.GetService("RunDirectorService")
	self.XpService = Owl.GetService("XpService")
	self.LoadoutService = Owl.GetService("LoadoutService")
	self.LevelUpService = Owl.GetService("LevelUpService")
	self.RewardService = Owl.GetService("RewardService")
end

-- Built in OwlStart, not OwlOnLocalPlayerReady: that hook can fire before OwlInit has set the proxies.
function HudController:OwlStart()
	local plr = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ResetOnSpawn = false
	gui.Parent = plr:WaitForChild("PlayerGui")

	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	-- Level, HP and the party's XP in one block at the bottom middle: studded bars in a thick dark outline.
	GameStyle.use() -- K.studs draws nothing before the skin is chosen
	local INK, TRACK = Color3.fromRGB(12, 16, 28), Color3.fromRGB(0, 32, 47)
	local function block(parent: Instance, x: number, y: number, width: number, height: number): Frame
		local frame = Instance.new("Frame")
		frame.Position = UDim2.fromOffset(x, y)
		frame.Size = UDim2.fromOffset(width, height)
		frame.BackgroundColor3 = TRACK
		frame.BorderSizePixel = 0
		frame.Parent = parent
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 6)
		corner.Parent = frame
		local stroke = Instance.new("UIStroke")
		stroke.Color = INK
		stroke.Thickness = 3
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = frame
		return frame
	end
	local function paint(frame: Frame, top: Color3, bottom: Color3)
		frame.BackgroundColor3 = Color3.new(1, 1, 1)
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = 90
		gradient.Color = ColorSequence.new(top, bottom)
		gradient.Parent = frame
		K.studs(frame, 0.55)
	end
	local function fillOf(track: Frame, top: Color3, bottom: Color3): Frame
		local fill = Instance.new("Frame")
		fill.Size = UDim2.fromScale(1, 1)
		fill.BorderSizePixel = 0
		fill.Parent = track
		track:FindFirstChildOfClass("UICorner"):Clone().Parent = fill
		paint(fill, top, bottom)
		return fill
	end
	local function words(
		parent: Instance,
		value: string,
		x: number,
		y: number,
		width: number,
		height: number,
		size: number
	)
		local label = Instance.new("TextLabel")
		label.Position = UDim2.fromOffset(x, y)
		label.Size = UDim2.fromOffset(width, height)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextSize = size
		label.TextColor3 = Color3.new(1, 1, 1)
		label.Text = value
		label.ZIndex = 3
		label.Parent = parent
		local outline = Instance.new("UIStroke")
		outline.Color = INK
		outline.Thickness = 2
		outline.Parent = label
		return label
	end

	local status = Instance.new("Frame")
	status.Name = "Status"
	status.AnchorPoint = Vector2.new(0.5, 1)
	status.Position = UDim2.new(0.5, 0, 1, -12)
	status.Size = UDim2.fromOffset(332, 48)
	status.BackgroundTransparency = 1
	status.Parent = gui

	local levelBlock = block(status, 0, 0, 48, 48)
	paint(levelBlock, Color3.fromRGB(255, 214, 40), Color3.fromRGB(240, 140, 0))
	words(levelBlock, "LV", 0, 2, 48, 16, 13)
	local levelLabel = words(levelBlock, "1", 0, 17, 48, 28, 26)

	local hpTrack = block(status, 57, 0, 275, 26)
	local fill = fillOf(hpTrack, Color3.fromRGB(255, 95, 95), Color3.fromRGB(196, 30, 40))
	words(hpTrack, "HP", 6, 0, 28, 26, 15) -- no heart asset exists
	local hpLabel = words(hpTrack, "", 0, 0, 275, 26, 17)

	-- One XP bar for the whole party (GAME_DESIGN.md, HUD).
	local xpTrack = block(status, 57, 34, 275, 14)
	local xpFill = fillOf(xpTrack, Color3.fromRGB(127, 224, 255), Color3.fromRGB(31, 143, 203))
	xpFill.Size = UDim2.fromScale(0, 1)

	if not touch then -- a monitor has the room
		local larger = Instance.new("UIScale")
		larger.Scale = 1.25
		larger.Parent = status
	end

	-- Held weapons as one slot each and items as one line, straight from the server's loadout.
	local weaponRow = Instance.new("Frame")
	weaponRow.BackgroundTransparency = 1
	weaponRow.Parent = gui
	local rowLayout = Instance.new("UIListLayout")
	rowLayout.FillDirection = Enum.FillDirection.Horizontal
	rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
	local slotSize = if touch then 40 else 54
	local gap = if touch then 4 else 6 -- the frames have an outline
	rowLayout.Padding = UDim.new(0, gap)
	rowLayout.Parent = weaponRow

	-- Items sit in a row under the weapons, the same size. Both are at the top left, above the Settings and Exit tiles.
	local itemRow = weaponRow:Clone()
	itemRow.Parent = gui
	for i, row in { weaponRow, itemRow } do
		row.Position = UDim2.fromOffset(16, 6 + (i - 1) * (slotSize + gap))
		row.Size = UDim2.fromOffset(6 * slotSize + 5 * gap, slotSize) -- six slots and their gaps
	end

	-- The Properties are flat arrays: id, level, id, level, ...
	local function fillRow(row: Frame, size: number, flat: { any })
		for _, child in row:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		for k = 1, #flat, 2 do
			local slot = SlotFrame(flat[k], flat[k + 1], true)
			slot.LayoutOrder = k
			slot.Size = UDim2.fromOffset(size, size)
			slot.Parent = row
		end
	end

	-- The teammates' weapons and items take the place of Roblox's player list, top right.
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	local party = Instance.new("Frame")
	party.AnchorPoint = Vector2.new(1, 0)
	party.Size = UDim2.fromOffset(188, 0) -- six slots of 28 and their gaps
	party.AutomaticSize = Enum.AutomaticSize.Y
	party.BackgroundTransparency = 1
	party.Parent = gui
	local partyLayout = Instance.new("UIListLayout")
	partyLayout.SortOrder = Enum.SortOrder.LayoutOrder
	partyLayout.Padding = UDim.new(0, 4)
	partyLayout.Parent = party
	local partyScale = Instance.new("UIScale")
	partyScale.Parent = party
	-- A short screen (a phone) makes it smaller.
	party.Position = UDim2.new(1, -16, 0, 10)
	local function placeParty()
		partyScale.Scale = if gui.AbsoluteSize.Y < 700 then 0.9 else 1.25
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeParty)
	placeParty()

	local order = 0
	local function partyRow(flat: { any })
		if #flat == 0 then
			return
		end
		local row = weaponRow:Clone()
		row:ClearAllChildren()
		local layout = rowLayout:Clone()
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
		layout.Padding = UDim.new(0, 4)
		layout.Parent = row
		order += 1
		row.LayoutOrder = order
		row.AnchorPoint = Vector2.zero
		row.Size = UDim2.fromOffset(188, 28)
		fillRow(row, 28, flat)
		row.Parent = party
	end
	self.LoadoutService.Party:Observe(function(members: { any })
		for _, child in party:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		order = 0
		for _, member in members do
			if member.player and member.player ~= plr then
				order += 1
				local name = Instance.new("TextLabel")
				name.LayoutOrder = order
				name.Size = UDim2.fromOffset(188, 16)
				name.BackgroundTransparency = 1
				name.Font = Enum.Font.FredokaOne
				name.TextSize = 14
				name.TextColor3 = Color3.new(1, 1, 1)
				name.TextStrokeTransparency = 0
				name.TextXAlignment = Enum.TextXAlignment.Right
				name.Text = member.player.Name
				name.Parent = party
				partyRow(member.weapons)
				partyRow(member.items)
			end
		end
	end)

	local overlay = Instance.new("TextLabel")
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundColor3 = Color3.new(0, 0, 0)
	overlay.BackgroundTransparency = 0.4
	overlay.TextColor3 = Color3.new(1, 1, 1)
	overlay.TextSize = 48
	overlay.Text = "Waiting for your party..."
	overlay.Visible = false
	overlay.Parent = gui

	-- The run clock at the top middle of the screen (owner, 2026-12-12): minutes and seconds since the run began.
	local clock = Instance.new("TextLabel")
	clock.Name = "RunClock"
	clock.AnchorPoint = Vector2.new(0.5, 0)
	clock.Position = UDim2.new(0.5, 0, 0, 6)
	clock.Size = UDim2.fromOffset(100, 28)
	clock.BackgroundTransparency = 1
	clock.Font = Enum.Font.FredokaOne
	clock.TextSize = 24
	clock.TextColor3 = Color3.new(1, 1, 1)
	clock.TextStrokeTransparency = 0
	clock.Text = "00:00"
	clock.Parent = gui

	-- The Gold of this run, in the bottom right corner: the number, then the coin.
	local gold = clock:Clone()
	gold.Name = "RunGold"
	gold.AnchorPoint = Vector2.new(1, 1)
	gold.Position = UDim2.new(1, -64, 1, -12) -- leaves room for the coin
	gold.Size = UDim2.fromOffset(200, 44)
	gold.TextXAlignment = Enum.TextXAlignment.Right
	gold.TextSize = 38
	gold.TextColor3 = Config.CoinFx.Color
	gold.Text = "0"
	gold.Parent = gui
	local coin = Instance.new("ImageLabel")
	coin.AnchorPoint = Vector2.new(0, 0.5)
	coin.Position = UDim2.new(1, 8, 0.5, 0) -- right of the number
	coin.Size = UDim2.fromOffset(40, 40)
	coin.BackgroundTransparency = 1
	coin.Image = Config.CoinFx.Icon
	coin.Parent = gold
	if touch then
		local smaller = Instance.new("UIScale")
		smaller.Scale = 0.65
		smaller.Parent = gold
		gold.Position = UDim2.new(1, -46, 1, -12) -- the smaller coin needs less room
	end
	self.RewardService.Gold:Observe(function(value: number)
		gold.Text = tostring(value)
	end)

	-- The level-up screen's buttons are where the block is.
	self.LevelUpService.Choosing:Observe(function(userId: number)
		status.Visible = userId ~= plr.UserId
	end)
	self.RunDirectorService.Seconds:Observe(function(seconds: number)
		clock.Text = string.format("%02d:%02d", seconds // 60, seconds % 60)
	end)
	-- HP and max HP arrive on their own, in either order.
	local hp, maxHp = 0, Config.Player.MaxHp
	local function drawHp()
		fill.Size = UDim2.fromScale(math.clamp(hp / maxHp, 0, 1), 1)
		hpLabel.Text = `{math.ceil(hp)} / {math.ceil(maxHp)}`
	end
	self.PartyService.Hp:Observe(function(value: number)
		hp = value
		drawHp()
	end)
	self.PartyService.MaxHp:Observe(function(value: number)
		maxHp = value
		drawHp()
	end)
	self.XpService.Progress:Observe(function(progress: number)
		xpFill.Size = UDim2.fromScale(math.clamp(progress, 0, 1), 1)
	end)
	local levelSound = Instance.new("Sound")
	levelSound.SoundId = Config.Sound.LevelUp
	levelSound.Volume = Config.Sound.Volume
	levelSound.Parent = SoundService

	local shownLevel: number? -- nil until the first value, which is not a level-up
	self.XpService.Level:Observe(function(level: number)
		levelLabel.Text = tostring(level)
		if shownLevel and level > shownLevel then
			levelSound:Play()
		end
		shownLevel = level
	end)
	Owl.GetService("EnemyService").Warning:Connect(function(name: string)
		if name == "rush" then
			K.banner("SWARM!", "Get out of its path", 2)
		else
			K.banner("SURROUNDED!", "Break out", 2)
		end
	end)
	self.LoadoutService.Weapons:Observe(function(flat: { any })
		fillRow(weaponRow, slotSize, flat)
	end)
	self.LoadoutService.Items:Observe(function(flat: { any })
		fillRow(itemRow, slotSize, flat)
	end)
	self.RunDirectorService.State:Observe(function(state: string)
		overlay.Visible = state == "Waiting" -- the end of the run is RunSummaryController's
	end)
end

return HudController
