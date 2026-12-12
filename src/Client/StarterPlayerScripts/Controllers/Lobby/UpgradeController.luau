local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)

local TILE_ICON = "rbxassetid://111552126870501" -- the Upgrades tile (scripts/ASSETS.md)
local BURST = "rbxassetid://138752564928244" -- the light rays turning behind the icon, the same as the Settings tile
local ROW_HEIGHT = 100

-- The upgrade shop of the lobby: a tile at the middle of the right edge opens a list of the permanent upgrades with their level and price,
-- and the Gold the player has. The client only shows state and sends the id to buy: the server decides.
local UpgradeController = Owl.CreateController({
	Name = "UpgradeController",
})

function UpgradeController:OwlInit()
	self.PlayerDataService = Owl.GetService("PlayerDataService")
end

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function UpgradeController:OwlStart()
	local palette = GameStyle.use()
	local hud = K.screen("UpgradeHud", 5)
	local wins = K.screen("UpgradeWindows", 20)
	local window = K.window(wins, "Upgrades", "Upgrades", 0.6, 1.2, { color = palette.orange })
	local list = K.list(window.Body, 0, 16)

	local cfg = Config.Upgrades
	local ids = {}
	for id in cfg.Rows do
		table.insert(ids, id)
	end
	table.sort(ids, function(a, b)
		return cfg.Rows[a].Order < cfg.Rows[b].Order
	end)

	local gold = 0
	local levels: { [string]: number } = {}

	local function rebuild()
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local balance = K.row(list, { id = "Balance", icon = Config.CoinFx.Icon, name = `Gold: {gold}`, height = 60 })
		balance.LayoutOrder = 0
		for i, id in ids do
			local upgrade = cfg.Rows[id]
			local level = Upgrades.level(levels, id, cfg.Prices)
			local price = Upgrades.price(level, cfg.Prices)
			local row = K.row(list, {
				id = id,
				icon = upgrade.Icon,
				name = upgrade.Name,
				detail = `Lv {level}/{#cfg.Prices}  {upgrade.Info} per level`,
				height = ROW_HEIGHT,
				action = {
					text = if price then `{price} Gold` else "MAX",
					kind = if price and gold >= price then "money" else "off",
					onClick = function()
						if price and gold >= price then
							self.PlayerDataService:Buy(id):catch(warn)
						end
					end,
				},
			})
			row.LayoutOrder = i
		end
	end

	self.PlayerDataService.Gold:Observe(function(value: number)
		gold = value
		rebuild()
	end)
	self.PlayerDataService.Upgrades:Observe(function(value: { [string]: number })
		levels = value
		rebuild()
	end)

	local tile = K.tile(hud, "Upgrades", {
		slot = 1,
		caption = "Upgrades",
		icon = TILE_ICON,
		burst = BURST,
		color = palette.orange,
		onClick = function()
			window.Toggle()
		end,
	})
	-- K.tile puts tiles on the left edge, where a fourth one covers the movement thumbstick of a phone.
	tile.AnchorPoint = Vector2.new(1, 0.5)
	tile.Position = UDim2.new(1, -14, 0.5, 0)
end

return UpgradeController
