--!strict
-- What a player has bought and not used, without Roblox: revive tokens and the receipts that gave them
-- (docs/superpowers/specs/2026-12-25-daily-reward-monetization-design.md), and passes given as gifts
-- (docs/superpowers/specs/2026-12-26-gift-pass-design.md). A receipt is kept so that Roblox delivering it again gives
-- nothing. Every function returns a fresh table.

export type Save = {
	Tokens: number,
	Ids: { string },
	Passes: { [string]: boolean }?, -- pass key -> given to this player
	Granted: { [string]: boolean }?, -- pass key -> from the owner's /pass, apart from gifts so it can be taken back
	Gifting: { [string]: number }?, -- pass key -> the UserId the gift being bought is for
	Claims: { [string]: number }?, -- receipt -> the UserId it gives to, until that is written
}

local KEEP = 100 -- receipts remembered; Roblox repeats only ones not yet answered, which are recent

local Purchases = {}

local function copy(save: Save?): Save
	if save == nil then
		return { Tokens = 0, Ids = {} }
	end
	local out = table.clone(save)
	out.Ids = table.clone(save.Ids)
	out.Passes = save.Passes and table.clone(save.Passes)
	out.Granted = save.Granted and table.clone(save.Granted)
	out.Gifting = save.Gifting and table.clone(save.Gifting)
	out.Claims = save.Claims and table.clone(save.Claims)
	return out
end

local function remember(save: Save, purchaseId: string)
	table.insert(save.Ids, purchaseId)
	while #save.Ids > KEEP do
		table.remove(save.Ids, 1)
	end
end

function Purchases.has(save: Save?, purchaseId: string): boolean
	return save ~= nil and table.find(save.Ids, purchaseId) ~= nil
end

function Purchases.grant(save: Save?, purchaseId: string): Save
	local out = copy(save)
	if not Purchases.has(out, purchaseId) then
		out.Tokens += 1
		remember(out, purchaseId)
	end
	return out
end

-- The save after one token is used, or nil when there is none.
function Purchases.spend(save: Save?): Save?
	if save == nil or save.Tokens < 1 then
		return nil
	end
	local out = copy(save)
	out.Tokens -= 1
	return out
end

function Purchases.refund(save: Save?): Save
	local out = copy(save)
	out.Tokens += 1
	return out
end

-- The buyer's save: who the pass they are about to buy as a gift is for.
function Purchases.aim(save: Save?, key: string, userId: number): Save
	local out = copy(save)
	local gifting = out.Gifting or {}
	gifting[key] = userId
	out.Gifting = gifting
	return out
end

-- The buyer's save and who this receipt gives to, fixed at its first delivery so a later gift cannot redirect it.
-- nil when no one was aimed at.
function Purchases.claim(save: Save?, purchaseId: string, key: string): (Save, number?)
	local out = copy(save)
	local claims = out.Claims or {}
	local userId = claims[purchaseId] or (out.Gifting and out.Gifting[key])
	claims[purchaseId] = userId
	out.Claims = claims
	return out, userId
end

-- The receiver's save with the pass.
function Purchases.give(save: Save?, key: string): Save
	local out = copy(save)
	local passes = out.Passes or {}
	passes[key] = true
	out.Passes = passes
	return out
end

-- The save with a pass granted or no longer granted (the owner's /pass). A gift is not touched.
function Purchases.allow(save: Save?, key: string, on: boolean): Save
	local out = copy(save)
	local granted = out.Granted or {}
	granted[key] = if on then true else nil
	out.Granted = granted
	return out
end

-- Every pass the save gives: gifts and grants.
function Purchases.passes(save: Save?): { [string]: boolean }
	local out: { [string]: boolean } = {}
	if save then
		for _, list in { save.Passes or {}, save.Granted or {} } do
			for key, has in list do
				out[key] = has or nil
			end
		end
	end
	return out
end

-- The buyer's save once the gift is written: the receipt is remembered and its claim is over.
function Purchases.done(save: Save?, purchaseId: string): Save
	local out = copy(save)
	if out.Claims then
		out.Claims[purchaseId] = nil
	end
	if not Purchases.has(out, purchaseId) then
		remember(out, purchaseId)
	end
	return out
end

return Purchases
