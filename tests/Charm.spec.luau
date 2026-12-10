local Charm = require("../src/ReplicatedStorage/Shared/Charm")

local charms = {
	Broken = {
		Name = "Broken Charm",
		Tier = "Basic",
		Free = true,
		Weapon = "Katana",
		Items = { Guard = 1 },
		Bonus = { damage = 0.15 },
	},
	Pistol = { Name = "Pistol Charm", Tier = "Basic", Weapon = "Pistol" },
	Alpha = { Name = "Alpha", Tier = "Basic", Free = true, Weapon = "Katana" },
}
local items = {
	Might = { Stat = "damage", PerLevel = 0.15 },
	Haste = { Stat = "cooldown", PerLevel = -0.08 },
	Guard = { Stat = "armor", PerLevel = -0.08 },
}

local free = Charm.freeIds(charms)
assert(#free == 2 and free[1] == "Alpha" and free[2] == "Broken", "freeIds: the free rows, sorted")

local profile = Charm.newProfile(charms)
assert(profile.Charms.Alpha == true and profile.Charms.Broken == true, "a new profile owns every free charm")
assert(profile.Charms.Pistol == nil, "and no other")
assert(profile.Equipped == "Alpha", "a new profile equips the first free charm")

assert(Charm.resolveEquipped({ Broken = true, Pistol = true }, "Pistol", charms) == "Pistol", "owned and known: kept")
assert(Charm.resolveEquipped({ Broken = true }, "Pistol", charms) == "Alpha", "not owned: the first free charm")
assert(
	Charm.resolveEquipped({ Broken = true, Gone = true }, "Gone", charms) == "Alpha",
	"removed from Config: the first free charm"
)
assert(Charm.resolveEquipped({ Broken = true }, nil, charms) == "Alpha", "nothing equipped: the first free charm")

-- a free charm added after a player was saved still belongs to them (the profile template only fills new profiles)
assert(Charm.owns({}, "Alpha", charms), "a free charm is owned even when the saved data lacks it")
assert(Charm.owns({ Pistol = true }, "Pistol", charms), "a granted charm is owned")
assert(not Charm.owns({}, "Pistol", charms), "a charm that is not free and not granted is not owned")
assert(not Charm.owns({ Gone = true }, "Gone", charms), "an id missing from Config is never owned")
assert(Charm.resolveEquipped({}, "Broken", charms) == "Broken", "a free charm can be equipped from old data")

local lines = Charm.bonusLines({ damage = 0.15 }, items)
assert(#lines == 1 and lines[1] == "+15% Might", "a damage bonus reads as Might")
lines = Charm.bonusLines({ cooldown = -0.08 }, items)
assert(#lines == 1 and lines[1] == "+8% Haste", "a negative PerLevel stat reads as a plus")
assert(#Charm.bonusLines(nil, items) == 0, "no bonus: no lines")
assert(#Charm.bonusLines({ pickup = 0.2 }, items) == 0, "a stat no item has is skipped")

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
			Name = "Broken Charm",
			Tier = "Basic",
			Free = true,
			Weapon = "Katana",
			Items = { Guard = 1 },
			Bonus = { damage = 0.15 },
		},
	}
	change(copy.Broken)
	return not pcall(Charm.validate, copy, rules)
end

Charm.validate(charms, rules)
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
	"no free charm at all is refused"
)
assert(
	bad(function(r)
		r.Name = nil
	end),
	"a row with no Name is refused"
)

print("Charm ok")
