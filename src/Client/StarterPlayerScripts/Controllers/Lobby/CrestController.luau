local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local BannerWindow = require(ReplicatedStorage.Shared.BannerWindow)
local Crest = require(ReplicatedStorage.Shared.Crest)
local Missions = require(ReplicatedStorage.Shared.Missions)
local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)

local CREST_ICON = "rbxassetid://100042301381031" -- the Crests tile (scripts/ASSETS.md)
local BURST = "rbxassetid://138752564928244" -- the light rays turning behind the icon, the same as the Settings tile

-- The crests window of the lobby (the look of the Backpack and Maps windows, owner, 2026-12-15): a tile under Settings opens
-- a card for each crest the player owns or can buy, with the weapon the run starts with, the items held from the start and
-- the stat bonus, and an Equip or a price button. A crest
-- whose weapon is not unlocked says which mission gives it. The client only shows state and sends intent: the
-- Properties of PlayerDataService decide what the list says, and the server decides a purchase.
local CrestController = Owl.CreateController({
	Name = "CrestController",
})

function CrestController:OwlInit()
	self.PlayerDataService = Owl.GetService("PlayerDataService")
end

-- The colour of a crest's tier label; Basic is white (owner, 2026-12-10), the colours of the others are proposals.
local TIER_COLOR = {
	Basic = Color3.fromRGB(255, 255, 255),
	Gold = Color3.fromRGB(255, 200, 0),
	Rainbow = Color3.fromRGB(255, 80, 200),
	Secret = Color3.fromRGB(150, 60, 255),
}
local PANEL = Color3.fromRGB(0, 31, 51) -- the same card, pill and edge colours as the Backpack, Upgrades and Maps windows
local EDGE = Color3.fromRGB(11, 74, 110)
local PILL = Color3.fromRGB(0, 58, 90)
local PILL_EDGE = Color3.fromRGB(26, 125, 184)
local PILL_TEXT = Color3.fromRGB(143, 208, 255)
local GOLD = Color3.fromRGB(255, 200, 0)
local DIM = Color3.fromRGB(150, 180, 200)
local LOCKED = Color3.fromRGB(127, 147, 163)
local BAD = Color3.fromRGB(255, 107, 126)
local WHITE = Color3.new(1, 1, 1)
local INK = Color3.fromRGB(26, 16, 32)

-- A frame with rounded corners and, with `px`, an edge.
local function round(parent: Instance, color: Color3, radius: UDim, edge: Color3?, px: number?): Frame
	local f = Instance.new("Frame")
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius
	corner.Parent = f
	if edge then
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Color = edge
		stroke.Thickness = px or 2
		stroke.Parent = f
	end
	f.Parent = parent
	return f
end

local function place(f: GuiObject, x: number, y: number, w: number, h: number)
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
end

local function text(
	parent: Instance,
	value: string,
	role: string,
	color: Color3,
	x: number,
	y: number,
	w: number,
	h: number
)
	local label = K.label(parent, value, UDim2.fromScale(w, h), role, color)
	label.Position = UDim2.fromScale(x, y)
	label.TextXAlignment = Enum.TextXAlignment.Left
	return label
end

local function weaponName(id: string): string
	return Config.Weapons[id].Title or Config.Weapons[id].Name
end

-- What to do to unlock a weapon: its mission's line.
local function unlockText(weapon: string): string
	for _, mission in Config.Missions do
		if mission.Reward.Weapon == weapon then
			return Missions.describe(mission)
		end
	end
	return "Not available yet"
end

-- Every crest the window shows, the cheapest first (a free one costs nothing).
local function shownIds(owned: { string }): { string }
	local ids = {}
	for id, crest in Config.Crests do
		if crest.Price or table.find(owned, id) then
			table.insert(ids, id)
		end
	end
	table.sort(ids, function(a, b)
		local x, y = Config.Crests[a].Price or 0, Config.Crests[b].Price or 0
		return if x == y then a < b else x < y
	end)
	return ids
end

-- One line per fact, so the window says what a run starts with.
local function details(crest): { string }
	local out = { `Weapon: {weaponName(crest.Weapon)}` }
	local items = {}
	for id, level in crest.Items or {} do
		table.insert(items, `{id} Lv{level}`)
	end
	table.sort(items)
	if #items > 0 then
		table.insert(out, `Starts with: {table.concat(items, ", ")}`)
	end
	local bonus = Crest.bonusLines(crest.Bonus, Config.Items)
	if #bonus > 0 then
		table.insert(out, `Bonus: {table.concat(bonus, ", ")}`)
	end
	return out
