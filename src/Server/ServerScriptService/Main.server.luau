local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Charm = require(ReplicatedStorage.Shared.Charm)
local Config = require(ReplicatedStorage.Shared.Config)
local Loadout = require(ReplicatedStorage.Shared.Loadout)
local Mode = require(ReplicatedStorage.Shared.Mode)

-- Studio only, so a live server never trusts either source: a Studio server has no PrivateServerId, so the
-- StudioMode attribute forces a mode, else the data of a test teleport names it.
local studioChoice = nil
if RunService:IsStudio() then
	studioChoice = workspace:GetAttribute("StudioMode")
	if studioChoice == nil then
		-- shortcut: a Studio server with no player ("Run" without Play) never starts, change this if one is needed
		local plr = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
		local data = plr:GetJoinData().TeleportData
		studioChoice = if type(data) == "table" then data.mode else nil
	end
end

local mode = Mode.of(game.PrivateServerId, game.PrivateServerOwnerId, studioChoice)
ReplicatedStorage:SetAttribute("Mode", mode) -- clients load the matching controllers

Config.validate()
-- Not in Config.validate: Config is a Shared module and does not require another one.
Charm.validate(Config.Charms, {
	weapons = Config.Weapons,
	items = Config.Items,
	stats = Loadout.neutral(),
	tiers = Config.Tiers,
	itemSlots = Config.Loadout.ItemSlots,
	maxLevel = Config.maxLevel,
})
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
