local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)
local Missions = require(ReplicatedStorage.Shared.Missions)

local BURST = "rbxassetid://138752564928244" -- the light rays turning behind the icon, the same as the other tiles

-- The Weapons window of the lobby: every weapon a level-up can offer, and for a locked one the mission that unlocks it.
-- The client only shows what the server says is finished (PlayerDataService.Missions).
local WeaponController = Owl.CreateController({
	Name = "WeaponController",
})

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function WeaponController:OwlStart()
	self.PlayerDataService = Owl.GetService("PlayerDataService")
	local palette = GameStyle.use()
	local hud = K.screen("WeaponHud", 5)
	local wins = K.screen("WeaponWindows", 20)
	local window = K.window(wins, "Weapons", "Weapons", 0.6, 1.2, { color = palette.red })
	local list = K.list(window.Body, 0, 16)

	local every = {} -- every mission done, to list every weapon
	local missionOf = {} -- weapon id -> the mission that unlocks it
	for id, mission in Config.Missions do
		every[id] = true
		missionOf[mission.Reward.Weapon] = mission
	end
	local weapons = Missions.weapons(Config.Unlocked.Weapons, every, Config.Missions)

	local function rebuild(done: { [string]: boolean })
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local unlocked = Missions.weapons(Config.Unlocked.Weapons, done, Config.Missions)
		for i, id in weapons do
			local open = table.find(unlocked, id) ~= nil
			local row = K.row(list, {
				id = id,
				icon = Config.Weapons[id].Icon,
				name = Config.Weapons[id].Name,
				detail = if open then "Unlocked" else `Locked: {Missions.describe(missionOf[id])}`,
				detailKind = if open then "good" else "bad",
				height = 100,
			})
			row.LayoutOrder = i
		end
	end
	rebuild({})
	self.PlayerDataService.Missions:Observe(function(ids: { string })
		local done = {}
		for _, id in ids do
			done[id] = true
		end
		rebuild(done)
	end)

	local tile = K.tile(hud, "Weapons", {
		slot = 2,
		caption = "Weapons",
		icon = Config.Weapons.Katana.Icon,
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

return WeaponController
