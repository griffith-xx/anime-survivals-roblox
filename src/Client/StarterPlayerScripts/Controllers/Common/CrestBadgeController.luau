local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local CrestEdge = require(ReplicatedStorage.Shared.CrestEdge)

-- A small badge at the bottom left of the screen that says which crest the player holds, in the lobby and in a run: the
-- crest's icon in an edge of its tier (the same as in the Crests window), its name and its tier. Shows state only: the
-- crest is changed in the lobby's Crests window and the server decides it (PlayerDataService.Equipped, EquippedTier).
local CrestBadgeController = Owl.CreateController({
	Name = "CrestBadgeController",
})

local TILE = Color3.fromRGB(0, 20, 34)
local BOX = 56
local ABOVE_ITEMS = -206 -- in a run the weapon and item rows (HudController) are under it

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

	local root = Instance.new("Frame")
	root.AnchorPoint = Vector2.new(0, 1)
	root.Position = UDim2.new(0, 16, 1, if ReplicatedStorage:GetAttribute("Mode") == "Run" then ABOVE_ITEMS else -16)
	root.Size = UDim2.fromOffset(BOX + 10 + 150, BOX)
	root.BackgroundTransparency = 1
	root.Visible = false
	root.Parent = gui

	local box = Instance.new("Frame")
	box.Size = UDim2.fromOffset(BOX, BOX)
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

	-- The second crest (Second Crest pass): a smaller box to the right of the words, with no words of its own.
	local small = box:Clone()
	small.Name = "Second"
	small.Size = UDim2.fromOffset(BOX - 16, BOX - 16)
	small.Position = UDim2.fromOffset(BOX + 10 + 150, 8)
	small.Visible = false
	small.Parent = root
	local smallEdge = small:FindFirstChildOfClass("UIStroke") :: UIStroke
	local smallIcon = small:FindFirstChildOfClass("ImageLabel") :: ImageLabel

	local second, secondTier = "", ""
	local function drawSecond()
		local crest = Config.Crests[second]
		small.Visible = crest ~= nil and CrestEdge.TierColor[secondTier] ~= nil
		if small.Visible then
			smallIcon.Image = crest.Icon or Config.Weapons[crest.Weapon].Icon
			CrestEdge.paint(smallEdge, secondTier)
		end
	end

	local equipped, tier = "", ""
	local function draw()
		for _, child in box:GetChildren() do
			if child.Name == "Glow" then
				child:Destroy()
			end
		end
		local crest = Config.Crests[equipped]
		if not crest or not CrestEdge.TierColor[tier] then
			root.Visible = false -- the data has not loaded yet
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
	self.PlayerDataService.Equipped:Observe(function(id: string)
		equipped = id
		draw()
	end)
	self.PlayerDataService.EquippedTier:Observe(function(value: string)
		tier = value
		draw()
	end)
	self.PlayerDataService.Equipped2:Observe(function(id: string)
		second = id
		drawSecond()
	end)
	self.PlayerDataService.Equipped2Tier:Observe(function(value: string)
		secondTier = value
		drawSecond()
	end)
end

return CrestBadgeController
