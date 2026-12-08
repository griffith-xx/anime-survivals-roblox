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

	-- Held weapons and items, one line each, straight from the server's loadout.
	local function heldLabel(offsetY: number): TextLabel
		local label = Instance.new("TextLabel")
		label.AnchorPoint = Vector2.new(0, 1)
		label.Position = UDim2.new(0, 16, 1, offsetY)
		label.Size = UDim2.fromOffset(320, 26)
		label.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
		label.TextColor3 = Color3.new(1, 1, 1)
		label.TextSize = 16
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Text = ""
		label.Parent = gui
		return label
	end
	local weaponLabel = heldLabel(-24)
	local itemLabel = heldLabel(-54)

	-- The Property is a flat array: id, level, id, level, ...
	local function describe(flat: { any }, defs: { [string]: { Name: string } }): string
		local parts = {}
		for k = 1, #flat, 2 do
			table.insert(parts, `{defs[flat[k]].Name} {flat[k + 1]}`)
		end
		return table.concat(parts, "   ")
	end

	local overlay = Instance.new("TextLabel")
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundColor3 = Color3.new(0, 0, 0)
	overlay.BackgroundTransparency = 0.4
	overlay.TextColor3 = Color3.new(1, 1, 1)
	overlay.TextSize = 48
	overlay.Visible = false
	overlay.Parent = gui

	self.PartyService.Hp:Observe(function(hp: number)
		fill.Size = UDim2.fromScale(math.clamp(hp / Config.Player.MaxHp, 0, 1), 1)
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
		weaponLabel.Text = describe(flat, Config.Weapons)
	end)
	self.LoadoutService.Items:Observe(function(flat: { any })
		itemLabel.Text = describe(flat, Config.Items)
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
