local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local BannerWindow = require(ReplicatedStorage.Shared.BannerWindow)
local Config = require(ReplicatedStorage.Shared.Config)
local Crest = require(ReplicatedStorage.Shared.Crest)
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

-- Row order: unlocked missions, then the items with a goal, then the crests, then everything shown as ???? (a mission,
-- then an item, then a crest).
local FIRST_ITEM = 100
local FIRST_CREST = 500
local LAST = 1000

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

	-- The rows are sized by the window's width, so the automatic canvas stays too short and the last rows cannot be
	-- reached: the canvas follows the content instead (as in the Crests and Upgrades windows).
	local layout = list:FindFirstChildOfClass("UIListLayout") :: UIListLayout
	local padding = list:FindFirstChildOfClass("UIPadding") :: UIPadding
	list.AutomaticCanvasSize = Enum.AutomaticSize.None
	local function fit()
		list.CanvasSize =
			UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + padding.PaddingTop.Offset + padding.PaddingBottom.Offset)
	end
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)
	fit()

	-- What a prize does (owner, 2026-12-15): pointing at it (a tap on a phone) shows a card beside it with its name and a
	-- sentence, the same words as the Backpack. A prize that is still ???? shows nothing.
	local TIP_W, TIP_H = 300, 112
	local tip = Instance.new("Frame")
	tip.Name = "PrizeTip"
	tip.Size = UDim2.fromOffset(TIP_W, TIP_H)
	tip.BackgroundColor3 = Color3.fromRGB(0, 31, 51)
	tip.BorderSizePixel = 0
	tip.Visible = false
	tip.ZIndex = 100
	local tipCorner = Instance.new("UICorner")
	tipCorner.CornerRadius = UDim.new(0, 10)
	tipCorner.Parent = tip
	local tipStroke = Instance.new("UIStroke")
	tipStroke.Color = EDGE
	tipStroke.Thickness = 2
	tipStroke.Parent = tip
	local tipName = K.label(tip, "", UDim2.fromScale(0.9, 0.26), "head", WHITE)
	tipName.Position = UDim2.fromScale(0.05, 0.08)
	tipName.TextXAlignment = Enum.TextXAlignment.Left
	tipName.ZIndex = 101
	local tipBody = K.label(tip, "", UDim2.fromScale(0.9, 0.56), "body", Color3.fromRGB(188, 215, 234))
	tipBody.Position = UDim2.fromScale(0.05, 0.36)
	tipBody.TextXAlignment = Enum.TextXAlignment.Left
	tipBody.TextYAlignment = Enum.TextYAlignment.Top
	tipBody.TextWrapped = true
	tipBody.ZIndex = 101
	local tipLimit = Instance.new("UITextSizeConstraint")
	tipLimit.MaxTextSize = 20
	tipLimit.Parent = tipBody
	tip.Parent = wins
	wins:GetPropertyChangedSignal("Enabled"):Connect(function()
		tip.Visible = false
	end)

	local function describe(id: string): (string, string)
		local crest = Config.Crests[id]
		if crest then
			local names = {}
			for _, weapon in crest.Weapons or { crest.Weapon } do
				table.insert(names, Config.Weapons[weapon].Title or Config.Weapons[weapon].Name)
			end
			local bonus = Crest.bonusLines(crest.Bonus, Config.Items)
			return crest.Name, `Starts with {table.concat(names, " and ")}.\n{table.concat(bonus, ", ")}`
		end
		local weapon = Config.Weapons[id]
		local def = weapon or Config.Items[id]
		local text = def.Description or ""
		if not weapon then
			text ..= `\n{def.PerLevelText or `{string.format("%+d%%", math.round(def.PerLevel * 100))} {def.Info} per level`}`
		end
		return def.Title or def.Name, text
	end

	-- Shows the card to the left of the prize (it sits on the window's right edge), kept inside the screen.
	local function point(prize: GuiObject, id: string)
		tipName.Text, tipBody.Text = describe(id)
		local view = wins.AbsoluteSize
		local x = math.clamp(prize.AbsolutePosition.X - TIP_W - 10, 8, view.X - TIP_W - 8)
		local y = math.clamp(prize.AbsolutePosition.Y + prize.AbsoluteSize.Y / 2 - TIP_H / 2, 8, view.Y - TIP_H - 8)
		tip.Position = UDim2.fromOffset(x, y)
		tip.Visible = true
	end

	local function attach(prize: GuiObject, id: string)
		local hit = Instance.new("TextButton")
		hit.Text = ""
		hit.BackgroundTransparency = 1
		hit.Size = UDim2.fromScale(1, 1)
		hit.ZIndex = 40
		hit.Parent = prize
		hit.MouseEnter:Connect(function()
			if UserInputService.PreferredInput ~= Enum.PreferredInput.Touch then
				point(prize, id)
			end
		end)
		hit.MouseLeave:Connect(function()
			tip.Visible = false
		end)
		hit.Activated:Connect(function()
			if UserInputService.PreferredInput == Enum.PreferredInput.Touch then
				point(prize, id)
			end
		end)
	end

	-- The shown name of a weapon or a map in a mission's text.
	local function shownName(id: string): string
		local def = Config.Weapons[id] or Config.Maps[id]
		return if def then def.Title or def.Name else id
	end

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
	local missionItems = {}
	for _, mission in Config.Missions do
		if mission.Reward.Item then
			missionItems[mission.Reward.Item] = true
		end
	end
	local itemShut = {}
	for id in Config.Items do
		if not table.find(Config.Unlocked.Items, id) and Config.ItemUnlocks[id] == nil and not missionItems[id] then
			table.insert(itemShut, id)
		end
	end
	table.sort(itemShut)

	-- Crests whose weapons need unlocking (owner, 2026-12-22): unlocking them all gives 1 Basic copy (Crest.toGrant).
	local crestRows = {}
	for id, crest in Config.Crests do
		if not crest.Free and not Crest.available(crest, Config.Unlocked.Weapons) then
			table.insert(crestRows, id)
		end
	end
	table.sort(crestRows)

	local done: { [string]: boolean } = {}
	local locked: { [string]: boolean } = {}
	local stats: { [string]: number } = {}

	local function rebuild()
		tip.Visible = false -- the prize under the pointer is about to be replaced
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
			row.LayoutOrder = if locked[id] then LAST + i else i -- the ???? rows go to the bottom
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
				if locked[id] then "????" else `{Missions.describe(mission, shownName)}.`,
				UDim2.fromScale(0.71, 0.4),
				"body",
				if locked[id] then GREY else WHITE
			)
			what.Position = UDim2.fromScale(0.13, 0.3)
			what.TextXAlignment = Enum.TextXAlignment.Left

			if locked[id] then
				K.label(square(row, 0.93, 0.78), "?", UDim2.fromScale(1, 1), "head", GREY)
			else
				-- The same frame as a weapon or an item in the Backpack and in a run.
				local reward = mission.Reward.Weapon or mission.Reward.Item
				local prize = SlotFrame(reward)
				prize.AnchorPoint = Vector2.new(0.5, 0.5)
				prize.Position = UDim2.fromScale(0.93, 0.5)
				prize.Size = UDim2.fromScale(0.78, 0.78)
				prize.SizeConstraint = Enum.SizeConstraint.RelativeYY
				prize.Parent = row
				attach(prize, reward)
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
				attach(prize, id)
			end
		end
		for i, id in itemRows do
			itemRow(id, Config.ItemUnlocks[id], FIRST_ITEM + i)
		end
		for i, id in itemShut do
			itemRow(id, nil, LAST + #ids + i)
		end

		-- A crest: the weapons to unlock, ticked when they all are. ???? while one of their missions is locked.
		local weapons = Missions.weapons(Config.Unlocked.Weapons, done, Config.Missions)
		for i, id in crestRows do
			local crest = Config.Crests[id]
			local needs = crest.Weapons or { crest.Weapon }
			local shut = false
			for missionId, mission in Config.Missions do
				shut = shut or (locked[missionId] == true and table.find(needs, mission.Reward.Weapon) ~= nil)
			end
			local card = WindowCard(list)
			card.Name = id
			card.LayoutOrder = if shut then LAST + #ids + #itemShut + i else FIRST_CREST + i
			card.Size = UDim2.fromScale(0.95, 0.115)
			card.SizeConstraint = Enum.SizeConstraint.RelativeXX
			local box = square(card, 0.065, 0.56)
			if Crest.available(crest, weapons) then
				finished += 1
				box.BackgroundColor3 = BLUE
				K.label(box, "✓", UDim2.fromScale(1, 1), "head", WHITE)
			end
			local names = {}
			for _, weapon in needs do
				table.insert(names, shownName(weapon))
			end
			local what = K.label(
				card,
				if shut then "????" else `Unlock {table.concat(names, " and ")}.`,
				UDim2.fromScale(0.71, 0.4),
				"body",
				if shut then GREY else WHITE
			)
			what.Position = UDim2.fromScale(0.13, 0.3)
			what.TextXAlignment = Enum.TextXAlignment.Left
			if shut then
				K.label(square(card, 0.93, 0.78), "?", UDim2.fromScale(1, 1), "head", GREY)
			else
				-- The frame of its first weapon, with the crest's picture.
				local prize, icon = SlotFrame(crest.Weapon)
				icon.Image = crest.Icon or icon.Image
				prize.AnchorPoint = Vector2.new(0.5, 0.5)
				prize.Position = UDim2.fromScale(0.93, 0.5)
				prize.Size = UDim2.fromScale(0.78, 0.78)
				prize.SizeConstraint = Enum.SizeConstraint.RelativeYY
				prize.Parent = card
				attach(prize, id)
			end
		end
		count.Text = `Unlocked: {finished} of {#ids + #itemRows + #itemShut + #crestRows}`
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

	-- The middle right of the 2 x 3 block of lobby tiles (see the Backpack tile).
	K.tile(hud, "Unlocks", {
		slot = 0,
		col = 2,
		caption = "Unlocks",
		icon = TILE_ICON,
		burst = BURST,
		color = palette.red,
		onClick = function()
			window.Toggle()
		end,
	})
end

return UnlockController
