local Crest = require("../src/ReplicatedStorage/Shared/Crest")

local crests = {
	Broken = {
		Name = "Broken Crest",
		Tier = "Basic",
		Free = true,
		Weapon = "Katana",
		Items = { Guard = 1 },
		Bonus = { damage = 0.15 },
	},
	Pistol = { Name = "Pistol Crest", Tier = "Basic", Weapon = "Pistol" },
	Alpha = { Name = "Alpha", Tier = "Basic", Free = true, Weapon = "Katana" },
}
local items = {
	Might = { Stat = "damage", PerLevel = 0.15, Info = "damage dealt" },
	Haste = { Stat = "cooldown", PerLevel = -0.08, Info = "weapon cooldown" },
	Guard = { Stat = "armor", PerLevel = -0.08, Info = "damage taken" },
}

local free = Crest.freeIds(crests)
assert(#free == 2 and free[1] == "Alpha" and free[2] == "Broken", "freeIds: the free rows, sorted")

local profile = Crest.newProfile(crests)
assert(profile.Crests.Alpha == true and profile.Crests.Broken == true, "a new profile owns every free crest")
assert(profile.Crests.Pistol == nil, "and no other")
assert(profile.Equipped == "Alpha", "a new profile equips the first free crest")

assert(Crest.resolveEquipped({ Broken = true, Pistol = true }, "Pistol", crests) == "Pistol", "owned and known: kept")
assert(Crest.resolveEquipped({ Broken = true }, "Pistol", crests) == "Alpha", "not owned: the first free crest")
assert(
	Crest.resolveEquipped({ Broken = true, Gone = true }, "Gone", crests) == "Alpha",
	"removed from Config: the first free crest"
)
assert(Crest.resolveEquipped({ Broken = true }, nil, crests) == "Alpha", "nothing equipped: the first free crest")

-- a free crest added after a player was saved still belongs to them (the profile template only fills new profiles)
assert(Crest.owns({}, "Alpha", crests), "a free crest is owned even when the saved data lacks it")
assert(Crest.owns({ Pistol = true }, "Pistol", crests), "a granted crest is owned")
assert(not Crest.owns({}, "Pistol", crests), "a crest that is not free and not granted is not owned")
assert(not Crest.owns({ Gone = true }, "Gone", crests), "an id missing from Config is never owned")
assert(Crest.resolveEquipped({}, "Broken", crests) == "Broken", "a free crest can be equipped from old data")

local lines = Crest.bonusLines({ damage = 0.15 }, items)
assert(#lines == 1 and lines[1] == "+15% damage dealt", "a bonus says what it does")
lines = Crest.bonusLines({ cooldown = -0.08 }, items)
assert(#lines == 1 and lines[1] == "8% less weapon cooldown", "a negative bonus reads as less")
assert(Crest.bonusLines({ armor = -0.15 }, items)[1] == "15% less damage taken", "less damage taken")
assert(#Crest.bonusLines(nil, items) == 0, "no bonus: no lines")
assert(#Crest.bonusLines({ pickup = 0.2 }, items) == 0, "a stat no item has is skipped")

local rules = {
	weapons = { Katana = {}, Pistol = {} },
	items = { Might = {}, Guard = {} },
	stats = { damage = 1, armor = 1 },
	tiers = { "Basic", "Gold" },
	itemSlots = 6,
	maxLevel = function(_id: string): number
		return 5
	end,
}

local function bad(change: (row: any) -> ()): boolean
	local copy = {
		Broken = {
			Name = "Broken Crest",
			Tier = "Basic",
			Free = true,
			Weapon = "Katana",
			Items = { Guard = 1 },
			Bonus = { damage = 0.15 },
		},
	}
	change(copy.Broken)
	return not pcall(Crest.validate, copy, rules)
end

Crest.validate(crests, rules)
assert(not bad(function() end), "the good row passes")
assert(
	bad(function(r)
		r.Weapon = "Nope"
	end),
	"an unknown weapon is refused"
)
assert(
	bad(function(r)
		r.Items = { Nope = 1 }
	end),
	"an unknown item is refused"
)
assert(
	bad(function(r)
		r.Items = { Guard = 0 }
	end),
	"item level 0 is refused"
)
assert(
	bad(function(r)
		r.Items = { Guard = 6 }
	end),
	"an item above its max level is refused"
)
assert(
	bad(function(r)
		r.Items = { A = 1, B = 1, C = 1, D = 1, E = 1, F = 1, G = 1 }
	end),
	"more items than slots is refused"
)
assert(
	bad(function(r)
		r.Bonus = { nonsense = 0.1 }
	end),
	"a bonus on a stat that does not exist is refused"
)
assert(
	bad(function(r)
		r.Bonus = { damage = "lots" }
	end),
	"a bonus that is not a number is refused"
)
assert(
	bad(function(r)
		r.Tier = "Mythic"
	end),
	"an unknown tier is refused"
)
assert(
	bad(function(r)
		r.Free = nil
	end),
	"no free crest at all is refused"
)
assert(
	bad(function(r)
		r.Name = nil
	end),
	"a row with no Name is refused"
)

-- buying a crest with Gold: it needs a price, its weapon unlocked and enough Gold
local shop = {
	Broken = crests.Broken,
	WhipCrest = { Name = "Whip Crest", Tier = "Basic", Weapon = "Whip", Price = 300 },
	Pistol = crests.Pistol, -- no price: not for sale
}
local unlocked = { "Katana", "Whip" }
assert(Crest.buy({}, "WhipCrest", 300, shop, unlocked) == 0, "the price is taken from the Gold")
assert(Crest.buy({}, "WhipCrest", 450, shop, unlocked) == 150, "the rest is kept")
assert(Crest.buy({}, "WhipCrest", 299, shop, unlocked) == nil, "not enough Gold")
assert(Crest.buy({ WhipCrest = true }, "WhipCrest", 999, shop, unlocked) == nil, "owned already")
assert(Crest.buy({}, "WhipCrest", 999, shop, { "Katana" }) == nil, "its weapon is not unlocked")
assert(Crest.buy({}, "Broken", 999, shop, unlocked) == nil, "a free crest is not sold")
assert(Crest.buy({}, "Pistol", 999, shop, { "Pistol" }) == nil, "no price: not sold")
assert(
	Crest.buy({}, "Nope", 999, shop, unlocked) == nil and Crest.buy({}, nil, 999, shop, unlocked) == nil,
	"no such crest"
)

assert(
	bad(function(r)
		r.Price = 100
	end),
	"a free crest with a price is refused"
)
for _, price in { 0, -5, 1.5, "300" } do
	local priced =
		{ Broken = crests.Broken, Sold = { Name = "Sold", Tier = "Basic", Weapon = "Katana", Price = price } }
	assert(not pcall(Crest.validate, priced, rules), "a price is a whole number above 0")
end

print("Crest ok")
