local CrestBox = require("../src/ReplicatedStorage/Shared/CrestBox")

local order = { "Basic", "Gold", "Rainbow", "Secret" }
local base = { Basic = 70, Gold = 25, Rainbow = 4.5, Secret = 0.5 }
local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-9
end

-- odds
local o = CrestBox.odds(base, order, 0)
assert(
	near(o.Basic, 70) and near(o.Gold, 25) and near(o.Rainbow, 4.5) and near(o.Secret, 0.5),
	"luck 0 keeps the base odds"
)
o = CrestBox.odds(base, order, 0.5)
assert(
	near(o.Basic, 59.5) and near(o.Gold, 33.125) and near(o.Rainbow, 6.62625) and near(o.Secret, 0.74875),
	"luck 50%"
)
o = CrestBox.odds(base, order, 1)
assert(near(o.Basic, 49) and near(o.Gold, 41.25) and near(o.Rainbow, 8.7525) and near(o.Secret, 0.9975), "luck 100%")
for _, l in { 0, 0.15, 0.5, 0.97, 1 } do
	local sum = 0
	for _, t in order do
		sum += CrestBox.odds(base, order, l)[t]
	end
	assert(near(sum, 100), `odds add up to 100 at luck {l}`)
end
o = CrestBox.odds({ Basic = 7, Gold = 2.5, Rainbow = 0.45, Secret = 0.05 }, order, 0)
assert(near(o.Basic, 70), "base odds are normalised, they need not add up to 100")

-- luck
local rules = {
	Cap = 1,
	Rows = { Maps = { Step = 0.15, Max = 3 }, Items = { Step = 0.05, Max = 4 }, Weapons = { Step = 0.07, Max = 5 } },
}
assert(near(CrestBox.luck(rules, {}), 0), "no progress, no luck")
assert(near(CrestBox.luck(rules, { Maps = 1 }), 0.15), "one step")
assert(near(CrestBox.luck(rules, { Maps = 9 }), 0.45), "steps above the most count as the most")
assert(near(CrestBox.luck(rules, { Maps = -2, Items = 2 }), 0.1), "a negative count adds nothing")
assert(near(CrestBox.luck(rules, { Maps = 3, Items = 4, Weapons = 5 }), 1), "everything together is 100%")
assert(near(CrestBox.luck(rules, { Nope = 5 }), 0), "an unknown source adds nothing")
assert(near(CrestBox.luck({ Cap = 0.3, Rows = rules.Rows }, { Maps = 3 }), 0.3), "the cap holds")

