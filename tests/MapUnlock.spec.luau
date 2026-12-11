local MapUnlock = require("../src/ReplicatedStorage/Shared/MapUnlock")

local maps = {
	Forest = {},
	Farm = { Unlock = { After = "Forest", Seconds = 1200 } },
}

-- a map with no Unlock is always open; another only when saved
assert(MapUnlock.isUnlocked({}, "Forest", maps), "Forest is open to a player with no saved maps")
assert(not MapUnlock.isUnlocked({}, "Farm", maps), "Farm is locked until saved")
assert(MapUnlock.isUnlocked({ Farm = true }, "Farm", maps), "a saved map is open")
assert(not MapUnlock.isUnlocked({}, "Nope", maps), "a map that does not exist is never open")

-- resolve: the pick when it exists and is open, else the default
assert(MapUnlock.resolve({}, "Farm", maps, "Forest") == "Forest", "a locked pick becomes the default")
assert(MapUnlock.resolve({ Farm = true }, "Farm", maps, "Forest") == "Farm", "an open pick stays")
assert(MapUnlock.resolve({}, 5, maps, "Forest") == "Forest", "a number is not a map")
assert(MapUnlock.resolve({}, nil, maps, "Forest") == "Forest", "nothing sent becomes the default")
assert(
	MapUnlock.resolve({ Gone = true }, "Gone", maps, "Forest") == "Forest",
	"a saved id that is not a map is ignored"
)

-- unlocksAt: the maps a run on this map can open, and after how long
local opens = MapUnlock.unlocksAt("Forest", maps)
assert(#opens == 1 and opens[1].Id == "Farm" and opens[1].Seconds == 1200, "Forest opens Farm at 1200 s")
assert(#MapUnlock.unlocksAt("Farm", maps) == 0, "nothing comes after Farm")

-- reason: what a locked row says
assert(MapUnlock.reason("Farm", maps) == "Survive 20:00 on Forest", MapUnlock.reason("Farm", maps))
assert(MapUnlock.reason("Forest", maps) == nil, "an open map has no reason")

-- validate: a chain that points at a missing map or loops stops the server
MapUnlock.validate(maps)
assert(not pcall(MapUnlock.validate, { A = { Unlock = { After = "Missing", Seconds = 1 } } }), "After must name a map")
assert(not pcall(MapUnlock.validate, {
	A = { Unlock = { After = "B", Seconds = 1 } },
	B = { Unlock = { After = "A", Seconds = 1 } },
}), "a loop of maps must be refused")

print("MapUnlock ok")
