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
local SpiritView = require(ReplicatedStorage.Shared.SpiritView)
local WindowKit = require(ReplicatedStorage.Shared.WindowKit)

local TILE_ICON = "rbxassetid://76645124774370" -- the Unlocks tile (scripts/ASSETS.md)
local BURST = "rbxassetid://138752564928244" -- the light rays turning behind the icon, the same as the other tiles

local WHITE = Color3.new(1, 1, 1)

-- One thing to unlock. `key` is its prize (nil while nothing says what it is: "????"), `need` the goal and `have` how far
-- the player is towards it, both only for a goal that is counted.
type Entry = { key: string?, what: string, done: boolean, have: number?, need: number? }

-- The Unlocks window of the lobby (layout picked by the owner from a mock, 2026-12-24): a tab for the weapons, the items
-- and the crests, each with how many are unlocked, over rows two across: the prize, its name, what to do and, for a
-- counted goal, a bar. What is left comes first, the nearest to done at the top, then the done ones, then the "????".
-- The client only shows what the server says is finished (PlayerDataService.Missions).
local UnlockController = Owl.CreateController({
	Name = "UnlockController",
})

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function UnlockController:OwlStart()
	self.PlayerDataService = Owl.GetService("PlayerDataService")
	local palette = GameStyle.use()
	local hud = K.screen("UnlockHud", 5)
	local wins = K.screen("UnlockWindows", 20)
	local window = BannerWindow(wins, "Unlocks", 1.09, 0.77, TILE_ICON, palette.blue)
	local theme = WindowKit.theme(palette.blue)
	window.Paint(theme.back, theme.rim)
	local panel = window.Body

	-- What a prize does (owner, 2026-12-15): pointing at it (a tap on a phone) shows a card beside it with its name and a
	-- sentence, the same words as the Backpack. A prize that is still ???? shows nothing.
	local TIP_W, TIP_H = 300, 140
	local tip = Instance.new("Frame")
	tip.Name = "PrizeTip"
	tip.Size = UDim2.fromOffset(TIP_W, TIP_H)
	tip.BackgroundColor3 = theme.dark
	tip.BorderSizePixel = 0
	tip.Visible = false
	tip.ZIndex = 100
	local tipCorner = Instance.new("UICorner")
	tipCorner.CornerRadius = UDim.new(0, 10)
	tipCorner.Parent = tip
	local tipStroke = Instance.new("UIStroke")
	tipStroke.Color = theme.rim
	tipStroke.Thickness = 2
	tipStroke.Parent = tip
	local tipName = K.label(tip, "", UDim2.fromScale(0.9, 0.26), "head", WHITE)
	tipName.Position = UDim2.fromScale(0.05, 0.08)
	tipName.TextXAlignment = Enum.TextXAlignment.Left
	tipName.ZIndex = 101
	local tipBody = K.label(tip, "", UDim2.fromScale(0.9, 0.56), "body", theme.soft)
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
			local text = Crest.describe(crest, Config.Weapons, Config.Items)
			if Config.Spirits[id] then
				text ..= `\nSpirit: {SpiritView.info(id, "Basic")}`
			end
			return crest.Name, text
		end
		local weapon = Config.Weapons[id]
		local def = weapon or Config.Items[id]
		local text = def.Description or ""
		if not weapon then
			text ..= `\n{def.PerLevelText or `{string.format("%+d%%", math.round(def.PerLevel * 100))} {def.Info} per level`}`
		end
		return def.Title or def.Name, text
	end

	-- Shows the card to the right of the prize, kept inside the screen.
	local function point(prize: GuiObject, id: string)
		tipName.Text, tipBody.Text = describe(id)
		local view = wins.AbsoluteSize
		local x = math.clamp(prize.AbsolutePosition.X + prize.AbsoluteSize.X + 10, 8, view.X - TIP_W - 8)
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

	local grids: { ScrollingFrame } = {}
	local titles = { "WEAPONS", "ITEMS", "CRESTS" }
	local open, count = WindowKit.tabs(panel, titles, 0.017, 0, 0.966, 0.105, theme, palette.blue, function(index)
		tip.Visible = false
		for i, grid in grids do
			grid.Visible = i == index
		end
	end)
	for i, title in titles do
		grids[i] = WindowKit.grid(panel, 0.017, 0.125, 0.966, 0.865, 2, 4.3, 0.012, theme.line)
		grids[i].Name = title
	end

	-- The frame of a prize; a crest has the frame of its first weapon with its own picture.
	local function frame(key: string): Frame
		local crest = Config.Crests[key]
		local slot, icon = SlotFrame(if crest then crest.Weapon else key)
		if crest and crest.Icon then
			icon.Image = crest.Icon
		end
		return slot
	end

	local function row(grid: ScrollingFrame, order: number, entry: Entry)
		local f = Instance.new("Frame")
		f.LayoutOrder = order
		WindowKit.dress(
			f,
			if entry.key then theme.card else theme.dark,
			12,
			if entry.done then WindowKit.GREEN else WindowKit.INK,
			if entry.done then 3 else 2
		)
		f.Parent = grid

		local well = WindowKit.box(f, 0.02, 0.09, 0.82, 0.82, theme.dark, 10, theme.line, 2)
		well.SizeConstraint = Enum.SizeConstraint.RelativeYY
		if entry.key then
			local slot = frame(entry.key)
			slot.AnchorPoint = Vector2.new(0.5, 0.5)
			slot.Position = UDim2.fromScale(0.5, 0.5)
			slot.Size = UDim2.fromScale(0.86, 0.86)
			slot.Parent = well
			attach(well, entry.key)
		else
			WindowKit.label(well, "?", 0.1, 0.1, 0.8, 0.8, "title", theme.faded)
		end

		local name = if entry.key then (describe(entry.key)) else "????"
		local function line(value: string, y: number, h: number, role: string, color: Color3, w: number)
			local out = WindowKit.label(f, value, 0.235, y, w, h, role, color)
			out.TextXAlignment = Enum.TextXAlignment.Left
		end
		-- A crest with a companion spirit says so and shows it at the top right.
		local spirit = entry.key ~= nil and Config.Spirits[entry.key] ~= nil
		if spirit then
			name ..= " + spirit"
			SpiritView.picture(f, entry.key :: string, 0.79, 0.02, 0.19, 0.56)
		end
		line(name, 0.07, 0.3, "head", WHITE, if spirit then 0.55 else 0.74)
		line(entry.what, 0.4, 0.23, "body", theme.soft, if entry.done then 0.5 elseif spirit then 0.55 else 0.74)

		if entry.done then
			WindowKit.button(f, "DONE", 0.74, 0.56, 0.23, 0.34, "money")
		elseif entry.need and entry.have then
			WindowKit.bar(f, 0.235, 0.71, 0.47, 0.17, theme.dark, entry.have / entry.need)
			local n =
				WindowKit.label(f, `{K.fmt(entry.have)} / {K.fmt(entry.need)}`, 0.72, 0.66, 0.26, 0.27, "head", WHITE)
			n.TextXAlignment = Enum.TextXAlignment.Right
		end
	end

	local function fill(index: number, entries: { Entry })
		local grid = grids[index]
		for _, child in grid:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		-- What is left (nearest to done first), then the done, then the unknown; otherwise the order they came in.
		local ranked = {}
		local finished = 0
		for i, entry in entries do
			local rank = if entry.done then 2 elseif entry.key == nil then 3 else 1
			local part = if entry.need and entry.have then entry.have / entry.need else 0
			table.insert(ranked, { entry = entry, rank = rank, part = part, at = i })
			finished += if entry.done then 1 else 0
		end
		table.sort(ranked, function(a, b)
			if a.rank ~= b.rank then
				return a.rank < b.rank
			elseif a.part ~= b.part then
				return a.part > b.part
			end
			return a.at < b.at
		end)
		for order, r in ranked do
			row(grid, order, r.entry)
		end
		count(index, finished, #entries)
	end

	local function rebuild()
		tip.Visible = false -- the prize under the pointer is about to be replaced
		local weaponEntries: { Entry } = {}
		local itemEntries: { Entry } = {}
		local crestEntries: { Entry } = {}

		for _, id in ids do
			local mission = Config.Missions[id]
			local reward = mission.Reward.Weapon or mission.Reward.Item
			local entry: Entry = if locked[id] -- a locked mission says nothing about itself (owner, 2026-12-14)
				then { what = "Not known yet.", done = false }
				else { key = reward, what = `{Missions.describe(mission, shownName)}.`, done = done[id] == true }
			table.insert(if mission.Reward.Weapon then weaponEntries else itemEntries, entry)
		end

		for _, id in itemRows do
			local goal = Config.ItemUnlocks[id]
			local have = ItemUnlocks.progress(stats, goal)
			table.insert(itemEntries, {
				key = id,
				what = `{ItemUnlocks.describe(goal)}.`,
				done = have >= goal.Value,
				have = have,
				need = goal.Value,
			})
		end
		for _ in itemShut do
			table.insert(itemEntries, { what = "Not known yet.", done = false })
		end

		-- A crest: the weapons to unlock. Unknown while one of their missions is locked.
		local weapons = Missions.weapons(Config.Unlocked.Weapons, done, Config.Missions)
		for _, id in crestRows do
			local crest = Config.Crests[id]
			local needs = crest.Weapons or { crest.Weapon }
			local shut = false
			for missionId, mission in Config.Missions do
				shut = shut or (locked[missionId] == true and table.find(needs, mission.Reward.Weapon) ~= nil)
			end
			local names, have = {}, 0
			for _, weapon in needs do
				table.insert(names, shownName(weapon))
				have += if table.find(weapons, weapon) then 1 else 0
			end
			local entry: Entry = if shut
				then { what = "Not known yet.", done = false }
				else {
					key = id,
					what = `Unlock {table.concat(names, " and ")}.`,
					done = Crest.available(crest, weapons),
					have = have,
					need = #needs,
				}
			table.insert(crestEntries, entry)
		end

		fill(1, weaponEntries)
		fill(2, itemEntries)
		fill(3, crestEntries)
	end
	local function set(values: { string }): { [string]: boolean }
		local out = {}
		for _, id in values do
			out[id] = true
		end
		return out
	end
	rebuild()
	open(1)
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
		color = palette.blue,
		onClick = function()
			window.Toggle()
		end,
	})
end

return UnlockController
