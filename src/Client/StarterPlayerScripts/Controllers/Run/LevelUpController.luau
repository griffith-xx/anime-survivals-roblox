local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)

-- Placeholder look: the level-up screen is not designed yet (GAME_DESIGN.md). Clickable buttons only;
-- number-key shortcuts through OwlAction can come later.
local LevelUpController = Owl.CreateController({
	Name = "LevelUpController",
})

function LevelUpController:OwlInit()
	self.LevelUpService = Owl.GetService("LevelUpService")
	self._deadline = 0
	self._buttons = {}
end

-- An item also says what one level of it does, e.g. "+15% damage dealt per level".
local function describe(offer): string
	local defs = if offer.kind == "weapon" then Config.Weapons else Config.Items
	local def = defs[offer.id]
	local tag = if offer.level == 1 then "NEW  " else ""
	local text = `{tag}{def.Name}  Lv {offer.level}`
	if offer.kind == "item" and def.Info then
		text ..= `\n<font size="14">{string.format("%+d%%", math.round(def.PerLevel * 100))} {def.Info} per level</font>`
	end
	return text
end

-- Built in OwlStart, not a player hook: hooks can run before OwlInit sets the proxies (MISTAKE.md 3).
function LevelUpController:OwlStart()
	local plr = Players.LocalPlayer
	-- Tell the server whether level-ups are to be picked for this player (the Auto level-up switch of Settings).
	local function sendAuto()
		self.LevelUpService:SetAuto(if plr:GetAttribute(Config.Pref.Auto) == true then 1 else 0):catch(warn)
	end
	sendAuto()
	plr:GetAttributeChangedSignal(Config.Pref.Auto):Connect(sendAuto)
	local gui = Instance.new("ScreenGui")
	gui.Name = "LevelUp"
	gui.ResetOnSpawn = false
	gui.Parent = plr:WaitForChild("PlayerGui")

	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(360, 270)
	panel.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
	panel.BackgroundTransparency = 0.15
	panel.Visible = false
	panel.Parent = gui

	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 8)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = panel

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, 36)
	title.BackgroundTransparency = 1
	title.TextColor3 = Color3.new(1, 1, 1)
	title.TextSize = 24
	title.Text = "Level up"
	title.Parent = panel

	local countdown = Instance.new("TextLabel")
	countdown.Size = UDim2.new(1, 0, 0, 24)
	countdown.BackgroundTransparency = 1
	countdown.TextColor3 = Color3.fromRGB(200, 200, 200)
	countdown.TextSize = 16
	countdown.LayoutOrder = 10
	countdown.Parent = panel

	local waiting = Instance.new("TextLabel")
	waiting.AnchorPoint = Vector2.new(0.5, 0)
	waiting.Position = UDim2.new(0.5, 0, 0, 56)
	waiting.Size = UDim2.fromOffset(360, 32)
	waiting.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
	waiting.BackgroundTransparency = 0.3
	waiting.TextColor3 = Color3.new(1, 1, 1)
	waiting.TextSize = 18
	waiting.Text = "Another player is choosing..."
	waiting.Visible = false
	waiting.Parent = gui

	self.LevelUpService.Offered:Connect(function(offers, seconds: number)
		for _, b in self._buttons do
			b:Destroy()
		end
		table.clear(self._buttons)
		for i, offer in offers do
			local b = Instance.new("TextButton")
			b.Size = UDim2.new(1, -24, 0, 52)
			b.LayoutOrder = i
			b.BackgroundColor3 = if offer.kind == "weapon"
				then Color3.fromRGB(70, 90, 160)
				else Color3.fromRGB(70, 140, 90)
			b.TextColor3 = Color3.new(1, 1, 1)
			b.TextSize = 20
			b.RichText = true
			b.Text = describe(offer)
			b.Parent = panel
			local def = (if offer.kind == "weapon" then Config.Weapons else Config.Items)[offer.id]
			if def.Icon then
				local icon = Instance.new("ImageLabel")
				icon.Position = UDim2.fromOffset(4, 4)
				icon.Size = UDim2.fromOffset(44, 44)
				icon.BackgroundTransparency = 1
				icon.Image = def.Icon
				icon.Parent = b
			end
			b.Activated:Connect(function()
				panel.Visible = false
				-- A refused call must not leave the chooser without a panel while everyone waits.
				self.LevelUpService:Choose(i):andThen(function(ok)
					if not ok and self._deadline > os.clock() then
						panel.Visible = true
					end
				end, function(err)
					warn(err)
					panel.Visible = true
				end)
			end)
			table.insert(self._buttons, b)
		end
		self._deadline = os.clock() + seconds
		panel.Visible = true
	end)

	self.LevelUpService.Choosing:Observe(function(userId: number)
		waiting.Visible = userId ~= 0 and userId ~= plr.UserId
		if userId == 0 then
			panel.Visible = false
		end
	end)

	Owl.Util.Scheduler:Every(0.2, function()
		if panel.Visible then
			countdown.Text = `{math.max(0, math.ceil(self._deadline - os.clock()))} s left, then a random pick`
		end
	end, { BudgetCost = 0.1 })
end

return LevelUpController
