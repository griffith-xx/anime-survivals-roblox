local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local Dev = require(ReplicatedStorage.Shared.Dev)
local Loadout = require(ReplicatedStorage.Shared.Loadout)
local DevConfig = require(ServerStorage.Config.Dev)

local RateLimiter = Owl.Util.RateLimiter
local TypeChecker = Owl.Util.TypeChecker

-- The dev chat commands /give and /chest. The Roblox account is the login: only the owner and the testers listed in
-- ServerStorage.Config.Dev (server only) pass, and the server checks it on every call, whatever the client sends.
local DevService = Owl.CreateService({
	Name = "DevService",
	Dependencies = { "LoadoutService", "ChestService", "PickupService", "EnemyService" },
	Middleware = {
		Inbound = {
			RateLimiter.perPlayer(4, 1, "DevService"),
			TypeChecker.args("string", "number?"),
		},
	},
	Client = {},
})

local function allowed(plr: Player): boolean
	return Dev.allowed(plr.UserId, DevConfig.Owner, DevConfig.Testers)
end

function DevService:OwlInit()
	self.LoadoutService = Owl.GetService("LoadoutService")
	self.ChestService = Owl.GetService("ChestService")
	self.PickupService = Owl.GetService("PickupService")
	self.EnemyService = Owl.GetService("EnemyService")
end

-- Raises the weapon or item to level (default: its maximum). Returns the text to show the caller, "" for a stranger.
function DevService.Client:Give(plr: Player, name: string, level: number?): string
	if not allowed(plr) then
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
	if not allowed(plr) then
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

-- /pickup <Chicken|Flame|Hourglass|Vortex|Bell>: that pickup 10 studs in front of the caller, to be walked into. The name is
-- matched without regard to case.
function DevService.Client:Pickup(plr: Player, name: string): string
	if not allowed(plr) then
		return ""
	end
	local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return "No character"
	end
	local at = root.Position + root.CFrame.LookVector * 10
	for _, kind in Config.Pickups.Kinds do
		if string.lower(kind.Id) == string.lower(name) then
			self.PickupService:Spawn(kind.Id, at.X, at.Z)
			return `{kind.Id} 10 studs ahead`
		end
	end
	return `Unknown pickup: {name}`
end

-- /mini [Model]: a miniboss of that model (case ignored), or one of each model of the map's pool when none is named,
-- 25 studs in front of the caller in a row. For looking at them; they walk at the caller like any miniboss.
function DevService.Client:Mini(plr: Player, name: string): string
	if not allowed(plr) then
		return ""
	end
	local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return "No character"
	end
	local pool = Config.miniPool(Config.Maps[Config.Run.Map].Enemies)
	local picked = {}
	for _, model in pool do
		if name == "" or string.lower(model) == string.lower(name) then
			table.insert(picked, model)
		end
	end
	if #picked == 0 then
		return `Unknown model: {name}. This map has {table.concat(pool, ", ")}`
	end
	local right = root.CFrame.RightVector
	for i, model in picked do
		local at = root.Position + root.CFrame.LookVector * 25 + right * (i - (#picked + 1) / 2) * 18
		self.EnemyService:SpawnMini(model, at.X, at.Z)
	end
	return `Miniboss: {table.concat(picked, ", ")}`
end

-- /event <rush|ring>: that set piece now, on the caller.
function DevService.Client:Event(plr: Player, name: string): string
	if not allowed(plr) then
		return ""
	end
	local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return "No character"
	end
	local which = string.lower(name)
	if which ~= "rush" and which ~= "ring" then
		return "Use /event rush or /event ring"
	end
	self.EnemyService:StartSetPiece(which, root.Position.X, root.Position.Z)
	return `Set piece: {which}`
end

return DevService
