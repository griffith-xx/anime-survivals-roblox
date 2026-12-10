local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Charm = require(ReplicatedStorage.Shared.Charm)
local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)

local CHARM_ICON = "rbxassetid://99028014370229" -- the Charms tile (scripts/ASSETS.md)
local BURST = "rbxassetid://138752564928244" -- the light rays turning behind the icon, the same as the Settings tile

-- The charms window of the lobby: a tile under Settings opens a list of the charms the player owns, with the weapon the
-- run starts with, the items held from the start and the stat bonus, and an Equip button on the others. The client only
-- shows state and sends intent: the Properties of PlayerDataService decide what the list says.
local CharmController = Owl.CreateController({
	Name = "CharmController",
})

function CharmController:OwlInit()
	self.PlayerDataService = Owl.GetService("PlayerDataService")
end

-- "Basic · Katana · Guard Lv1 · +15% Might"
local function describe(charm): string
	local parts = { charm.Tier, charm.Weapon }
	for id, level in charm.Items or {} do
		table.insert(parts, `{id} Lv{level}`)
	end
	for _, line in Charm.bonusLines(charm.Bonus, Config.Items) do
		table.insert(parts, line)
	end
	return table.concat(parts, " · ")
end

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function CharmController:OwlStart()
	local palette = GameStyle.use()
	local hud = K.screen("CharmHud", 5)
	local wins = K.screen("CharmWindows", 20)
	local window = K.window(wins, "Charms", "Charms", 0.6, 1.2, { color = palette.violet })
	local list = K.list(window.Body, 0, 8)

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
			local charm = Config.Charms[id]
			if charm then
				local isEquipped = id == equipped
				local row = K.row(list, {
					id = id,
					icon = Config.Weapons[charm.Weapon].Icon,
					name = if isEquipped then `{charm.Name} (equipped)` else charm.Name,
					detail = describe(charm),
					detailKind = if isEquipped then "good" else nil,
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

	K.tile(hud, "Charms", {
		slot = 2,
		caption = "Charms",
		icon = CHARM_ICON,
		burst = BURST,
		color = palette.violet,
		onClick = function()
			window.Toggle()
		end,
	})
end

return CharmController
