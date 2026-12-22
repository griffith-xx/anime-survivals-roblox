local ItemUnlocks = require("../src/ReplicatedStorage/Shared/ItemUnlocks")
local real = require("../src/ReplicatedStorage/Shared/Config/ItemUnlocks")

local rows = {
	Clover = { Stat = "chests", Value = 10 },
	Insight = { Stat = "gems", Value = 2000 },
	Fortune = { Stat = "goldSpent", Value = 500 },
}
local start = { "Guard", "Might" }

assert(table.concat(ItemUnlocks.items(start, {}, rows), ",") == "Guard,Might", "new player has the starting items")
local one = ItemUnlocks.items(start, { chests = 10, gems = 1999, goldSpent = 499 }, rows)
assert(table.concat(one, ",") == "Guard,Might,Clover", "only the goal that is reached, one short is not enough")
local all = ItemUnlocks.items(start, { chests = 11, gems = 2000, goldSpent = 9999 }, rows)
assert(table.concat(all, ",") == "Guard,Might,Clover,Fortune,Insight", "every reached goal, sorted by id")
assert(#start == 2, "the starting list is not changed")
local same = ItemUnlocks.items({ "Clover" }, { chests = 99 }, rows)
assert(#same == 1, "an item already in the starting list is not listed twice")

assert(ItemUnlocks.progress({ chests = 3 }, rows.Clover) == 3, "progress is the stat")
assert(ItemUnlocks.progress({ chests = 99 }, rows.Clover) == 10, "progress stops at the goal")
assert(ItemUnlocks.progress({}, rows.Clover) == 0, "a missing stat is 0")

assert(ItemUnlocks.describe(rows.Clover) == "Open 10 chests", "chests text")
assert(ItemUnlocks.describe(rows.Insight) == "Collect 2000 XP gems", "gems text")
assert(ItemUnlocks.describe(rows.Fortune) == "Spend 500 Gold", "goldSpent text")
assert(ItemUnlocks.describe({ Stat = "kills", Value = 3000 }) == "Defeat 3000 enemies", "kills text")

assert(ItemUnlocks.isStat("chests") and ItemUnlocks.isStat("gems") and ItemUnlocks.isStat("goldSpent"), "known stats")
assert(ItemUnlocks.isStat("kills"), "kills is a stat")
assert(ItemUnlocks.isStat("deaths"), "deaths is a stat")
assert(ItemUnlocks.describe({ Stat = "deaths", Value = 5 }) == "Fall 5 times", "deaths text")
assert(not ItemUnlocks.isStat("steps"), "an unknown stat is refused")

for id, row in real do
	assert(ItemUnlocks.isStat(row.Stat), `Config.ItemUnlocks.{id}: unknown stat {row.Stat}`)
	assert(row.Value > 0 and row.Value % 1 == 0, `Config.ItemUnlocks.{id}: Value is a whole number above 0`)
end
print("ItemUnlocks.spec ok")
