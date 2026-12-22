local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Dev = require(ReplicatedStorage.Shared.Dev)
local DevConfig = require(ServerStorage.Config.Dev)

local RateLimiter = Owl.Util.RateLimiter

-- The dev chat command /resetupgrades (owner, 2026-12-22), in the lobby and in a run, to test a run with no upgrades. Same
-- gate as /give: only the owner and the testers of ServerStorage.Config.Dev pass, checked here. It writes the saved data.
-- No TypeChecker: the method takes no arguments.
local DevUpgradeService = Owl.CreateService({
	Name = "DevUpgradeService",
	Dependencies = { "PlayerDataService" },
	Middleware = {
		Inbound = {
			RateLimiter.perPlayer(4, 1, "DevUpgradeService"),
		},
	},
	Client = {},
})

function DevUpgradeService:OwlInit()
	self.PlayerDataService = Owl.GetService("PlayerDataService")
end

-- Sets every upgrade of the caller back to level 0, with no Gold back. Returns the text to show the caller, "" for a stranger.
function DevUpgradeService.Client:ResetUpgrades(plr: Player): string
	if not Dev.allowed(plr.UserId, DevConfig.Owner, DevConfig.Testers) then
		return ""
	end
	return if self.PlayerDataService:ResetUpgrades(plr)
		then "Upgrades reset to level 0 (a run in progress keeps its stats until the next run)"
		else "Data not loaded"
end

return DevUpgradeService
