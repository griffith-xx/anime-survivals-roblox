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

print("Purchases ok")
