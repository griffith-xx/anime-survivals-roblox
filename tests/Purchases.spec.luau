local Purchases = require("../src/ReplicatedStorage/Shared/Purchases")

local one = Purchases.grant(nil, "a")
assert(one.Tokens == 1 and Purchases.has(one, "a"), "a purchase adds a token")
assert(Purchases.grant(one, "a").Tokens == 1, "the same receipt is never granted twice")
local two = Purchases.grant(one, "b")
assert(two.Tokens == 2 and one.Tokens == 1, "a fresh table, the old one is not changed")

local used = Purchases.spend(two)
assert(used and used.Tokens == 1 and Purchases.has(used, "a"), "spending keeps the receipts")
assert(Purchases.spend(nil) == nil, "nothing to spend")
assert(Purchases.spend({ Tokens = 0, Ids = {} }) == nil, "not below zero")
assert(Purchases.refund(used).Tokens == 2, "a refund puts it back")

local many = nil
for i = 1, 150 do
	many = Purchases.grant(many, tostring(i))
end
assert(many.Tokens == 150 and #many.Ids == 100, "only the last receipts are kept")
assert(Purchases.has(many, "150") and not Purchases.has(many, "1"), "the oldest go first")

local aimed = Purchases.aim(Purchases.grant(nil, "a"), "VIP", 7)
local claimed, to = Purchases.claim(aimed, "g1", "VIP")
assert(to == 7, "a gift goes to the one aimed at")
local again = Purchases.aim(claimed, "VIP", 8)
local _, still = Purchases.claim(again, "g1", "VIP")
assert(still == 7, "a claimed receipt is not redirected by a later aim")
local _, none = Purchases.claim(nil, "g2", "VIP")
assert(none == nil, "no gift without an aim")

local finished = Purchases.done(claimed, "g1")
assert(Purchases.has(finished, "g1") and finished.Claims.g1 == nil, "a finished gift is remembered")
assert(finished.Tokens == 1 and Purchases.has(finished, "a"), "a gift leaves the tokens alone")

local given = Purchases.give(nil, "VIP")
assert(given.Passes.VIP and given.Tokens == 0, "the receiver has the pass")
assert(Purchases.grant(given, "c").Passes.VIP, "buying a revive keeps a given pass")
assert(Purchases.spend(Purchases.grant(given, "c")).Passes.VIP, "so does using one")

local allowed = Purchases.allow(given, "SecondCrest", true)
assert(allowed.Granted.SecondCrest and allowed.Passes.VIP, "a granted pass is kept apart from the gifts")
local owns = Purchases.passes(allowed)
assert(owns.VIP and owns.SecondCrest, "both count as owned")
local taken = Purchases.allow(Purchases.allow(allowed, "VIP", true), "VIP", false)
assert(Purchases.passes(taken).VIP, "taking back a grant leaves the gift that was paid for")
assert(not Purchases.passes(Purchases.allow(allowed, "SecondCrest", false)).SecondCrest, "a grant can be taken back")
assert(next(Purchases.passes(nil)) == nil, "no save, no passes")

print("Purchases ok")
