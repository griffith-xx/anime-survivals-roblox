local OfferRoll = require("../src/ReplicatedStorage/Shared/OfferRoll")
local first = function(_: number)
	return 1
end
local last = function(n: number)
	return n
end

local held = { { id = "Bolt", level = 5 }, { id = "Whip", level = 2 } }
local c = OfferRoll.candidates("weapon", held, { "Bolt", "Whip", "Burst" }, 6, 5)
assert(#c == 2 and c[1].id == "Whip" and c[1].level == 3 and c[1].kind == "weapon")
assert(c[2].id == "Burst" and c[2].level == 1) -- held below max first, then new ones
c = OfferRoll.candidates("weapon", held, { "Bolt", "Whip", "Burst" }, 2, 5)
assert(#c == 1 and c[1].id == "Whip") -- slots full: upgrades only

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
local kind, offers = OfferRoll.round(lo, { "Bolt", "Whip" }, { "Might" }, 6, 5, 3, first)
assert(kind == "weapon" and #offers == 2) -- Bolt upgrade and Whip
kind, offers = OfferRoll.round(lo, { "Bolt", "Whip" }, { "Might" }, 6, 5, 3, last)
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
-- Banish and Reroll
local mine = { { id = "Whip", level = 1 } }
local banned = OfferRoll.candidates("weapon", mine, { "A", "Whip" }, 6, 5, { A = true, Whip = true })
assert(#banned == 1 and banned[1].id == "Whip", "a banished id is not offered as new, a held one still levels")
local fresh = OfferRoll.roll("weapon", {}, { "A", "B", "C", "D" }, 6, 5, 3, first, nil, { A = true, B = true })
assert(#fresh == 3 and fresh[1].id ~= "A" and fresh[1].id ~= "B", "the ones just shown come last")
assert(fresh[2].id ~= fresh[1].id and (fresh[3].id == "A" or fresh[3].id == "B"), "and only fill what is left")

local shown = { { kind = "weapon", id = "A", level = 1 }, { kind = "weapon", id = "B", level = 1 } }
local all = OfferRoll.candidates("weapon", {}, { "A", "B", "C" }, 6, 5)
local swapped = OfferRoll.replace(shown, 1, all, first)
assert(#swapped == 2 and swapped[1].id == "C" and swapped[2].id == "B", "another candidate takes its card")
local dropped = OfferRoll.replace(shown, 1, OfferRoll.candidates("weapon", {}, { "A", "B" }, 6, 5), first)
assert(#dropped == 1 and dropped[1].id == "B", "with none left the card goes")
assert(#shown == 2 and shown[1].id == "A", "the offers passed in are not changed")

print("OfferRoll ok")
