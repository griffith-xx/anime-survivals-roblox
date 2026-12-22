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

local start = { "Katana", "Whip", "Lightning" }
assert(table.concat(Missions.weapons(start, {}, missions), ",") == "Katana,Whip,Lightning", "new data")
local got = Missions.weapons(start, { C = true, A = true, Gone = true }, missions)
assert(table.concat(got, ",") == "Katana,Whip,Lightning,Pistol,Red", "rewards by mission id, unknown id ignored")
assert(#start == 3, "the starting list is not changed")
local kept = Missions.weapons(start, { A = true, B = true, C = true }, missions, { "Blue", "Red" })
assert(table.concat(kept, ",") == "Katana,Whip,Lightning,Pistol", "a locked reward is not offered even when saved")
assert(table.concat(Missions.locked(missions, { "Red", "Blue" }), ",") == "B,C", "the locked missions, sorted")
assert(#Missions.locked(missions, {}) == 0, "nothing locked")

assert(Missions.describe(missions.A) == "Survive 5:00", "survive text")
assert(Missions.describe(missions.B) == "Reach party level 10", "level text")
assert(Missions.describe(missions.C) == "Defeat 1000 enemies in one run", "kills text")

local rules = {
	weapons = {
		Katana = {},
		Whip = {},
		Lightning = {},
		Pistol = {},
		Blue = {},
		Red = {},
		Seal = {},
		GaleRing = {},
		FireSteps = {},
		FrostNova = {},
	},
	start = start,
	crests = { Broken = { Free = true, Weapon = "Katana" }, Pistol = { Weapon = "Pistol" } },
	items = { NoodleBowl = {}, Guard = {}, Clover = {} },
	maps = { Forest = {}, Farm = {}, Ninja = {}, Mage = {} },
	startItems = { "Guard" },
	itemUnlocks = { Clover = {} },
}
Missions.validate(missions, rules)
local function refused(row: any, crests: any?): boolean
	local r = table.clone(rules)
	r.crests = crests or rules.crests
	return not pcall(Missions.validate, { X = row }, r)
end
assert(refused({ Goal = "nope", Value = 1, Reward = { Weapon = "Blue" } }), "unknown goal")
assert(refused({ Goal = "kills", Value = 0, Reward = { Weapon = "Blue" } }), "value 0")
assert(refused({ Goal = "kills", Value = 1, Reward = { Weapon = "Nope" } }), "unknown weapon")
assert(refused({ Goal = "kills", Value = 1, Reward = { Weapon = "Katana" } }), "a starting weapon as a reward")
assert(refused(missions.A, { K = { Free = true, Weapon = "Blue" } }), "a free crest with a locked weapon")
assert(refused({ Goal = "weaponMax", Weapon = "Nope", Reward = { Weapon = "Blue" } }), "weaponMax: unknown weapon")
assert(refused({ Goal = "weaponMax", Reward = { Weapon = "Blue" } }), "weaponMax: no weapon named")
assert(refused({ Goal = "kills", Reward = { Weapon = "Blue" } }), "a goal with a number needs Value")
assert(refused({ Goal = "survive", Value = 60, Map = "Nope", Reward = { Weapon = "Blue" } }), "unknown map")
assert(refused({ Goal = "kills", Value = 60, Map = "Farm", Reward = { Weapon = "Blue" } }), "Map only on survive")
assert(refused({ Goal = "kills", Value = 1, Reward = { Item = "Nope" } }), "unknown item")
assert(refused({ Goal = "kills", Value = 1, Reward = { Item = "Guard" } }), "a starting item as a reward")
assert(refused({ Goal = "kills", Value = 1, Reward = { Item = "Clover" } }), "an item with a lifetime goal as a reward")
assert(refused({ Goal = "kills", Value = 1, Reward = { Weapon = "Blue", Item = "NoodleBowl" } }), "two rewards")
assert(refused({ Goal = "kills", Value = 1, Reward = {} }), "no reward")

local more = {
	W = { Goal = "weaponMax", Weapon = "Whip", Reward = { Weapon = "Seal" } },
	M = { Goal = "survive", Value = 1200, Map = "Farm", Reward = { Weapon = "FrostNova" } },
	I = { Goal = "survive", Value = 300, Reward = { Item = "NoodleBowl" } },
}
assert(#Missions.met(more, { survive = 299 }, { map = "Farm", maxed = {} }) == 0, "one short meets nothing")
assert(
	table.concat(Missions.met(more, { survive = 1200 }, { map = "Farm", maxed = { Whip = true } }), ",") == "I,M,W",
	"all met"
)
assert(
	table.concat(Missions.met(more, { survive = 9999 }, { map = "Forest", maxed = {} }), ",") == "I",
	"a map goal needs its map"
)
assert(
	table.concat(Missions.met(more, { survive = 300 }), ",") == "I",
	"no run context: map and weapon goals are not met"
)
assert(
	table.concat(Missions.weapons({ "Whip" }, { W = true, I = true }, more), ",") == "Whip,Seal",
	"item rewards are not weapons"
)
assert(
	table.concat(Missions.items({ I = true, W = true, Gone = true }, more), ",") == "NoodleBowl",
	"item rewards of finished missions"
)
assert(#Missions.items({}, more) == 0, "nothing finished")
local function names(id: string): string
	return ({ Whip = "Lash", Farm = "Farm" })[id] or id
end
assert(Missions.describe(more.W, names) == "Get Lash to max level in one run", "weaponMax text")
assert(Missions.describe(more.M, names) == "Survive 20:00 on Farm", "map text")
assert(Missions.describe(more.W) == "Get Whip to max level in one run", "default name is the id")
Missions.validate(more, rules)

-- The weapons at their own top level (MaxLevel differs between weapons), and those an evolution used up, so a chest that
-- evolves a weapon right after it reached its top level cannot make its mission be missed.
local function top(id: string): number
	return if id == "Short" then 3 else 5
end
local maxed = Missions.maxed({
	{ id = "DragonSlash", level = 1 },
	{ id = "Pistol", level = 4 },
	{ id = "Short", level = 3 },
	{ id = "Katana", level = 5 },
}, { "Whip" }, top)
assert(maxed.Whip and maxed.Short and maxed.Katana, "used up, or at its own top level")
assert(not maxed.Pistol and not maxed.DragonSlash, "below the top level")
assert(
	table.concat(Missions.met(more, {}, { map = "Forest", maxed = maxed }), ",") == "W",
	"weaponMax met after the evolution"
)
assert(next(Missions.maxed({}, {}, top)) == nil, "nothing held, nothing used up")

-- The real rows against the real ids (Config cannot be required in Lune).
local function set(ids: { string }): { [string]: {} }
	local out = {}
	for _, id in ids do
		out[id] = {}
	end
	return out
end
Missions.validate(real, {
	weapons = set({
		"ArcaneMissiles",
		"BlastTag",
		"Blue",
		"Cannon",
		"DragonSlash",
		"FireSteps",
		"FrostNova",
		"GaleRing",
		"Katana",
		"KunaiFan",
		"Lightning",
		"MeteorStaff",
		"Pistol",
		"PrismBeam",
		"Purple",
		"Red",
		"Seal",
		"SpiritOwl",
		"VoidOrb",
		"Whip",
	}),
	start = { "Whip", "Pistol" },
	crests = { Broken = { Free = true, Weapon = "Whip" } },
	items = set({
		"Might",
		"Haste",
		"Magnet",
		"Swift",
		"Guard",
		"Reach",
		"Insight",
		"Fortune",
		"Clover",
		"NoodleBowl",
		"CloneScroll",
		"SpiritMask",
		"Vitality",
		"WardCharm",
		"FrostAmulet",
		"PhoenixFeather",
		"ArcaneFocus",
		"SoulVial",
		"BlinkCloak",
	}),
	maps = set({ "Forest", "Farm", "Ninja", "Mage" }),
	startItems = { "Guard", "Haste", "Might", "Magnet", "Swift" },
	itemUnlocks = require("../src/ReplicatedStorage/Shared/Config/ItemUnlocks"),
})

-- a held weapon that is locked (Pistol Crest) is still upgraded
local offers = OfferRoll.candidates("weapon", { { id = "Pistol", level = 1 } }, start, 6, function()
	return 5
end)
assert(offers[1].id == "Pistol" and offers[1].level == 2, "held and locked: upgraded")

print("Missions ok")
