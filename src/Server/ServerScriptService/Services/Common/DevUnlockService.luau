local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local DevConfig = require(ServerStorage.Config.Dev)

local RateLimiter = Owl.Util.RateLimiter

-- The dev chat command /unlockall (owner, 2026-12-22), in the lobby and in a run. Only the owner of
-- ServerStorage.Config.Dev passes, not the testers, because it cannot be undone. It writes the saved data. No
-- TypeChecker: the method takes no arguments.
local DevUnlockService = Owl.CreateService({
	Name = "DevUnlockService",
	Dependencies = { "PlayerDataService" },
	Middleware = {
		Inbound = {
			RateLimiter.perPlayer(4, 1, "DevUnlockService"),
		},
	},
	Client = {},
})

function DevUnlockService:OwlInit()
	self.PlayerDataService = Owl.GetService("PlayerDataService")
end

-- Unlocks everything for the caller. Returns the text to show the caller, "" for anyone but the owner.
function DevUnlockService.Client:UnlockAll(plr: Player): string
	if plr.UserId ~= DevConfig.Owner then
		return ""
	end
	return if self.PlayerDataService:UnlockAll(plr)
		then "Unlocked every weapon, item, map and crest"
		else "Data not loaded"
end

return DevUnlockService
