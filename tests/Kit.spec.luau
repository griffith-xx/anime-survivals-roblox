local Kit = require("../src/ReplicatedStorage/Shared/Kit")

local kits = {
	Broken = {
		Name = "Broken Kit",
		Tier = "Basic",
		Free = true,
		Weapon = "Katana",
		Items = { Guard = 1 },
		Bonus = { damage = 0.15 },
	},
	Pistol = { Name = "Pistol Kit", Tier = "Basic", Weapon = "Pistol" },
	Alpha = { Name = "Alpha", Tier = "Basic", Free = true, Weapon = "Katana" },
}
local items = {
	Might = { Stat = "damage", PerLevel = 0.15 },
	Haste = { Stat = "cooldown", PerLevel = -0.08 },
	Guard = { Stat = "armor", PerLevel = -0.08 },
}

local free = Kit.freeIds(kits)
assert(#free == 2 and free[1] == "Alpha" and free[2] == "Broken", "freeIds: the free rows, sorted")

local profile = Kit.newProfile(kits)
assert(profile.Kits.Alpha == true and profile.Kits.Broken == true, "a new profile owns every free kit")
assert(profile.Kits.Pistol == nil, "and no other")
assert(profile.Equipped == "Alpha", "a new profile equips the first free kit")

assert(Kit.resolveEquipped({ Broken = true, Pistol = true }, "Pistol", kits) == "Pistol", "owned and known: kept")
assert(Kit.resolveEquipped({ Broken = true }, "Pistol", kits) == "Alpha", "not owned: the first free kit")
assert(
	Kit.resolveEquipped({ Broken = true, Gone = true }, "Gone", kits) == "Alpha",
	"removed from Config: the first free kit"
)
assert(Kit.resolveEquipped({ Broken = true }, nil, kits) == "Alpha", "nothing equipped: the first free kit")

-- a free kit added after a player was saved still belongs to them (the profile template only fills new profiles)
assert(Kit.owns({}, "Alpha", kits), "a free kit is owned even when the saved data lacks it")
assert(Kit.owns({ Pistol = true }, "Pistol", kits), "a granted kit is owned")
assert(not Kit.owns({}, "Pistol", kits), "a kit that is not free and not granted is not owned")
assert(not Kit.owns({ Gone = true }, "Gone", kits), "an id missing from Config is never owned")
assert(Kit.resolveEquipped({}, "Broken", kits) == "Broken", "a free kit can be equipped from old data")

local lines = Kit.bonusLines({ damage = 0.15 }, items)
assert(#lines == 1 and lines[1] == "+15% Might", "a damage bonus reads as Might")
lines = Kit.bonusLines({ cooldown = -0.08 }, items)
assert(#lines == 1 and lines[1] == "+8% Haste", "a negative PerLevel stat reads as a plus")
assert(#Kit.bonusLines(nil, items) == 0, "no bonus: no lines")
assert(#Kit.bonusLines({ pickup = 0.2 }, items) == 0, "a stat no item has is skipped")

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
			Name = "Broken Kit",
			Tier = "Basic",
			Free = true,
			Weapon = "Katana",
			Items = { Guard = 1 },
			Bonus = { damage = 0.15 },
		},
	}
	change(copy.Broken)
	return not pcall(Kit.validate, copy, rules)
end

Kit.validate(kits, rules)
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
	"no free kit at all is refused"
)
assert(
	bad(function(r)
		r.Name = nil
	end),
	"a row with no Name is refused"
)

print("Kit ok")
