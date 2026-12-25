local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local Purchases = require(ReplicatedStorage.Shared.Purchases)
local Passes = require(ServerScriptService.Passes)

local RateLimiter = Owl.Util.RateLimiter

-- Robux purchases, in the lobby and in a run (Roblox may deliver a receipt on any server). Revive tokens and the
-- receipts that gave them are in a DataStore of their own and not in the profile: a receipt is answered "granted" only
-- once the write has succeeded, and OwlData cannot say whether a save has (docs/superpowers/specs/
-- 2026-12-25-daily-reward-monetization-design.md). Game passes are asked of Roblox (Passes).
local PurchaseService = Owl.CreateService({
	Name = "PurchaseService",
	Dependencies = { "PlayerDataService", "NamepadService" },
	Middleware = {
		-- No Client method: only the two Property reads (MISTAKE.md 26).
		Inbound = { RateLimiter.perPlayer(8, 1, "PurchaseService") },
	},
	Client = {
		Tokens = Owl.CreateProperty(0), -- revive tokens the player holds
		Passes = Owl.CreateProperty({}), -- { [pass key] = true } of the passes they own
	},
})

-- Module level: player hooks run before OwlInit (MISTAKE.md 3).
local tokens: { [Player]: number } = {}
local boughtRevive: { (Player) -> () } = {} -- called for a new revive receipt of a player in this server
local store: DataStore? = nil

local function userKey(userId: number): string
	return tostring(userId)
end

-- Changes a player's save in one write. False when the DataStore could not be written; nil from `change` writes nothing.
local function update(userId: number, change: (Purchases.Save?) -> Purchases.Save?): (boolean, Purchases.Save?)
	local ok, result = pcall(function()
		store = store or DataStoreService:GetDataStore(Config.Products.StoreName)
		return (store :: DataStore):UpdateAsync(userKey(userId), change)
	end)
	if not ok then
		warn(`[PurchaseService] user={userId} could not be saved: {tostring(result)}`)
		return false, nil
	end
	return true, result
end

function PurchaseService:OwlInit()
	self.PlayerDataService = Owl.GetService("PlayerDataService")
	self.NamepadService = Owl.GetService("NamepadService")
end

function PurchaseService:_publishTokens(plr: Player, count: number)
	if plr.Parent then
		tokens[plr] = count
		self.Client.Tokens:SetFor(plr, count)
	end
end

function PurchaseService:_publishPasses(plr: Player)
	local owned = {}
	for key in Config.Products.Passes do
		owned[key] = Passes.has(plr, key) or nil
	end
	self.Client.Passes:SetFor(plr, owned)
end

-- Receipts of developer products. "Granted" only after the token is written; anything else is asked again later.
function PurchaseService:_receipt(info): Enum.ProductPurchaseDecision
	if info.ProductId ~= Config.Products.Revive.ProductId then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local new = false
	local ok, save = update(info.PlayerId, function(old)
		new = not Purchases.has(old, info.PurchaseId)
		return Purchases.grant(old, info.PurchaseId)
	end)
	if not ok or save == nil then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	print(`[PurchaseService] revive bought user={info.PlayerId} new={new}`)
	local plr = Players:GetPlayerByUserId(info.PlayerId)
	if plr then
		self:_publishTokens(plr, save.Tokens)
		if new then
			for _, hook in boughtRevive do
				task.spawn(hook, plr)
			end
		end
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

-- The event alone is not trusted (a client can fire it): Roblox is asked whether the pass is owned, a few times, since
-- the answer can lag behind the purchase.
function PurchaseService:_passBought(plr: Player, id: number)
	for key, pass in Config.Products.Passes do
		if pass.Id == id and id ~= 0 then
			for _, wait in { 0, 3, 10 } do
				task.wait(wait)
				if plr.Parent == nil then
					return
				end
				if Passes.check(plr, key) then
					self:_publishPasses(plr)
					self.NamepadService:Tag(plr)
					self.PlayerDataService:RefreshCrests(plr)
					print(`[PurchaseService] pass bought user={plr.UserId} pass={key}`)
					return
				end
			end
		end
	end
end

function PurchaseService:OwlStart()
	MarketplaceService.ProcessReceipt = function(info)
		return self:_receipt(info)
	end
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(plr, id, bought)
		if bought then
			self:_passBought(plr, id)
		end
	end)
end

function PurchaseService:OwlOnPlayerAdded(plr: Player)
	task.spawn(function()
		Passes.load(plr)
		if plr.Parent == nil then
			return
		end
		self:_publishPasses(plr)
		-- Studio only: that many revive tokens, so a revive can be tried with no product.
		local give = if RunService:IsStudio() then workspace:GetAttribute("StudioReviveTokens") else nil
		local ok, save
		if type(give) == "number" then
			ok, save = update(plr.UserId, function(old)
				return { Tokens = give, Ids = if old then old.Ids else {} }
			end)
		else
			ok, save = pcall(function()
				store = store or DataStoreService:GetDataStore(Config.Products.StoreName)
				return (store :: DataStore):GetAsync(userKey(plr.UserId))
			end)
		end
		if ok then
			self:_publishTokens(plr, if save then save.Tokens else 0)
		end
	end)
end

function PurchaseService:OwlOnPlayerRemoving(plr: Player)
	tokens[plr] = nil
	Passes.forget(plr)
end

-- Revive tokens held, 0 until they have been read.
function PurchaseService:Tokens(plr: Player): number
	return tokens[plr] or 0
end

-- Uses one token. Yields. False when there is none or it could not be written.
function PurchaseService:Spend(plr: Player): boolean
	local spent = false
	local ok, save = update(plr.UserId, function(old)
		local after = Purchases.spend(old)
		spent = after ~= nil
		return after
	end)
	if not ok or not spent or save == nil then
		return false
	end
	self:_publishTokens(plr, save.Tokens)
	return true
end

-- Gives back a token that was spent for nothing. Yields.
function PurchaseService:Refund(plr: Player)
	local ok, save = update(plr.UserId, Purchases.refund)
	if ok and save then
		self:_publishTokens(plr, save.Tokens)
	end
end

function PurchaseService:OnReviveBought(hook: (Player) -> ())
	table.insert(boughtRevive, hook)
end

return PurchaseService
