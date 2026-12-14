local SlotTier = require("../src/ReplicatedStorage/Shared/SlotTier")

local recipes = { { To = "Purple" } }

assert(SlotTier("Katana", 1, 5, recipes) == "low", "level 1 is low")
assert(SlotTier("Katana", 2, 5, recipes) == "low", "level 2 is low")
assert(SlotTier("Katana", 3, 5, recipes) == "high", "level 3 is high")
assert(SlotTier("Katana", 5, 5, recipes) == "max", "the top level is max")
assert(SlotTier("Reach", 5, 8, recipes) == "high", "level 5 of 8 is not max")
assert(SlotTier("Purple", 1, 1, recipes) == "evolved", "an evolved weapon beats max")

print("SlotTier.spec passed")
