local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)
local Missions = require(ReplicatedStorage.Shared.Missions)

local TILE_ICON = "rbxassetid://76645124774370" -- the Unlocks tile (scripts/ASSETS.md)
local BURST = "rbxassetid://138752564928244" -- the light rays turning behind the icon, the same as the other tiles

local SLATE = Color3.fromRGB(74, 79, 116)
local WELL = Color3.fromRGB(34, 34, 58)
local GOLD = Color3.fromRGB(232, 190, 84)
local FONT = Font.fromEnum(Enum.Font.Code)

-- A line of white text with a dark edge, shrinking to fit up to `max`.
local function text(parent: Instance, value: string, max: number): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.FontFace = FONT
	label.Text = value
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.TextScaled = true
	label.TextWrapped = true
	label.ZIndex = 13
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = max
	limit.Parent = label
	label.Parent = parent
	return label
end

-- A square with a gold edge, `size` pixels, its middle `x` from the left (scale, offset) of a row.
local function square(parent: Instance, x: UDim, size: number): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.new(x, UDim.new(0.5, 0))
	f.Size = UDim2.fromOffset(size, size)
	f.BackgroundColor3 = WELL
	f.BorderSizePixel = 0
	f.ZIndex = 13
	local stroke = Instance.new("UIStroke")
	stroke.Color = GOLD
	stroke.Thickness = 3
	stroke.Parent = f
	f.Parent = parent
	return f
end

-- The Unlocks window of the lobby, a checklist: how many are done, then per mission a box, what to do and the icon of
-- what it gives (owner, 2026-12-14). The client only shows what the server says is finished (PlayerDataService.Missions).
local UnlockController = Owl.CreateController({
	Name = "UnlockController",
})

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function UnlockController:OwlStart()
	self.PlayerDataService = Owl.GetService("PlayerDataService")
	local palette = GameStyle.use()
	local hud = K.screen("UnlockHud", 5)
	local wins = K.screen("UnlockWindows", 20)
	local window = K.window(wins, "Unlocks", "Unlocks", 0.7, 1.05, { color = palette.red })

	local panel = Instance.new("Frame")
	panel.Size = UDim2.fromScale(1, 1)
	panel.BackgroundColor3 = SLATE
	panel.BorderSizePixel = 0
	panel.ZIndex = 11
	panel.Parent = window.Body
	local count = text(panel, "", 34)
	count.Position = UDim2.fromScale(0.04, 0.03)
	count.Size = UDim2.fromScale(0.92, 0.12)
	local list = K.list(panel, 0.18, 12)

	local ids = {}
	for id in Config.Missions do
		table.insert(ids, id)
	end
	table.sort(ids)

	local done: { [string]: boolean } = {}
	local locked: { [string]: boolean } = {}

	local function rebuild()
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local finished = 0
		for i, id in ids do
			local mission = Config.Missions[id]

			local row = Instance.new("Frame")
			row.Name = id
			row.LayoutOrder = i
			row.Size = UDim2.new(1, -8, 0, 60)
			row.BackgroundTransparency = 1
			row.ZIndex = 12
			row.Parent = list

			local box = square(row, UDim.new(0, 28), 34)
			if done[id] then
				finished += 1
				local tick = text(box, "✓", 34)
				tick.Size = UDim2.fromScale(1, 1)
				tick.TextColor3 = GOLD
			end

			-- A locked mission says nothing about itself (owner, 2026-12-14).
			local what = text(row, if locked[id] then "????" else `{Missions.describe(mission)}.`, 24)
			what.Position = UDim2.fromOffset(58, 0)
			what.Size = UDim2.new(1, -130, 1, 0)
			what.TextXAlignment = Enum.TextXAlignment.Left

			local prize = square(row, UDim.new(1, -34), 52)
			if locked[id] then
				text(prize, "?", 34).Size = UDim2.fromScale(1, 1)
			else
				local reward = K.icon(prize, Config.Weapons[mission.Reward.Weapon].Icon, UDim2.fromScale(1, 1))
				reward.ZIndex = 14
			end
		end
		count.Text = `Unlocked: {finished} of {#ids}`
	end
	local function set(values: { string }): { [string]: boolean }
		local out = {}
		for _, id in values do
			out[id] = true
		end
		return out
	end
	rebuild()
	self.PlayerDataService.Missions:Observe(function(values: { string })
		done = set(values)
		rebuild()
	end)
	self.PlayerDataService.LockedMissions:Observe(function(values: { string })
		locked = set(values)
		rebuild()
	end)

	local tile = K.tile(hud, "Unlocks", {
		slot = 2,
		caption = "Unlocks",
		icon = TILE_ICON,
		burst = BURST,
		color = palette.red,
		onClick = function()
			window.Toggle()
		end,
	})
	-- On the right edge under Upgrades: a fourth tile on the left covers the movement thumbstick of a phone.
	tile.AnchorPoint = Vector2.new(1, 0.5)
	tile.Position = UDim2.new(1, -14, tile.Position.Y.Scale, 0)
end

return UnlockController
