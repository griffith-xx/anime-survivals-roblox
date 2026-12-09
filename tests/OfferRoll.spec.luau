local OfferRoll = require("../src/ReplicatedStorage/Shared/OfferRoll")
local first = function(_: number)
	return 1
end
local last = function(n: number)
	return n
end

local held = { { id = "Bolt", level = 5 }, { id = "Lance", level = 2 } }
local c = OfferRoll.candidates("weapon", held, { "Bolt", "Lance", "Burst" }, 6, 5)
assert(#c == 2 and c[1].id == "Lance" and c[1].level == 3 and c[1].kind == "weapon")
assert(c[2].id == "Burst" and c[2].level == 1) -- held below max first, then new ones
c = OfferRoll.candidates("weapon", held, { "Bolt", "Lance", "Burst" }, 2, 5)
assert(#c == 1 and c[1].id == "Lance") -- slots full: upgrades only

local r = OfferRoll.roll("weapon", {}, { "A", "B", "C", "D" }, 6, 5, 3, last)
assert(#r == 3)
local seen = {}
for _, o in r do
	assert(not seen[o.id], "offers must be distinct")
	seen[o.id] = true
end
assert(#OfferRoll.roll("weapon", {}, { "A", "B" }, 6, 5, 3, first) == 2) -- fewer candidates than count
assert(#OfferRoll.roll("weapon", {}, {}, 6, 5, 3, first) == 0)

local lo = { weapons = { { id = "Bolt", level = 1 } }, items = {} }
local kind, offers = OfferRoll.round(lo, { "Bolt", "Lance" }, { "Might" }, 6, 5, 3, first)
assert(kind == "weapon" and #offers == 2) -- Bolt upgrade and Lance
kind, offers = OfferRoll.round(lo, { "Bolt", "Lance" }, { "Might" }, 6, 5, 3, last)
assert(kind == "item" and #offers == 1 and offers[1].id == "Might")

local maxed = { weapons = { { id = "Bolt", level = 5 } }, items = {} }
kind, offers = OfferRoll.round(maxed, { "Bolt" }, { "Might" }, 6, 5, 3, first)
assert(kind == "item" and #offers == 1) -- nothing to offer for weapons: the other kind (Review Focus 4)
kind, offers = OfferRoll.round(maxed, { "Bolt" }, {}, 6, 5, 3, first)
assert(kind == nil and #offers == 0)

local deep = { weapons = {}, items = { { id = "Reach", level = 6 }, { id = "Might", level = 6 } } }
local perId = function(id: string): number
	return if id == "Reach" then 8 else 5
end
local only = OfferRoll.candidates("item", deep.items, {}, 6, perId)
assert(#only == 1 and only[1].id == "Reach" and only[1].level == 7, "only Reach is below its own max of 8")
print("OfferRoll ok")
