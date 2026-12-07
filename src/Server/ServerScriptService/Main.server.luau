local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Mode = require(ReplicatedStorage.Shared.Mode)

-- The StudioMode attribute is read in Studio only, so one left in the place does nothing live.
local mode = Mode.of(
	game.PrivateServerId,
	game.PrivateServerOwnerId,
	if RunService:IsStudio() then workspace:GetAttribute("StudioMode") else nil
)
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
