local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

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

	-- One XP bar for the whole party, at the top (GAME_DESIGN.md, HUD).
	local xpBack = Instance.new("Frame")
	xpBack.AnchorPoint = Vector2.new(0.5, 0)
	xpBack.Position = UDim2.new(0.5, 0, 0, 12)
	xpBack.Size = UDim2.fromOffset(400, 18)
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

	-- shortcut: one weapon, read from Config. M4 replaces this with the weapons the player holds.
	local weaponLabel = Instance.new("TextLabel")
	weaponLabel.AnchorPoint = Vector2.new(0, 1)
	weaponLabel.Position = UDim2.new(0, 16, 1, -24)
	weaponLabel.Size = UDim2.fromOffset(100, 28)
	weaponLabel.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	weaponLabel.TextColor3 = Color3.new(1, 1, 1)
	weaponLabel.TextSize = 16
	weaponLabel.Text = Config.Weapon.Bolt.Name
	weaponLabel.Parent = gui

	local overlay = Instance.new("TextLabel")
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundColor3 = Color3.new(0, 0, 0)
	overlay.BackgroundTransparency = 0.4
	overlay.TextColor3 = Color3.new(1, 1, 1)
	overlay.TextSize = 48
	overlay.Text = "Run over"
	overlay.Visible = false
	overlay.Parent = gui

	self.PartyService.Hp:Observe(function(hp: number)
		fill.Size = UDim2.fromScale(math.clamp(hp / Config.Player.MaxHp, 0, 1), 1)
	end)
	self.XpService.Progress:Observe(function(progress: number)
		xpFill.Size = UDim2.fromScale(math.clamp(progress, 0, 1), 1)
	end)
	self.XpService.Level:Observe(function(level: number)
		levelLabel.Text = `Lv {level}`
	end)
	self.RunDirectorService.State:Observe(function(state: string)
		overlay.Visible = state == "Ended"
	end)
end

return HudController
