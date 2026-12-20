local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Crest = require(ReplicatedStorage.Shared.Crest)
local CrestBox = require(ReplicatedStorage.Shared.CrestBox)
local Config = require(ReplicatedStorage.Shared.Config)
local Loadout = require(ReplicatedStorage.Shared.Loadout)
local Mode = require(ReplicatedStorage.Shared.Mode)

-- Studio only, so a live server never trusts either source: a Studio server has no PrivateServerId, so the
-- StudioMode attribute forces a mode, else the data of a test teleport names it.
-- The teleport data of the first player: the lobby sets it, so a client cannot choose it for a reserved server.
-- shortcut: a server with no player ("Run" without Play in Studio) never starts, change this if one is needed
local function teleportData(): any
	local plr = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
	return plr:GetJoinData().TeleportData
end

local data = nil
local studioChoice = nil
if RunService:IsStudio() then
	studioChoice = workspace:GetAttribute("StudioMode")
	if studioChoice == nil then
		data = teleportData()
		studioChoice = if type(data) == "table" then data.mode else nil
	end
end

local mode = Mode.of(game.PrivateServerId, game.PrivateServerOwnerId, studioChoice)
if mode == "Run" then
	-- The map of the run (the lobby's Maps window). A Studio server forced to Run by StudioMode has no teleport: it
	-- takes the map named by the Workspace attribute StudioMap, else keeps the default. Set before Mode, so a client
	-- that sees the mode sees the map.
	if data == nil and not RunService:IsStudio() then
		data = teleportData()
	end
	if type(data) == "table" then
		Config.Run.Map = Config.pickMap(data.map)
	elseif RunService:IsStudio() then
		Config.Run.Map = Config.pickMap(workspace:GetAttribute("StudioMap"))
	end
	ReplicatedStorage:SetAttribute("Map", Config.Run.Map) -- read by ArenaController
end
ReplicatedStorage:SetAttribute("Mode", mode) -- clients load the matching controllers

Config.validate()
-- Not in Config.validate: Config is a Shared module and does not require another one.
Crest.validate(Config.Crests, {
	weapons = Config.Weapons,
	items = Config.Items,
	stats = Loadout.neutral(),
	tiers = Config.CrestTiers,
	itemSlots = Config.Loadout.ItemSlots,
	maxLevel = Config.maxLevel,
})
for _, chest in Config.CrestBox.Chests do
	CrestBox.validate(
		{ Odds = chest.Odds, Price = chest.Price, Counts = Config.CrestBox.Counts },
		Config.CrestLuck,
		Config.CrestTiers.Order
	)
end
-- A typo in the owner's lock list would leave that weapon unlocked for everyone.
for _, id in require(ServerStorage.Config.Dev).Locked do
	assert(Config.Weapons[id], `ServerStorage.Config.Dev.Locked: no weapon {id}`)
end
-- A map's enemy model that does not exist would leave every client waiting for it, so say so at start.
local enemyAssets = ReplicatedStorage.Assets.Enemies
for id, map in Config.Maps do
	local enemies = map.Enemies
	for _, name in { enemies.Shooter, table.unpack(enemies.Chasers) } do
		local folder = enemyAssets.Minions:FindFirstChild(name)
		assert(
			folder and folder:FindFirstChild(name .. "Data") and folder:FindFirstChild(name .. "Clips"),
			`Config.Maps.{id}: Assets/Enemies/Minions/{name} needs {name}Data and {name}Clips`
		)
	end
	if enemies.Shooter then
		local shooter = require(enemyAssets.Minions[enemies.Shooter][enemies.Shooter .. "Data"])
		local shot = false
		for _, box in shooter.Boxes do
			shot = shot or box[1] == enemies.ShotBone
		end
		assert(shot, `Config.Maps.{id}: {enemies.Shooter} has no part on the bone {enemies.ShotBone}`)
	end
	local boss = enemyAssets.Bosses:FindFirstChild(enemies.Boss)
	assert(
		boss and boss:FindFirstChild(enemies.Boss) and boss:FindFirstChild(enemies.Boss .. "Clips"),
		`Config.Maps.{id}: Assets/Enemies/Bosses/{enemies.Boss} needs its model and {enemies.Boss}Clips`
	)
end
assert(type(Config.Data.StoreName) == "string" and #Config.Data.StoreName > 0, "Config.Data.StoreName is empty")

-- Loaded in both modes: the lobby edits the player's data, a run reads it.
Owl.Config.Data.Backend = "ProfileStore"

Owl.AddServices(script.Parent.Services.Common)
Owl.AddServices(script.Parent.Services:FindFirstChild(mode))

-- OwlKnit 1.1.2 calls _GetPlrToken, which it never defines, for each player already in the server, and then
-- does not start (MISTAKE.md 11). Remove once the package defines it.
Owl._GetPlrToken = Owl.GetPlrToken

Owl.Start({
	GlobalMiddleware = {
		Inbound = {
			Owl.Util.RateLimiter.perPlayer(30, 1, "Global"),
		},
	},
})
	:andThen(function()
		print("Owl Server started!")
	end)
	:catch(warn)
