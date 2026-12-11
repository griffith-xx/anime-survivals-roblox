local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local Dev = require(ReplicatedStorage.Shared.Dev)
local Loadout = require(ReplicatedStorage.Shared.Loadout)
local DevConfig = require(ServerStorage.Config.Dev)

local RateLimiter = Owl.Util.RateLimiter
local TypeChecker = Owl.Util.TypeChecker

-- The dev chat command /give: puts a weapon or an item in the caller's loadout. The Roblox account is the login:
-- only the owner (ServerStorage.Config.Dev, server only) passes, and the server checks it on every call, whatever the
-- client sends.
local DevService = Owl.CreateService({
	Name = "DevService",
	Dependencies = { "LoadoutService", "ChestService" },
	Middleware = {
		Inbound = {
			RateLimiter.perPlayer(4, 1, "DevService"),
			TypeChecker.args("string", "number?"),
		},
	},
	Client = {},
})

function DevService:OwlInit()
	self.LoadoutService = Owl.GetService("LoadoutService")
	self.ChestService = Owl.GetService("ChestService")
end

-- Raises the weapon or item to level (default: its maximum). Returns the text to show the caller, "" for a stranger.
function DevService.Client:Give(plr: Player, name: string, level: number?): string
	if not Dev.isOwner(plr.UserId, DevConfig.Owner) then
		return ""
	end
	local kind, id = Dev.find(name, Config.Weapons, Config.Items)
	local l = self.LoadoutService:Get(plr)
	if kind == nil or id == nil or l == nil then
		return `Unknown weapon or item: {name}`
	end
	local target = math.min(if level and level % 1 == 0 then level else math.huge, Config.maxLevel(id))
	for _ = Loadout.levelOf(l, kind, id) + 1, target do
		if not self.LoadoutService:Grant(plr, kind, id) then
			break
		end
	end
	local now = Loadout.levelOf(l, kind, id)
	return if now >= 1 then `{id} is level {now}` else `No free slot for {id}`
end

-- /chest: a treasure chest 14 studs in front of the caller, to be walked into. The text is ignored; the service's type
-- check wants a string.
function DevService.Client:Chest(plr: Player, _text: string): string
	if not Dev.isOwner(plr.UserId, DevConfig.Owner) then
		return ""
	end
	local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return "No character"
	end
	local at = root.Position + root.CFrame.LookVector * 14
	self.ChestService:Spawn(at.X, at.Z)
	return "Chest 14 studs ahead"
end

return DevService
