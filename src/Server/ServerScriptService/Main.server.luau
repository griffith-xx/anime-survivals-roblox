local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Owl = require(ReplicatedStorage.OwlKnit.Owl)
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

Owl.AddServices(script.Parent.Services:FindFirstChild(mode))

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
