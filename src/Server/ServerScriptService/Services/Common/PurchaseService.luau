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
-- 2026-12-25-daily-reward-monetization-design.md). Game passes are asked of Roblox (Passes); a pass bought for another
-- player is a developer product (docs/superpowers/specs/2026-12-26-gift-pass-design.md).
local PurchaseService = Owl.CreateService({
	Name = "PurchaseService",
	Dependencies = { "PlayerDataService", "NamepadService" },
	Middleware = {
		-- The two Property reads (MISTAKE.md 26) and the two gift methods.
		Inbound = { RateLimiter.perPlayer(8, 1, "PurchaseService") },
	},
	Client = {
		Tokens = Owl.CreateProperty(0), -- revive tokens the player holds
		Passes = Owl.CreateProperty({}), -- { [pass key] = true } of the passes they own
		Notice = Owl.CreateSignal(), -- a line to show this player: a gift sent or received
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

-- What a player sees of a pass they have just got.
function PurchaseService:_refresh(plr: Player)
	self:_publishPasses(plr)
	self.NamepadService:Tag(plr)
	self.PlayerDataService:RefreshCrests(plr)
end

-- The pass whose gift this developer product is.
local function giftKey(productId: number): string?
	for key, pass in Config.Products.Passes do
		if pass.GiftId == productId then
			return key
		end
	end
	return nil
end

-- A gift: the buyer's save fixes the receiver, the receiver's save gets the pass, then the receipt is done. Each write
-- can be repeated, so a failure part way is finished by the next delivery.
function PurchaseService:_gift(info, key: string): Enum.ProductPurchaseDecision
	local done, to = false, nil :: number?
	local ok = update(info.PlayerId, function(old)
		done = Purchases.has(old, info.PurchaseId)
		if done then
			return nil
		end
		local save
		save, to = Purchases.claim(old, info.PurchaseId, key)
		return save
	end)
	if ok and done then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	if not ok or to == nil then
		warn(`[PurchaseService] gift not given yet user={info.PlayerId} pass={key}`)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local given = update(to, function(old)
		return Purchases.give(old, key)
	end)
	local closed = given and update(info.PlayerId, function(old)
		return Purchases.done(old, info.PurchaseId)
	end)
	if not closed then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	print(`[PurchaseService] gift bought user={info.PlayerId} for={to} pass={key}`)
	local buyer, receiver = Players:GetPlayerByUserId(info.PlayerId), Players:GetPlayerByUserId(to)
	local title = Config.Products.Passes[key].Title
	if receiver then
		Passes.give(receiver, key)
		task.spawn(self._refresh, self, receiver)
		self.Client.Notice:Fire(receiver, `{if buyer then buyer.Name else "A friend"} gave you {title}!`)
	end
	if buyer then
		self.Client.Notice:Fire(buyer, `{title} sent!`)
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

-- The other players of this server, and whether each has the pass already. Yields.
function PurchaseService.Client:GiftTargets(plr: Player, key: string)
	local out = {}
	if type(key) ~= "string" or Config.Products.Passes[key] == nil then
		return out
	end
	for _, other in Players:GetPlayers() do
		if other ~= plr then
			table.insert(out, { id = other.UserId, name = other.Name, owned = Passes.check(other, key) })
		end
	end
	return out
end

-- Opens Roblox's purchase window for a gift to a player of this server. Yields. False when it cannot be given.
function PurchaseService.Client:Gift(plr: Player, key: string, userId: number): boolean
	if type(key) ~= "string" or type(userId) ~= "number" then
		return false
	end
	local pass = Config.Products.Passes[key]
	local receiver = Players:GetPlayerByUserId(userId)
	if pass == nil or pass.GiftId == 0 or receiver == nil or receiver == plr or Passes.check(receiver, key) then
		return false
	end
	-- shortcut: two gifts of one pass bought before the first is written go to the second player; queue them if seen.
	if not update(plr.UserId, function(old)
		return Purchases.aim(old, key, userId)
	end) then
		return false
	end
	MarketplaceService:PromptProductPurchase(plr, pass.GiftId)
	return true
end

-- The owner's /pass (DevPassService checks who asks): gives a pass, or takes a given one back, for a player of this
-- server; "" is the caller. Saved, so it holds in the lobby and in runs. Yields. Returns the reply.
function PurchaseService:SetPass(caller: Player, key: string, name: string, on: boolean): string
	local target: Player? = if name == "" then caller else nil
	for _, other in Players:GetPlayers() do
		if string.lower(other.Name) == string.lower(name) then
			target = other
		end
	end
	if target == nil then
		return `No player {name} in this server`
	end
	if not update(target.UserId, function(old)
		return Purchases.allow(old, key, on)
	end) then
		return "Could not be saved"
	end
	if on then
		Passes.give(target, key)
	else
		Passes.take(target, key)
	end
	local has = Passes.check(target, key) -- yields
	self:_refresh(target)
	local title = Config.Products.Passes[key].Title
	if on then
		return `{title} given to {target.Name}`
	end
	return if has then `{target.Name} still has {title} (bought, or a gift)` else `{title} taken from {target.Name}`
end

-- Receipts of developer products. "Granted" only after what was bought is written; anything else is asked again later.
function PurchaseService:_receipt(info): Enum.ProductPurchaseDecision
	local key = giftKey(info.ProductId)
	if key then
		return self:_gift(info, key)
	end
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
					self:_refresh(plr)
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
				local kept = if old then table.clone(old) else { Ids = {} }
				kept.Tokens = give -- the rest of the save, gifts too, stays
				return kept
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
