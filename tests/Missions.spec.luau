local Missions = require("../src/ReplicatedStorage/Shared/Missions")
local OfferRoll = require("../src/ReplicatedStorage/Shared/OfferRoll")
local real = require("../src/ReplicatedStorage/Shared/Config/Missions")

local missions = {
	A = { Goal = "survive", Value = 300, Reward = { Weapon = "Pistol" } },
	B = { Goal = "level", Value = 10, Reward = { Weapon = "Blue" } },
	C = { Goal = "kills", Value = 1000, Reward = { Weapon = "Red" } },
}

assert(#Missions.met(missions, { survive = 299, level = 9, kills = 999 }) == 0, "one short meets nothing")
local met = Missions.met(missions, { survive = 300, level = 10, kills = 1000 })
assert(table.concat(met, ",") == "A,B,C", "every goal reached in one check, sorted")

local start = { "Katana", "Lance", "Lightning" }
assert(table.concat(Missions.weapons(start, {}, missions), ",") == "Katana,Lance,Lightning", "new data")
local got = Missions.weapons(start, { C = true, A = true, Gone = true }, missions)
assert(table.concat(got, ",") == "Katana,Lance,Lightning,Pistol,Red", "rewards by mission id, unknown id ignored")
assert(#start == 3, "the starting list is not changed")
local kept = Missions.weapons(start, { A = true, B = true, C = true }, missions, { "Blue", "Red" })
assert(table.concat(kept, ",") == "Katana,Lance,Lightning,Pistol", "a locked reward is not offered even when saved")
assert(table.concat(Missions.locked(missions, { "Red", "Blue" }), ",") == "B,C", "the locked missions, sorted")
assert(#Missions.locked(missions, {}) == 0, "nothing locked")

assert(Missions.describe(missions.A) == "Survive 5:00", "survive text")
assert(Missions.describe(missions.B) == "Reach party level 10", "level text")
assert(Missions.describe(missions.C) == "Defeat 1000 enemies in one run", "kills text")

local rules = {
	weapons = {
		Katana = {},
		Lance = {},
		Lightning = {},
		Pistol = {},
		Blue = {},
		Red = {},
		Seal = {},
		GaleRing = {},
		EmberSteps = {},
	},
	start = start,
	crests = { Broken = { Free = true, Weapon = "Katana" }, Pistol = { Weapon = "Pistol" } },
}
Missions.validate(missions, rules)
Missions.validate(real, rules)
local function refused(row: any, crests: any?): boolean
	return not pcall(
		Missions.validate,
		{ X = row },
		{ weapons = rules.weapons, start = start, crests = crests or rules.crests }
	)
end
assert(refused({ Goal = "nope", Value = 1, Reward = { Weapon = "Blue" } }), "unknown goal")
assert(refused({ Goal = "kills", Value = 0, Reward = { Weapon = "Blue" } }), "value 0")
assert(refused({ Goal = "kills", Value = 1, Reward = { Weapon = "Nope" } }), "unknown weapon")
assert(refused({ Goal = "kills", Value = 1, Reward = { Weapon = "Katana" } }), "a starting weapon as a reward")
assert(refused(missions.A, { K = { Free = true, Weapon = "Blue" } }), "a free crest with a locked weapon")

-- a held weapon that is locked (Pistol Crest) is still upgraded
local offers = OfferRoll.candidates("weapon", { { id = "Pistol", level = 1 } }, start, 6, function()
	return 5
end)
assert(offers[1].id == "Pistol" and offers[1].level == 2, "held and locked: upgraded")

print("Missions ok")
