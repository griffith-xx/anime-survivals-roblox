local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)

local KIT_ICON = "rbxassetid://89446841379071" -- the Kits tile (scripts/ASSETS.md)
local BURST = "rbxassetid://138752564928244" -- the light rays turning behind the icon, the same as the Settings tile

-- The kits window of the lobby: a tile under Settings opens a list of the kits the player owns, with the weapon the
-- run starts with, the items held from the start and the stat bonus, and an Equip button on the others. The client only
-- shows state and sends intent: the Properties of PlayerDataService decide what the list says.
local KitController = Owl.CreateController({
	Name = "KitController",
})

function KitController:OwlInit()
	self.PlayerDataService = Owl.GetService("PlayerDataService")
end

-- The frame of a row by tier: Basic is white (owner, 2026-12-10); the colours of the others are proposals.
local TIER_COLOR = {
	Basic = Color3.fromRGB(255, 255, 255),
	Gold = Color3.fromRGB(255, 200, 0),
	Rainbow = Color3.fromRGB(255, 80, 200),
	Secret = Color3.fromRGB(150, 60, 255),
}
-- The background of a row by tier, light at the top and dark at the bottom. Basic is grey (owner, 2026-12-10); a tier
-- not listed keeps the kit's blue card.
local TIER_BACK = {
	Basic = { Color3.fromRGB(176, 181, 196), Color3.fromRGB(122, 128, 146) },
}
local ROW_HEIGHT = 124
local TEXT_X = 130 -- pixels from the row's left edge: past the icon, which K.row makes 82% of the row height

-- One line per fact, so the window says what a run starts with.
local function details(kit): { string }
	local out = { `Weapon: {kit.Weapon}` }
	local items = {}
	for id, level in kit.Items or {} do
		table.insert(items, `{id} Lv{level}`)
	end
	table.sort(items)
	if #items > 0 then
		table.insert(out, `Starts with: {table.concat(items, ", ")}`)
	end
	local bonus = Kit.bonusLines(kit.Bonus, Config.Items)
	if #bonus > 0 then
		table.insert(out, `Bonus: {table.concat(bonus, ", ")}`)
	end
	return out
end

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function KitController:OwlStart()
	local palette = GameStyle.use()
	local hud = K.screen("KitHud", 5)
	local wins = K.screen("KitWindows", 20)
	local window = K.window(wins, "Kits", "Kits", 0.6, 1.2, { color = palette.violet })
	local list = K.list(window.Body, 0, 16)

	local owned: { string } = {}
	local equipped = ""

	local function rebuild()
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		if equipped == "" then
			K.row(list, { id = "Loading", name = "Loading...", height = 60 })
			return
		end
		for i, id in owned do
			local kit = Config.Kits[id]
			if kit then
				local isEquipped = id == equipped
				local row = K.row(list, {
					id = id,
					icon = kit.Icon or Config.Weapons[kit.Weapon].Icon,
					name = if isEquipped then `{kit.Name} (equipped)` else kit.Name,
					height = ROW_HEIGHT,
					action = if isEquipped
						then nil
						else {
							text = "Equip",
							kind = "money",
							onClick = function()
								self.PlayerDataService:Equip(id):catch(warn)
							end,
						},
				})
				row.LayoutOrder = i
				local tierColor = TIER_COLOR[kit.Tier]
				local back = TIER_BACK[kit.Tier]
				local gradient = row:FindFirstChildWhichIsA("UIGradient")
				if back and gradient then
					gradient.Color = ColorSequence.new(back[1], back[2])
				end
				local frame = row:FindFirstChildWhichIsA("UIStroke")
				if frame then
					frame.Color = tierColor
					frame.Thickness = 4
				end
				local nameLabel = row:FindFirstChild("Name") :: TextLabel -- the child label, not the row's own Name
				nameLabel.Size = UDim2.fromScale(0.5, 0.28)
				nameLabel.Position = UDim2.new(0, TEXT_X, 0.04, 0)
				local lines = { string.upper(kit.Tier) }
				for _, line in details(kit) do
					table.insert(lines, line)
				end
				local lineHeight = math.min(0.17, 0.6 / #lines)
				for n, text in lines do
					local label = K.label(
						row,
						text,
						UDim2.fromScale(0.5, lineHeight),
						"small",
						if n == 1 then tierColor else Color3.new(1, 1, 1)
					)
					label.Position = UDim2.new(0, TEXT_X, 0.36 + (n - 1) * lineHeight, 0)
					label.TextXAlignment = Enum.TextXAlignment.Left
					label.ZIndex = 13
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

	K.tile(hud, "Kits", {
		slot = 2,
		caption = "Kits",
		icon = KIT_ICON,
		burst = BURST,
		color = palette.violet,
		onClick = function()
			window.Toggle()
		end,
	})
end

return KitController
