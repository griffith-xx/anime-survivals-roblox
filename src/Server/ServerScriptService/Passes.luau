-- Who owns which game pass (Config.Products.Passes), asked of Roblox and remembered while the player is in the server.
-- A plain module, so any Service can ask without depending on another. A "no" is not remembered, so a pass bought since
-- the last look is found. A pass given as a gift or by the owner's /pass counts the same (the DataStore of purchases,
-- written by PurchaseService). In Studio the Workspace attribute StudioPasses gives every pass (true) or none (false), also to a
-- player Roblox says owns one; without the attribute Roblox is asked.
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Purchases = require(ReplicatedStorage.Shared.Purchases)

local owned: { [Player]: { [string]: boolean } } = {}
local gifts: { [Player]: { [string]: boolean } } = {} -- as read at the first ask; a gift made here is Passes.give

-- Yields. A failed read is "no gifts" for now.
local function giftsOf(plr: Player): { [string]: boolean }
	if gifts[plr] then
		return gifts[plr]
	end
	local ok, save = pcall(function()
		return DataStoreService:GetDataStore(Config.Products.StoreName):GetAsync(tostring(plr.UserId))
	end)
	if not ok then
		warn(`[Passes] gifts of {plr.Name} could not be read: {tostring(save)}`)
		return {}
	end
	local out = Purchases.passes(save)
	if plr.Parent then
		gifts[plr] = out
	end
	return out
end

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
	local forced = if RunService:IsStudio() then workspace:GetAttribute("StudioPasses") else nil
	if forced == false then
		return false -- the creator of a pass owns it, so this is the way to see the game without one
	end
	local has = forced == true or giftsOf(plr)[key] == true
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

-- A gift that has just been written to the DataStore.
function Passes.give(plr: Player, key: string)
	if plr.Parent then
		owned[plr] = owned[plr] or {}
		owned[plr][key] = true
	end
end

-- A grant has just been taken back: forgotten, so the next ask reads the save and Roblox again.
function Passes.take(plr: Player, key: string)
	if owned[plr] then
		owned[plr][key] = nil
	end
	gifts[plr] = nil
end

-- Every pass of the player. Yields.
function Passes.load(plr: Player)
	for key in Config.Products.Passes do
		Passes.check(plr, key)
	end
end

function Passes.forget(plr: Player)
	owned[plr] = nil
	gifts[plr] = nil
end

return Passes
