local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local DevConfig = require(ServerStorage.Config.Dev)

local RateLimiter = Owl.Util.RateLimiter
local TypeChecker = Owl.Util.TypeChecker

-- The dev chat command /pass (owner, 2026-12-27), in the lobby and in a run. Only the owner of ServerStorage.Config.Dev
-- passes, not the testers, because a pass is something sold. It writes the saved data (PurchaseService:SetPass).
local DevPassService = Owl.CreateService({
	Name = "DevPassService",
	Dependencies = { "PurchaseService" },
	Middleware = {
		Inbound = {
			RateLimiter.perPlayer(4, 1, "DevPassService"),
			TypeChecker.args("string", "string", "boolean"),
		},
	},
	Client = {},
})

function DevPassService:OwlInit()
	self.PurchaseService = Owl.GetService("PurchaseService")
end

-- Gives the pass `key` to `name` ("" is the caller), or takes it back. Returns the text to show, "" for anyone but the
-- owner.
function DevPassService.Client:Pass(plr: Player, key: string, name: string, on: boolean): string
	if plr.UserId ~= DevConfig.Owner or Config.Products.Passes[key] == nil then
		return ""
	end
	return self.PurchaseService:SetPass(plr, key, name, on)
end

return DevPassService
