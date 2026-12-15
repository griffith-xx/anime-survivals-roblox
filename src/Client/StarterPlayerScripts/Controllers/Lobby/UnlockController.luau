local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local BannerWindow = require(ReplicatedStorage.Shared.BannerWindow)
local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local ItemUnlocks = require(ReplicatedStorage.Shared.ItemUnlocks)
local K = require(ReplicatedStorage.Shared.KitUI)
local Missions = require(ReplicatedStorage.Shared.Missions)
local SlotFrame = require(ReplicatedStorage.Shared.SlotFrame)
local WindowCard = require(ReplicatedStorage.Shared.WindowCard)

local TILE_ICON = "rbxassetid://76645124774370" -- the Unlocks tile (scripts/ASSETS.md)
local BURST = "rbxassetid://138752564928244" -- the light rays turning behind the icon, the same as the other tiles

local BLUE = Color3.fromRGB(20, 168, 244)
local WELL = Color3.fromRGB(0, 20, 36)
local EDGE = Color3.fromRGB(0, 104, 156)
local GREY = Color3.fromRGB(150, 160, 170)
local WHITE = Color3.new(1, 1, 1)

-- A rounded square `size` of the row's height, its middle `x` of the row's width from the left.
local function square(row: Instance, x: number, size: number): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(x, 0.5)
	f.Size = UDim2.fromScale(size, size)
	f.SizeConstraint = Enum.SizeConstraint.RelativeYY
	f.BackgroundColor3 = WELL
	f.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = f
	local stroke = Instance.new("UIStroke")
	stroke.Color = EDGE
	stroke.Thickness = 3
	stroke.Parent = f
	f.Parent = row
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
	local window = BannerWindow(wins, "Unlocks", 0.74, 0.7)
	local panel = window.Body

	local count = K.label(panel, "", UDim2.fromScale(0.9, 0.07), "head", BLUE)
	count.Position = UDim2.fromScale(0.05, 0)
	local list = K.list(panel, 0, 10)
	list.Position = UDim2.fromScale(0.02, 0.1)
	list.Size = UDim2.fromScale(0.96, 0.89)
	list.ScrollBarImageColor3 = EDGE

	local ids = {}
	for id in Config.Missions do
		table.insert(ids, id)
	end
	table.sort(ids)

	-- Items to unlock: the ones with a goal, then the ones nothing unlocks yet (shown as ????).
	local itemRows = {}
	for id in Config.ItemUnlocks do
		table.insert(itemRows, id)
	end
	table.sort(itemRows)
	local itemShut = {}
	for id in Config.Items do
		if not table.find(Config.Unlocked.Items, id) and Config.ItemUnlocks[id] == nil then
			table.insert(itemShut, id)
		end
	end
	table.sort(itemShut)

	local done: { [string]: boolean } = {}
	local locked: { [string]: boolean } = {}
	local stats: { [string]: number } = {}

	local function rebuild()
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local finished = 0
		for i, id in ids do
			local mission = Config.Missions[id]

			local row = WindowCard(list)
			row.Name = id
			row.LayoutOrder = i
			row.Size = UDim2.fromScale(0.95, 0.115)
			row.SizeConstraint = Enum.SizeConstraint.RelativeXX

			local box = square(row, 0.065, 0.56)
			if done[id] then
				finished += 1
				box.BackgroundColor3 = BLUE
				K.label(box, "✓", UDim2.fromScale(1, 1), "head", WHITE)
			end

			-- A locked mission says nothing about itself (owner, 2026-12-14).
			local what = K.label(
				row,
				if locked[id] then "????" else `{Missions.describe(mission)}.`,
				UDim2.fromScale(0.71, 0.4),
				"body",
				if locked[id] then GREY else WHITE
			)
			what.Position = UDim2.fromScale(0.13, 0.3)
			what.TextXAlignment = Enum.TextXAlignment.Left

			if locked[id] then
				K.label(square(row, 0.93, 0.78), "?", UDim2.fromScale(1, 1), "head", GREY)
			else
				-- The same frame as a weapon in the Backpack and in a run.
				local prize = SlotFrame(mission.Reward.Weapon)
				prize.AnchorPoint = Vector2.new(0.5, 0.5)
				prize.Position = UDim2.fromScale(0.93, 0.5)
				prize.Size = UDim2.fromScale(0.78, 0.78)
				prize.SizeConstraint = Enum.SizeConstraint.RelativeYY
				prize.Parent = row
			end
		end

		-- An item: what to do, how far the player is, and the item with the same frame as in the Backpack.
		local function itemRow(id: string, row: ItemUnlocks.Row?, order: number)
			local card = WindowCard(list)
			card.Name = id
			card.LayoutOrder = order
			card.Size = UDim2.fromScale(0.95, 0.115)
			card.SizeConstraint = Enum.SizeConstraint.RelativeXX
			local box = square(card, 0.065, 0.56)
			local reached = row ~= nil and ItemUnlocks.progress(stats, row) >= row.Value
			if reached then
				finished += 1
				box.BackgroundColor3 = BLUE
				K.label(box, "✓", UDim2.fromScale(1, 1), "head", WHITE)
			end
			local text = if row == nil then "????" else `{ItemUnlocks.describe(row)}.`
			if row ~= nil and not reached then
				text ..= `  {ItemUnlocks.progress(stats, row)} / {row.Value}`
			end
			local what = K.label(card, text, UDim2.fromScale(0.71, 0.4), "body", if row == nil then GREY else WHITE)
			what.Position = UDim2.fromScale(0.13, 0.3)
			what.TextXAlignment = Enum.TextXAlignment.Left
			if row == nil then
				K.label(square(card, 0.93, 0.78), "?", UDim2.fromScale(1, 1), "head", GREY)
			else
				local prize = SlotFrame(id)
				prize.AnchorPoint = Vector2.new(0.5, 0.5)
				prize.Position = UDim2.fromScale(0.93, 0.5)
				prize.Size = UDim2.fromScale(0.78, 0.78)
				prize.SizeConstraint = Enum.SizeConstraint.RelativeYY
				prize.Parent = card
			end
		end
		for i, id in itemRows do
			itemRow(id, Config.ItemUnlocks[id], #ids + i)
		end
		for i, id in itemShut do
			itemRow(id, nil, #ids + #itemRows + i)
		end
		count.Text = `Unlocked: {finished} of {#ids + #itemRows + #itemShut}`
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
	self.PlayerDataService.Stats:Observe(function(values: { [string]: number })
		stats = values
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
