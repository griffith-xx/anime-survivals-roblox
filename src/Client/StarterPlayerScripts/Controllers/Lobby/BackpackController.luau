local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)
local Missions = require(ReplicatedStorage.Shared.Missions)
local SlotFrame = require(ReplicatedStorage.Shared.SlotFrame)

local TILE_ICON = "rbxassetid://87666993815558" -- the Backpack tile (scripts/ASSETS.md)
local BURST = "rbxassetid://138752564928244" -- the light rays turning behind the icon, the same as the other tiles

local SLATE = Color3.fromRGB(74, 79, 116)
local CARD = Color3.fromRGB(28, 30, 54) -- the level-up cards' colour
local INK = Color3.fromRGB(8, 8, 18)
local WHITE = Color3.new(1, 1, 1)

local function label(parent: Instance, value: string, y: number, height: number, role: string): TextLabel
	local out = K.label(parent, value, UDim2.fromScale(0.9, height), role, WHITE)
	out.Position = UDim2.fromScale(0.05, y)
	out.TextWrapped = true
	out.ZIndex = 14
	return out
end

-- The Backpack window of the lobby (owner, 2026-12-15): every weapon this player has unlocked and every item, which
-- is what a level-up can offer them. Pointing at one (a tap on a phone) shows its card. How to unlock a weapon is in
-- the Unlocks window, not here.
local BackpackController = Owl.CreateController({
	Name = "BackpackController",
})

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function BackpackController:OwlStart()
	self.PlayerDataService = Owl.GetService("PlayerDataService")
	local palette = GameStyle.use()
	local hud = K.screen("BackpackHud", 5)
	local wins = K.screen("BackpackWindows", 20)
	local window = K.window(wins, "Backpack", "BACKPACK", 0.65, 1.6, { color = palette.blue })

	local panel = Instance.new("Frame")
	panel.Size = UDim2.fromScale(1, 1)
	panel.BackgroundColor3 = SLATE
	panel.BorderSizePixel = 0
	panel.ZIndex = 11
	panel.Parent = window.Body

	local card = Instance.new("Frame")
	card.Position = UDim2.fromScale(0.66, 0.04)
	card.Size = UDim2.fromScale(0.32, 0.92)
	card.BackgroundColor3 = CARD
	card.BorderSizePixel = 0
	card.ZIndex = 13
	card.Visible = false
	card.Parent = panel
	local edge = Instance.new("UIStroke")
	edge.Color = INK
	edge.Thickness = 4
	edge.Parent = card

	local kind = label(card, "", 0.03, 0.08, "body")
	local art = Instance.new("ImageLabel")
	art.AnchorPoint = Vector2.new(0.5, 0)
	art.Position = UDim2.fromScale(0.5, 0.13)
	art.Size = UDim2.fromScale(0.8, 0.34)
	art.BackgroundTransparency = 1
	art.ScaleType = Enum.ScaleType.Fit
	art.ZIndex = 14
	art.Parent = card
	local name = label(card, "", 0.49, 0.11, "head")
	local body = label(card, "", 0.63, 0.34, "body")
	body.TextYAlignment = Enum.TextYAlignment.Top

	local shown: string? = nil
	local function show(id: string?)
		shown = id
		card.Visible = id ~= nil
		if not id then
			return
		end
		local weapon = Config.Weapons[id]
		local def = weapon or Config.Items[id]
		kind.Text = if weapon then "Weapon" else "Item"
		kind.TextColor3 = if weapon then palette.blue else palette.green
		art.Image = def.Icon or ""
		name.Text = def.Title or def.Name
		body.Text = if weapon
			then def.Description or ""
			else `{def.Description}\n{string.format("%+d%%", math.round(def.PerLevel * 100))} {def.Info} per level`
	end

	-- A heading and a grid of square slots under it.
	local function section(title: string, y: number): Frame
		local heading = K.label(panel, title, UDim2.fromScale(0.6, 0.08), "head", WHITE)
		heading.Position = UDim2.fromScale(0.03, y)
		heading.TextXAlignment = Enum.TextXAlignment.Left
		heading.ZIndex = 12

		local grid = Instance.new("Frame")
		grid.Position = UDim2.fromScale(0.03, y + 0.1)
		grid.Size = UDim2.fromScale(0.6, 0.37)
		grid.BackgroundTransparency = 1
		grid.ZIndex = 12
		grid.Parent = panel
		local layout = Instance.new("UIGridLayout")
		-- Made square by the constraint below; the height leaves room for two rows.
		layout.CellSize = UDim2.fromScale(0.17, 0.47)
		layout.CellPadding = UDim2.fromScale(0.0375, 0.06)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = grid
		local square = Instance.new("UIAspectRatioConstraint")
		square.Parent = layout
		return grid
	end

	local function fill(grid: Frame, ids: { string })
		for _, child in grid:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		for i, id in ids do
			local button = Instance.new("TextButton")
			button.Name = id
			button.LayoutOrder = i
			button.Text = ""
			button.BackgroundTransparency = 1
			button.ZIndex = 12
			button.Parent = grid
			local slot = SlotFrame(id)
			slot.Size = UDim2.fromScale(1, 1)
			slot.ZIndex = 13
			slot.Parent = button

			local function touch(): boolean
				return UserInputService.PreferredInput == Enum.PreferredInput.Touch
			end
			local function point()
				if not touch() then
					show(id)
				end
			end
			local function leave()
				if not touch() and shown == id then
					show(nil)
				end
			end
			button.MouseEnter:Connect(point)
			button.MouseLeave:Connect(leave)
			button.SelectionGained:Connect(point)
			button.SelectionLost:Connect(leave)
			button.Activated:Connect(function()
				show(if touch() and shown == id then nil else id)
			end)
		end
	end

	local weapons = section("WEAPONS", 0.02)
	local items = section("ITEMS", 0.5)

	local itemIds = {}
	for id in Config.Items do
		table.insert(itemIds, id)
	end
	table.sort(itemIds)
	fill(items, itemIds)

	-- The same rule the server offers by (PlayerDataService:UnlockedWeapons).
	local done: { [string]: boolean } = {}
	local locked: { string } = {}
	local function refresh()
		fill(weapons, Missions.weapons(Config.Unlocked.Weapons, done, Config.Missions, locked))
	end
	refresh()
	self.PlayerDataService.Missions:Observe(function(ids: { string })
		done = {}
		for _, id in ids do
			done[id] = true
		end
		refresh()
	end)
	self.PlayerDataService.LockedMissions:Observe(function(ids: { string })
		locked = ids
		refresh()
	end)

	local tile = K.tile(hud, "Backpack", {
		slot = 2,
		caption = "Backpack",
		icon = TILE_ICON,
		burst = BURST,
		color = palette.yellow,
		onClick = function()
			show(nil)
			window.Toggle()
		end,
	})
	-- On the right edge over Upgrades (slot 2's height, mirrored): under Unlocks it meets a phone's jump button.
	tile.AnchorPoint = Vector2.new(1, 0.5)
	tile.Position = UDim2.new(1, -14, 1 - tile.Position.Y.Scale, 0)
end

return BackpackController
