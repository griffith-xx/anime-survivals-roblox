-- Who owns which game pass (Config.Products.Passes), asked of Roblox and remembered while the player is in the server.
-- A plain module, so any Service can ask without depending on another. A "no" is not remembered, so a pass bought since
-- the last look is found. In Studio the Workspace attribute StudioPasses gives every pass.
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)

local owned: { [Player]: { [string]: boolean } } = {}

local Passes = {}

-- What is already known, without asking. Never yields.
function Passes.has(plr: Player, key: string): boolean
	return owned[plr] ~= nil and owned[plr][key] == true
end

-- Asks Roblox. Yields. A failed request is a "no" for now.
function Passes.check(plr: Player, key: string): boolean
	if Passes.has(plr, key) then
		return true
	end
	local has = RunService:IsStudio() and workspace:GetAttribute("StudioPasses") == true
	local id = Config.Products.Passes[key].Id
	if not has and id ~= 0 then
		local ok, result = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, plr.UserId, id)
		if not ok then
			warn(`[Passes] {key} of {plr.Name} could not be asked: {tostring(result)}`)
		end
		has = ok and result == true
	end
	if has and plr.Parent then
		owned[plr] = owned[plr] or {}
		owned[plr][key] = true
	end
	return has
end

-- Every pass of the player. Yields.
function Passes.load(plr: Player)
	for key in Config.Products.Passes do
		Passes.check(plr, key)
	end
end

function Passes.forget(plr: Player)
	owned[plr] = nil
end

return Passes