end

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function CrestController:OwlStart()
	local palette = GameStyle.use()
	local hud = K.screen("CrestHud", 5)
	local wins = K.screen("CrestWindows", 20)
	local window = BannerWindow(wins, "Crests", 0.82, 0.65)

	-- A heading and the Gold in a pill straight on the window, as in the Upgrades window.
	text(window.Body, "YOUR CRESTS", "head", WHITE, 0.04, 0.005, 0.55, 0.075)
	local pill = round(window.Body, PILL, UDim.new(0.5, 0), PILL_EDGE, 1)
	place(pill, 0.74, 0.005, 0.23, 0.075)
	local goldIcon = Instance.new("ImageLabel")
	goldIcon.AnchorPoint = Vector2.new(0, 0.5)
	goldIcon.Position = UDim2.fromScale(0.08, 0.5)
	goldIcon.Size = UDim2.fromScale(0.85, 0.85)
	goldIcon.SizeConstraint = Enum.SizeConstraint.RelativeYY
	goldIcon.BackgroundTransparency = 1
	goldIcon.Image = Config.CoinFx.Icon
	goldIcon.Parent = pill
	local balance = text(pill, "", "head", PILL_TEXT, 0.3, 0.1, 0.62, 0.8)

	local list = K.list(window.Body, 0, 14)
	list.Position = UDim2.fromScale(0.02, 0.1)
	list.Size = UDim2.fromScale(0.96, 0.89)
	list.ScrollBarImageColor3 = EDGE
	-- The cards are as tall as a part of their width, and the window grows while it opens, so the automatic canvas
	-- stays too short: the canvas follows the content instead (as in the Upgrades window).
	local layout = list:FindFirstChildOfClass("UIListLayout") :: UIListLayout
	local padding = list:FindFirstChildOfClass("UIPadding") :: UIPadding
	list.AutomaticCanvasSize = Enum.AutomaticSize.None
	local function fit()
		list.CanvasSize =
			UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + padding.PaddingTop.Offset + padding.PaddingBottom.Offset)
	end
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)
	fit()

	local owned: { string } = {}
	local equipped = ""
	local gold = 0
	local done: { [string]: boolean } = {} -- finished missions

	local function rebuild()
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		balance.Text = tostring(gold)
		if equipped == "" then
			return -- the data has not arrived yet
		end
		local weapons = Missions.weapons(Config.Unlocked.Weapons, done, Config.Missions)
		for i, id in shownIds(owned) do
			local crest = Config.Crests[id]
			local isOwned = table.find(owned, id) ~= nil
			local isEquipped = id == equipped
			local locked = not isOwned and not table.find(weapons, crest.Weapon)

			local card =
				round(list, PANEL, UDim.new(0, 12), if isEquipped then GOLD else EDGE, if isEquipped then 4 else 2)
			card.Name = id
			card.LayoutOrder = i
			card.Size = UDim2.fromScale(0.95, 0.27)
			card.SizeConstraint = Enum.SizeConstraint.RelativeXX

			-- The weapon's picture in a dark box, then the name and tier, then one line per fact.
			local box = round(card, Color3.fromRGB(0, 20, 34), UDim.new(0, 10), INK, 3)
			box.SizeConstraint = Enum.SizeConstraint.RelativeYY
			place(box, 0.025, 0.1, 0.8, 0.8)
			local icon = K.icon(box, crest.Icon or Config.Weapons[crest.Weapon].Icon, UDim2.fromScale(0.82, 0.82))
			icon.AnchorPoint = Vector2.new(0.5, 0.5)
			icon.Position = UDim2.fromScale(0.5, 0.5)
			if locked then
				icon.ImageTransparency = 0.6
			end
			text(card, crest.Name, "head", if locked then LOCKED else WHITE, 0.27, 0.05, 0.4, 0.22)
			text(card, string.upper(crest.Tier), "small", TIER_COLOR[crest.Tier], 0.27, 0.29, 0.3, 0.1)
			local lines = details(crest)
			local at = 0.43
			for _, line in lines do
				text(card, line, "small", DIM, 0.27, at, 0.47, 0.12)
				at += 0.135
			end
			if locked then
				text(card, `To unlock: {unlockText(crest.Weapon)}`, "small", BAD, 0.27, at, 0.47, 0.12)
			end

			if locked then
				local tag = round(card, Color3.fromRGB(14, 42, 61), UDim.new(0, 12), EDGE, 2)
				place(tag, 0.755, 0.33, 0.225, 0.3)
				local label = K.label(tag, "LOCKED", UDim2.fromScale(0.8, 0.5), "head", LOCKED)
				label.AnchorPoint = Vector2.new(0.5, 0.5)
				label.Position = UDim2.fromScale(0.5, 0.5)
			else
				local label, kind, click
				if isEquipped then
					label, kind = "EQUIPPED", "off"
				elseif isOwned then
					label, kind = "EQUIP", "money"
					click = function()
						self.PlayerDataService:Equip(id):catch(warn)
					end
				else
					label, kind = `{crest.Price} Gold`, if gold >= crest.Price then "money" else "off"
					click = function()
						self.PlayerDataService:BuyCrest(id):catch(warn)
					end
				end
				local b = K.button(card, "Action", label, UDim2.fromScale(0.225, 0.3), kind)
				b.AnchorPoint = Vector2.new(0, 0.5)
				b.Position = UDim2.fromScale(0.755, 0.5)
				K.studs(b.Face, 0.55)
				if click then
					b.Activated:Connect(click)
				end
			end
		end
	end

	self.PlayerDataService.Owned:Observe(function(ids: { string })
		owned = ids
		rebuild()
	end)
	self.PlayerDataService.Equipped:Observe(function(id: string)
		equipped = id
		rebuild()
	end)
	self.PlayerDataService.Gold:Observe(function(value: number)
		gold = value
		rebuild()
	end)
	self.PlayerDataService.Missions:Observe(function(ids: { string })
		done = {}
		for _, id in ids do
			done[id] = true
		end
		rebuild()
	end)

	K.tile(hud, "Crests", {
		slot = 2,
		caption = "Crests",
		icon = CREST_ICON,
		burst = BURST,
		color = palette.violet,
		onClick = function()
			window.Toggle()
		end,
	})
end

return CrestController
