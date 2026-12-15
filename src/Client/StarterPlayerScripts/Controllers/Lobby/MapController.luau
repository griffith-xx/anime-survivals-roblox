local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local BannerWindow = require(ReplicatedStorage.Shared.BannerWindow)
local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)
local MapUnlock = require(ReplicatedStorage.Shared.MapUnlock)

local MAP_ICON = "rbxassetid://107947215945244" -- the Maps tile (scripts/ASSETS.md)
local BURST = "rbxassetid://138752564928244" -- the light rays turning behind the icon, the same as the other tiles

-- The Maps window of the lobby: a tile under Kits opens a list of the maps, and a Select button picks the one the next run
-- is played on. The pick is a LocalPlayer attribute (Config.Lobby.MapAttribute) that LobbyController sends with Play and Start;
-- the server checks it. The client only shows state and sends intent: a map the server has not unlocked for the player
-- (PlayerDataService.Unlocked) is a locked row with its reason and no Select button.
local MapController = Owl.CreateController({
	Name = "MapController",
})

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function MapController:OwlStart()
	self.PlayerDataService = Owl.GetService("PlayerDataService")
	local unlocked: { [string]: boolean } = {} -- ids the server says the player may play, empty until it has sent them
	local plr = Players.LocalPlayer
	local palette = GameStyle.use()
	local hud = K.screen("MapHud", 5)
	local wins = K.screen("MapWindows", 20)
	local window = BannerWindow(wins, "Maps", 0.74, 0.65)
	local list = K.list(window.Body, 0, 16)

	-- How many maps lie before this one in the chain of Unlock.After; the first map is 0.
	local function depth(id: string): number
		local n, row = 0, Config.Maps[id]
		while row.Unlock do
			n += 1
			row = Config.Maps[row.Unlock.After]
		end
		return n
	end

	plr:SetAttribute(Config.Lobby.MapAttribute, Config.Run.Map)

	local function rebuild()
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local picked = plr:GetAttribute(Config.Lobby.MapAttribute)
		local ids = {}
		for id in Config.Maps do
			table.insert(ids, id)
		end
		table.sort(ids, function(a, b) -- a map comes after the one that unlocks it
			local depthA, depthB = depth(a), depth(b)
			return if depthA ~= depthB then depthA < depthB else a < b
		end)
		for i, id in ids do
			local map = Config.Maps[id]
			local isPicked = id == picked
			local row
			if unlocked[id] then
				row = K.row(list, {
					id = id,
					name = if isPicked then `{map.Name} (selected)` else map.Name,
					detail = `Arena {map.HalfX * 2} x {map.HalfZ * 2} studs`,
					height = 100,
					action = {
						text = if isPicked then "Selected" else "Select",
						kind = if isPicked then "off" else "money",
						onClick = function()
							plr:SetAttribute(Config.Lobby.MapAttribute, id)
						end,
					},
				})
			else
				row = K.row(list, {
					id = id,
					name = map.Name,
					detail = `Locked: {MapUnlock.reason(id, Config.Maps) or ""}`,
					detailKind = "bad",
					height = 100,
				})
			end
			row.LayoutOrder = i
		end
		-- A placeholder: more maps come later, and they unlock one at a time (GAME_DESIGN.md, Maps).
		local soon =
			K.row(list, { id = "Soon", name = "More maps soon", detail = "Locked", detailKind = "bad", height = 100 })
		soon.LayoutOrder = #ids + 1
	end
	rebuild()
	plr:GetAttributeChangedSignal(Config.Lobby.MapAttribute):Connect(rebuild)
	self.PlayerDataService.Unlocked:Observe(function(ids: { string })
		unlocked = {}
		for _, id in ids do
			unlocked[id] = true
		end
		if not unlocked[plr:GetAttribute(Config.Lobby.MapAttribute)] then
			plr:SetAttribute(Config.Lobby.MapAttribute, Config.Run.Map) -- never keep a locked pick; this also rebuilds
		end
		rebuild()
	end)

	K.tile(hud, "Maps", {
		slot = 3,
		caption = "Maps",
		icon = MAP_ICON,
		burst = BURST,
		color = palette.green,
		onClick = function()
			window.Toggle()
		end,
	})
end

return MapController
