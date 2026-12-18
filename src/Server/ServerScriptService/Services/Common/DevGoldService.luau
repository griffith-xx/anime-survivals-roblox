local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Dev = require(ReplicatedStorage.Shared.Dev)
local DevConfig = require(ServerStorage.Config.Dev)

local RateLimiter = Owl.Util.RateLimiter
local TypeChecker = Owl.Util.TypeChecker

local MAX_GOLD = 1e9 -- most one command adds

-- The dev chat command /gold <amount> (owner, 2026-12-18), in the lobby and in a run. Same gate as /give: only the owner and
-- the testers of ServerStorage.Config.Dev pass, checked here whatever the client sends. It writes the saved Gold.
local DevGoldService = Owl.CreateService({
	Name = "DevGoldService",
	Dependencies = { "PlayerDataService" },
	Middleware = {
		Inbound = {
			RateLimiter.perPlayer(4, 1, "DevGoldService"),
			TypeChecker.args("number"),
		},
	},
	Client = {},
})

function DevGoldService:OwlInit()
	self.PlayerDataService = Owl.GetService("PlayerDataService")
end

-- Adds that many Gold (a whole number from 1 to 1e9). Returns the text to show the caller, "" for a stranger.
function DevGoldService.Client:Gold(plr: Player, amount: number): string
	if not Dev.allowed(plr.UserId, DevConfig.Owner, DevConfig.Testers) then
		return ""
	end
	if amount % 1 ~= 0 or amount < 1 or amount > MAX_GOLD then
		return `Use /gold <whole number 1 to {MAX_GOLD}>`
	end
	return if self.PlayerDataService:AddGold(plr, amount) then `+{amount} Gold` else "Data not loaded"
end

return DevGoldService