-- pool
local crests = { A = { Weapon = "Whip" }, B = { Weapon = "Pistol" }, C = { Weapon = "Locked" } }
local pool = CrestBox.pool(crests, { "Pistol", "Whip" })
assert(#pool == 2 and pool[1] == "A" and pool[2] == "B", "the pool holds the crests whose weapon is unlocked, sorted")
assert(#CrestBox.pool(crests, {}) == 0, "no weapon, no crest")
local pair = { D = { Weapon = "Blue", Weapons = { "Blue", "Red" } } }
assert(#CrestBox.pool(pair, { "Blue" }) == 0, "a crest with two weapons needs both")
assert(CrestBox.pool(pair, { "Red", "Blue" })[1] == "D", "both unlocked, it is in the pool")

-- rollMany: a scripted random
local function scripted(values: { number }): () -> number
	local i = 0
	return function()
		i += 1
		return values[i]
	end
end
local p2 = { "A", "B" }
local r = CrestBox.rollMany(1, base, order, p2, scripted({ 0.69, 0 }))
assert(r[1].Tier == "Basic" and r[1].Id == "A", "69 of 100 is Basic, the first crest")
r = CrestBox.rollMany(1, base, order, p2, scripted({ 0.7, 0.99 }))
assert(r[1].Tier == "Gold" and r[1].Id == "B", "70 of 100 is Gold, the last crest")
r = CrestBox.rollMany(1, base, order, p2, scripted({ 0.95, 0 }))
assert(r[1].Tier == "Rainbow", "95 of 100 is Rainbow")
r = CrestBox.rollMany(1, base, order, p2, scripted({ 0.995, 0 }))
assert(r[1].Tier == "Secret", "99.5 of 100 is Secret")
r = CrestBox.rollMany(1, base, order, p2, scripted({ 0.9999999, 0.9999999 }))
assert(r[1].Tier == "Secret" and r[1].Id == "B", "the top of the range stays inside")
assert(#CrestBox.rollMany(10, base, order, p2, math.random) == 10, "ten boxes give ten results")

-- stamp
local added = {}
assert(CrestBox.stamp(added, 0, "Gun", "Basic") == 1 and added["Gun:Basic"] == 1, "the first stamp is 1")
assert(CrestBox.stamp(added, 1, "Starter", "Gold") == 2 and added["Starter:Gold"] == 2, "the next one is 2")
assert(
	CrestBox.stamp(added, 2, "Gun", "Basic") == 3 and added["Gun:Basic"] == 3,
	"a crest added again takes the newest stamp"
)

-- group
local results = {
	{ Id = "Gun", Tier = "Gold" },
	{ Id = "Starter", Tier = "Basic" },
	{ Id = "Gun", Tier = "Gold" },
	{ Id = "Starter", Tier = "Gold" },
	{ Id = "Gun", Tier = "Basic" },
}
local g =
	CrestBox.group(results, { ["Gun:Gold"] = 5, ["Starter:Basic"] = 2, ["Starter:Gold"] = 7, ["Gun:Basic"] = 3 }, order)
assert(#g == 4, "one group for each different crest and tier")
assert(g[1].Id == "Starter" and g[1].Tier == "Gold" and g[1].N == 1, "highest tier first, the newest first inside it")
assert(g[2].Id == "Gun" and g[2].Tier == "Gold" and g[2].N == 2, "a crest rolled twice is one group of 2")
assert(
	g[3].Id == "Gun" and g[3].Tier == "Basic" and g[4].Id == "Starter" and g[4].Tier == "Basic",
	"then Basic, newest first"
)
g = CrestBox.group({ { Id = "B", Tier = "Basic" }, { Id = "A", Tier = "Basic" } }, {}, order)
assert(g[1].Id == "A" and g[2].Id == "B", "no stamps: by id")
g = CrestBox.group({ { Id = "A", Tier = "Basic" }, { Id = "B", Tier = "Basic" } }, { ["B:Basic"] = 4 }, order)
assert(g[1].Id == "B", "a missing stamp sorts last")

-- validate
local box = { Odds = base, Price = 300, Counts = { 1, 10 } }
CrestBox.validate(box, rules, order)
for name, bad in
	{
		["odds not 100"] = {
			Odds = { Basic = 70, Gold = 25, Rainbow = 4.5, Secret = 1 },
			Price = 300,
			Counts = { 1, 10 },
		},
		["a tier missing"] = { Odds = { Basic = 70, Gold = 30 }, Price = 300, Counts = { 1, 10 } },
		["price 0"] = { Odds = base, Price = 0, Counts = { 1, 10 } },
		["price 1.5"] = { Odds = base, Price = 1.5, Counts = { 1, 10 } },
		["no counts"] = { Odds = base, Price = 300, Counts = {} },
		["count 2.5"] = { Odds = base, Price = 300, Counts = { 2.5 } },
	}
do
	assert(not pcall(CrestBox.validate, bad, rules, order), `validate must refuse: {name}`)
end
assert(
	not pcall(
		CrestBox.validate,
		box,
		{ Cap = 1, Rows = { Maps = { Step = 0.1, Max = 3 }, Nope = { Step = 0.1, Max = 1 } } },
		order
	),
	"validate must refuse an unknown luck source"
)
assert(not pcall(CrestBox.validate, box, { Cap = 0, Rows = rules.Rows }, order), "validate must refuse a cap of 0")
print("CrestBox ok")
