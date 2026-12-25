--!strict
-- What a player has bought and not used, without Roblox: revive tokens and the receipts that gave them
-- (docs/superpowers/specs/2026-12-25-daily-reward-monetization-design.md). A receipt is kept so that Roblox delivering it
-- again gives nothing. Every function returns a fresh table.

export type Save = { Tokens: number, Ids: { string } }

local KEEP = 100 -- receipts remembered; Roblox repeats only ones not yet answered, which are recent

local Purchases = {}

local function copy(save: Save?): Save
	return if save then { Tokens = save.Tokens, Ids = table.clone(save.Ids) } else { Tokens = 0, Ids = {} }
end

function Purchases.has(save: Save?, purchaseId: string): boolean
	return save ~= nil and table.find(save.Ids, purchaseId) ~= nil
end

function Purchases.grant(save: Save?, purchaseId: string): Save
	local out = copy(save)
	if not Purchases.has(out, purchaseId) then
		out.Tokens += 1
		table.insert(out.Ids, purchaseId)
		while #out.Ids > KEEP do
			table.remove(out.Ids, 1)
		end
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

return Purchases
