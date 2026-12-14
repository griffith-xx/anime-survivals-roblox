local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)

-- Placeholder look: the HUD screens are not designed yet (GAME_DESIGN.md).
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

	local back = Instance.new("Frame")
	back.AnchorPoint = Vector2.new(0.5, 1)
	back.Position = UDim2.new(0.5, 0, 1, -24)
	back.Size = UDim2.fromOffset(300, 22)
	back.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	back.Parent = gui

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(210, 50, 50)
	fill.BorderSizePixel = 0
	fill.Parent = back

	-- One XP bar for the whole party, across the bottom of the screen (GAME_DESIGN.md, HUD).
	local xpBack = Instance.new("Frame")
	xpBack.AnchorPoint = Vector2.new(0, 1)
	xpBack.Position = UDim2.fromScale(0, 1)
	xpBack.Size = UDim2.new(1, 0, 0, 18)
	xpBack.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	xpBack.Parent = gui

	local xpFill = Instance.new("Frame")
	xpFill.Size = UDim2.fromScale(0, 1)
	xpFill.BackgroundColor3 = Color3.fromRGB(80, 200, 255)
	xpFill.BorderSizePixel = 0
	xpFill.Parent = xpBack

	local levelLabel = Instance.new("TextLabel")
	levelLabel.Size = UDim2.fromScale(1, 1)
	levelLabel.BackgroundTransparency = 1
	levelLabel.TextColor3 = Color3.new(1, 1, 1)
	levelLabel.TextSize = 14
	levelLabel.Text = "Lv 1"
	levelLabel.Parent = xpBack

	-- Held weapons as one slot each and items as one line, straight from the server's loadout.
	local weaponRow = Instance.new("Frame")
	weaponRow.AnchorPoint = Vector2.new(0, 1)
	weaponRow.Position = UDim2.new(0, 16, 1, -24)
	weaponRow.Size = UDim2.fromOffset(320, 44)
	weaponRow.BackgroundTransparency = 1
	weaponRow.Parent = gui
	local rowLayout = Instance.new("UIListLayout")
	rowLayout.FillDirection = Enum.FillDirection.Horizontal
	rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
	rowLayout.Padding = UDim.new(0, 4)
	rowLayout.Parent = weaponRow

	-- Items sit in a smaller row above the weapons.
	local itemRow = weaponRow:Clone()
	itemRow.Position = UDim2.new(0, 16, 1, -72)
	itemRow.Size = UDim2.fromOffset(320, 32)
	itemRow.Parent = gui

	-- A weapon or item with an icon shows it with its level; one without shows its name.
	local function slotFor(row: Frame, defs, size: number, order: number, id: string, level: number)
		local def = defs[id]
		local slot = Instance.new("ImageLabel")
		slot.LayoutOrder = order
		slot.Size = UDim2.fromOffset(size, size)
		slot.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
		slot.Image = def.Icon or ""
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.TextColor3 = Color3.new(1, 1, 1)
		label.TextStrokeTransparency = 0
		label.TextSize = 12
		label.TextXAlignment = if def.Icon then Enum.TextXAlignment.Right else Enum.TextXAlignment.Center
		label.TextYAlignment = if def.Icon then Enum.TextYAlignment.Bottom else Enum.TextYAlignment.Center
		label.Text = if def.Icon then tostring(level) else `{def.Name}\n{level}`
		label.Parent = slot
		slot.Parent = row
	end

	-- The Properties are flat arrays: id, level, id, level, ...
	local function fillRow(row: Frame, defs, size: number, flat: { any })
		for _, child in row:GetChildren() do
			if child:IsA("ImageLabel") then
				child:Destroy()
			end
		end
		for k = 1, #flat, 2 do
			slotFor(row, defs, size, k, flat[k], flat[k + 1])
		end
	end

	local overlay = Instance.new("TextLabel")
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundColor3 = Color3.new(0, 0, 0)
	overlay.BackgroundTransparency = 0.4
	overlay.TextColor3 = Color3.new(1, 1, 1)
	overlay.TextSize = 48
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

	-- The Gold of this run, in the top right corner: the number, then the coin. Made after the end overlay, so it stays
	-- readable on the end screen.
	local gold = clock:Clone()
	gold.Name = "RunGold"
	gold.AnchorPoint = Vector2.new(1, 0)
	gold.Position = UDim2.new(1, -64, 0, 10) -- leaves room for the coin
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
	self.LoadoutService.Weapons:Observe(function(flat: { any })
		fillRow(weaponRow, Config.Weapons, 44, flat)
	end)
	self.LoadoutService.Items:Observe(function(flat: { any })
		fillRow(itemRow, Config.Items, 32, flat)
	end)
	self.RunDirectorService.State:Observe(function(state: string)
		overlay.Visible = state ~= "Running"
		if state == "Waiting" then
			overlay.Text = "Waiting for your party..."
		elseif state ~= "Running" then
			local title = if state == "Won" then "You win" else "Run over"
			task.spawn(function()
				for left = Config.Run.ReturnSeconds, 0, -1 do
					overlay.Text = `{title}\nBack to lobby in {left}`
					task.wait(1)
				end
			end)
		end
	end)
end

return HudController
