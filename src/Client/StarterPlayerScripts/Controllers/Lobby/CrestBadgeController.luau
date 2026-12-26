local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local CrestEdge = require(ReplicatedStorage.Shared.CrestEdge)

-- A small badge at the bottom left of the lobby screen for each crest the player holds: the crest's icon in an edge of
-- its tier (the same as in the Crests window), its name and its tier. On a touch screen the thumbstick is at the bottom
-- left, so the badges are the icons only, side by side at the top left. Shows state only: the crest is changed in the
-- Crests window and the server decides it (PlayerDataService.Equipped, EquippedTier).
local CrestBadgeController = Owl.CreateController({
	Name = "CrestBadgeController",
})

local TILE = Color3.fromRGB(0, 20, 34)
local BOX = 56
local TOUCH_BOX = 44

function CrestBadgeController:OwlInit()
	self.PlayerDataService = Owl.GetService("PlayerDataService")
end

local function label(parent: Instance, font: Enum.Font, size: number, y: number, height: number): TextLabel
	local l = Instance.new("TextLabel")
	l.Position = UDim2.fromOffset(BOX + 10, y)
	l.Size = UDim2.fromOffset(150, height)
	l.BackgroundTransparency = 1
	l.Font = font
	l.TextSize = size
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextStrokeTransparency = 0.3
	l.Parent = parent
	return l
end

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function CrestBadgeController:OwlStart()
	local gui = Instance.new("ScreenGui")
	gui.Name = "CrestBadge"
	gui.ResetOnSpawn = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	-- One badge: a box with the crest's icon, its name and tier beside it, `up` rows above the lowest one.
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local function badge(up: number, idProperty, tierProperty)
		local root = Instance.new("Frame")
		root.AnchorPoint = Vector2.new(0, 1)
		root.Position = UDim2.new(0, 16, 1, -16 - up * (BOX + 8))
		root.Size = UDim2.fromOffset(BOX + 10 + 150, BOX)
		root.BackgroundTransparency = 1
		root.Visible = false
		root.Parent = gui
		if touch then
			root.AnchorPoint = Vector2.zero
			root.Position = UDim2.fromOffset(16 + up * (TOUCH_BOX + 8), 6)
			root.Size = UDim2.fromOffset(TOUCH_BOX, TOUCH_BOX)
		end

		local box = Instance.new("Frame")
		box.Size = UDim2.fromOffset(BOX, BOX)
		if touch then
			box.Size = UDim2.fromScale(1, 1)
		end
		box.BackgroundColor3 = TILE
		box.BorderSizePixel = 0
		box.Parent = root
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 3)
		corner.Parent = box
		local edge = Instance.new("UIStroke")
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		edge.Thickness = 3
		edge.Parent = box

		local icon = Instance.new("ImageLabel")
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		icon.Size = UDim2.fromScale(1, 1)
		icon.BackgroundTransparency = 1
		icon.ScaleType = Enum.ScaleType.Fit
		icon.Parent = box

		local name = label(root, Enum.Font.FredokaOne, 20, 4, 26)
		name.TextColor3 = Color3.new(1, 1, 1)
		local tierWord = label(root, Enum.Font.FredokaOne, 16, 30, 22)
		name.Visible, tierWord.Visible = not touch, not touch

		local id, tier = "", ""
		local function draw()
			for _, child in box:GetChildren() do
				if child.Name == "Glow" then
					child:Destroy()
				end
			end
			local crest = Config.Crests[id]
			if not crest or not CrestEdge.TierColor[tier] then
				root.Visible = false -- none held here, or the data has not loaded yet
				return
			end
			icon.Image = crest.Icon or Config.Weapons[crest.Weapon].Icon
			CrestEdge.paint(edge, tier)
			CrestEdge.glow(box, tier, edge.Thickness, 3, 0.5)
			name.Text = crest.Name
			tierWord.Text = string.upper(tier)
			tierWord.TextColor3 = CrestEdge.TierColor[tier]
			root.Visible = true
		end
		idProperty:Observe(function(value: string)
			id = value
			draw()
		end)
		tierProperty:Observe(function(value: string)
			tier = value
			draw()
		end)
	end

	-- The second shows with the Double Crest pass, as big as the first: neither is the main one.
	badge(0, self.PlayerDataService.Equipped, self.PlayerDataService.EquippedTier)
	badge(1, self.PlayerDataService.Equipped2, self.PlayerDataService.Equipped2Tier)
end

return CrestBadgeController
