local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local StarterGui = game:GetService("StarterGui")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local K = require(ReplicatedStorage.Shared.KitUI)
local SlotFrame = require(ReplicatedStorage.Shared.SlotFrame)

-- The HP and XP bars were redrawn on 2026-12-15; the rest of the HUD is still a placeholder look (GAME_DESIGN.md).
local HudController = Owl.CreateController({
	Name = "HudController",
})

function HudController:OwlInit()
	self.PartyService = Owl.GetService("PartyService")
	self.RunDirectorService = Owl.GetService("RunDirectorService")
	self.XpService = Owl.GetService("XpService")
	self.LoadoutService = Owl.GetService("LoadoutService")
	self.RewardService = Owl.GetService("RewardService")
end

-- Built in OwlStart, not OwlOnLocalPlayerReady: that hook can fire before OwlInit has set the proxies.
function HudController:OwlStart()
	local plr = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ResetOnSpawn = false
	gui.Parent = plr:WaitForChild("PlayerGui")

	-- The bars use the lobby windows' navy and edge (owner, 2026-12-15).
	local TRACK, EDGE, GOLD = Color3.fromRGB(0, 32, 47), Color3.fromRGB(11, 74, 110), Color3.fromRGB(255, 200, 0)
	local function round(object: GuiObject, radius: UDim)
		local corner = Instance.new("UICorner")
		corner.CornerRadius = radius
		corner.Parent = object
	end
	local function edge(object: GuiObject, thickness: number)
		local stroke = Instance.new("UIStroke")
		stroke.Color = EDGE
		stroke.Thickness = thickness
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = object
	end
	-- A fill that goes light to dark from top to bottom, with a thin light stripe near the top.
	local function fillBar(parent: GuiObject, top: Color3, mid: Color3, bottom: Color3): Frame
		local bar = Instance.new("Frame")
		bar.Size = UDim2.fromScale(1, 1)
		bar.BackgroundColor3 = Color3.new(1, 1, 1)
		bar.BorderSizePixel = 0
		bar.Parent = parent
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = 90
		gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, top),
			ColorSequenceKeypoint.new(0.45, mid),
			ColorSequenceKeypoint.new(1, bottom),
		})
		gradient.Parent = bar
		local shine = Instance.new("Frame")
		shine.Position = UDim2.fromOffset(6, 3)
		shine.Size = UDim2.new(1, -12, 0, 4)
		shine.BackgroundColor3 = Color3.new(1, 1, 1)
		shine.BackgroundTransparency = 0.65
		shine.BorderSizePixel = 0
		shine.Parent = bar
		round(shine, UDim.new(0, 2))
		return bar
	end

	local back = Instance.new("Frame")
	back.AnchorPoint = Vector2.new(0.5, 1)
	back.Position = UDim2.new(0.5, 0, 1, -44)
	back.Size = UDim2.fromOffset(320, 26)
	back.BackgroundColor3 = TRACK
	back.ClipsDescendants = true
	back.Parent = gui
	round(back, UDim.new(0.5, 0))
	edge(back, 2)

	local fill = fillBar(back, Color3.fromRGB(255, 107, 107), Color3.fromRGB(224, 58, 58), Color3.fromRGB(176, 34, 34))

	local hpLabel = Instance.new("TextLabel")
	hpLabel.Size = UDim2.fromScale(1, 1)
	hpLabel.BackgroundTransparency = 1
	hpLabel.Font = Enum.Font.FredokaOne
	hpLabel.TextSize = 16
	hpLabel.TextColor3 = Color3.new(1, 1, 1)
	hpLabel.TextStrokeTransparency = 0.3
	hpLabel.ZIndex = 3
	hpLabel.Parent = back

	-- No heart asset exists, so the badge on the left says HP.
	local badge = Instance.new("TextLabel")
	badge.AnchorPoint = Vector2.new(0.5, 1)
	badge.Position = UDim2.new(0.5, -176, 1, -40)
	badge.Size = UDim2.fromOffset(34, 34)
	badge.BackgroundColor3 = Color3.fromRGB(224, 58, 58)
	badge.Font = Enum.Font.FredokaOne
	badge.Text = "HP"
	badge.TextSize = 15
	badge.TextColor3 = Color3.new(1, 1, 1)
	badge.TextStrokeTransparency = 0.3
	badge.ZIndex = 4
	badge.Parent = gui
	round(badge, UDim.new(0.5, 0))
	edge(badge, 2)

	-- One XP bar for the whole party, across the bottom of the screen (GAME_DESIGN.md, HUD).
	local xpBack = Instance.new("Frame")
	xpBack.AnchorPoint = Vector2.new(0, 1)
	xpBack.Position = UDim2.fromScale(0, 1)
	xpBack.Size = UDim2.new(1, 0, 0, 26)
	xpBack.BackgroundColor3 = TRACK
	xpBack.ClipsDescendants = true
	xpBack.Parent = gui
	edge(xpBack, 2)

	local xpFill =
		fillBar(xpBack, Color3.fromRGB(127, 224, 255), Color3.fromRGB(55, 182, 240), Color3.fromRGB(31, 143, 203))
	xpFill.Size = UDim2.fromScale(0, 1)

	-- The level is a gold pill on the left of the XP bar.
	local levelPill = Instance.new("Frame")
	levelPill.AnchorPoint = Vector2.new(0, 1)
	levelPill.Position = UDim2.new(0, 12, 1, -4)
	levelPill.Size = UDim2.fromOffset(66, 30)
	levelPill.BackgroundColor3 = GOLD
	levelPill.ZIndex = 4
	levelPill.Parent = gui
	round(levelPill, UDim.new(0.5, 0))
	edge(levelPill, 2)

	local levelLabel = Instance.new("TextLabel")
	levelLabel.Size = UDim2.fromScale(1, 1)
	levelLabel.BackgroundTransparency = 1
	levelLabel.Font = Enum.Font.FredokaOne
	levelLabel.TextColor3 = Color3.fromRGB(59, 42, 0)
	levelLabel.TextSize = 18
	levelLabel.Text = "Lv 1"
	levelLabel.ZIndex = 5
	levelLabel.Parent = levelPill

	-- Held weapons as one slot each and items as one line, straight from the server's loadout.
	local weaponRow = Instance.new("Frame")
	weaponRow.AnchorPoint = Vector2.new(0, 1)
	weaponRow.Position = UDim2.new(0, 16, 1, -80) -- above the HP badge (top at -74), so a narrow screen does not overlap them
	weaponRow.Size = UDim2.fromOffset(360, 54)
	weaponRow.BackgroundTransparency = 1
	weaponRow.Parent = gui
	local rowLayout = Instance.new("UIListLayout")
	rowLayout.FillDirection = Enum.FillDirection.Horizontal
	rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
	rowLayout.Padding = UDim.new(0, 6) -- the frames have an outline
	rowLayout.Parent = weaponRow

	-- Items sit in a row above the weapons, the same size (owner, 2026-12-14).
	local itemRow = weaponRow:Clone()
	itemRow.Position = UDim2.new(0, 16, 1, -140)
	itemRow.Parent = gui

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
	-- A short screen (a phone) makes it smaller and moves it left of the Stats button (StatsController).
	local function placeParty()
		local height = gui.AbsoluteSize.Y
		local short = height < 700
		partyScale.Scale = if short then 0.9 else 1.25
		party.Position = UDim2.new(1, if short then -(height * 0.11 + 28) else -16, 0, 10)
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
	clock.Position = UDim2.new(0.5, 0, 0, 10)
	clock.Size = UDim2.fromOffset(140, 40)
	clock.BackgroundTransparency = 1
	clock.Font = Enum.Font.FredokaOne
	clock.TextSize = 34
	clock.TextColor3 = Color3.new(1, 1, 1)
	clock.TextStrokeTransparency = 0
	clock.Text = "00:00"
	clock.Parent = gui

	-- The Gold of this run, in the bottom right corner above the XP bar: the number, then the coin.
	local gold = clock:Clone()
	gold.Name = "RunGold"
	gold.AnchorPoint = Vector2.new(1, 1)
	gold.Position = UDim2.new(1, -64, 1, -34) -- leaves room for the coin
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
	self.RewardService.Gold:Observe(function(value: number)
		gold.Text = tostring(value)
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
		levelLabel.Text = `Lv {level}`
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
		fillRow(weaponRow, 54, flat)
	end)
	self.LoadoutService.Items:Observe(function(flat: { any })
		fillRow(itemRow, 54, flat)
	end)
	self.RunDirectorService.State:Observe(function(state: string)
		overlay.Visible = state == "Waiting" -- the end of the run is RunSummaryController's
	end)
end

return HudController
