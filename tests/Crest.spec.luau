local Crest = require("../src/ReplicatedStorage/Shared/Crest")

local tiers = {
	Order = { "Basic", "Gold", "Rainbow", "Secret" },
	Mult = { Basic = 1, Gold = 2, Rainbow = 3, Secret = 5 },
	MergeCost = 100,
}

local crests = {
	Broken = {
		Name = "Broken Crest",
		Free = true,
		Weapon = "Katana",
		Items = { Guard = 1 },
		Bonus = { damage = 0.15 },
	},
	Pistol = { Name = "Pistol Crest", Weapon = "Pistol" },
	Alpha = { Name = "Alpha", Free = true, Weapon = "Katana" },
}
local items = {
	Might = { Stat = "damage", PerLevel = 0.15, Info = "damage dealt" },
	Haste = { Stat = "cooldown", PerLevel = -0.08, Info = "weapon cooldown" },
	Guard = { Stat = "armor", PerLevel = -0.08, Info = "damage taken" },
}

local free = Crest.freeIds(crests)
assert(#free == 2 and free[1] == "Alpha" and free[2] == "Broken", "freeIds: the free rows, sorted")

local profile = Crest.newProfile(crests, tiers)
assert(profile.Crests.Alpha.Basic == 1 and profile.Crests.Broken.Basic == 1, "a new profile owns every free crest")
assert(profile.Crests.Pistol == nil, "and no other")
assert(profile.Equipped == "Alpha" and profile.EquippedTier == "Basic", "a new profile equips the first free crest")

local id, tier = Crest.resolveEquipped({ Broken = true, Pistol = true }, "Pistol", nil, crests, tiers)
assert(id == "Pistol" and tier == "Basic", "owned and known: kept")
id, tier = Crest.resolveEquipped({ Broken = true }, "Pistol", "Basic", crests, tiers)
assert(id == "Alpha" and tier == "Basic", "not owned: the first free crest")
id, tier = Crest.resolveEquipped({ Broken = true, Gone = true }, "Gone", "Basic", crests, tiers)
assert(id == "Alpha" and tier == "Basic", "removed from Config: the first free crest")
id, tier = Crest.resolveEquipped({ Broken = true }, nil, nil, crests, tiers)
assert(id == "Alpha" and tier == "Basic", "nothing equipped: the first free crest")

-- a free crest added after a player was saved still belongs to them (the profile template only fills new profiles)
assert(Crest.owns({}, "Alpha", crests), "a free crest is owned even when the saved data lacks it")
assert(Crest.owns({ Pistol = true }, "Pistol", crests), "a granted crest is owned")
assert(not Crest.owns({}, "Pistol", crests), "a crest that is not free and not granted is not owned")
assert(not Crest.owns({ Gone = true }, "Gone", crests), "an id missing from Config is never owned")
id, tier = Crest.resolveEquipped({}, "Broken", "Basic", crests, tiers)
assert(id == "Broken" and tier == "Basic", "a free crest can be equipped from old data")
assert(Crest.owns({ Pistol = { Gold = 1 } }, "Pistol", crests), "only Gold copies still own the crest")

-- copies per tier
assert(Crest.copies({ Pistol = true }, "Pistol", "Basic", crests, tiers) == 1, "an old true is one Basic copy")
assert(Crest.copies({ Pistol = true }, "Pistol", "Gold", crests, tiers) == 0, "and no Gold copy")
assert(Crest.copies({}, "Alpha", "Basic", crests, tiers) == 1, "a free crest is always one Basic copy")
assert(Crest.copies({ Alpha = { Basic = 0 } }, "Alpha", "Basic", crests, tiers) == 1, "the floor holds at 0")
assert(Crest.copies({ Pistol = { Basic = 7 } }, "Pistol", "Basic", crests, tiers) == 7, "stored copies")
assert(Crest.copies({ Gone = { Basic = 3 } }, "Gone", "Basic", crests, tiers) == 0, "an id removed from Config")

-- equipped pair
id, tier = Crest.resolveEquipped({ Pistol = { Gold = 1 } }, "Pistol", "Gold", crests, tiers)
assert(id == "Pistol" and tier == "Gold", "an owned pair is kept")
id, tier = Crest.resolveEquipped({ Pistol = { Basic = 2 } }, "Pistol", "Gold", crests, tiers)
assert(id == "Pistol" and tier == "Basic", "no Gold copy: the same crest at Basic")
id, tier = Crest.resolveEquipped({}, "Pistol", "Gold", crests, tiers)
assert(id == "Alpha" and tier == "Basic", "not owned at all: the first free crest")
id, tier = Crest.resolveEquipped({ Broken = true }, "Broken", nil, crests, tiers)
assert(id == "Broken" and tier == "Basic", "an old save with no EquippedTier")

-- give
local given = Crest.give({ Pistol = true }, "Pistol", "Basic", 1, tiers)
assert(given.Basic == 2, "an old true becomes a table and gets the copy")
local before = { Pistol = { Basic = 1 } }
Crest.give(before, "Pistol", "Gold", 1, tiers)
assert(before.Pistol.Gold == nil, "give does not change its input")
assert(Crest.give({}, "Pistol", "Gold", 1, tiers).Gold == 1, "a first copy of a tier")

-- merge
local merged, nextTier = Crest.merge({ Pistol = { Basic = 250 } }, "Pistol", "Basic", crests, tiers)
assert(merged and merged.Basic == 150 and merged.Gold == 1 and nextTier == "Gold", "100 Basic make 1 Gold")
assert(Crest.merge({ Pistol = { Basic = 99 } }, "Pistol", "Basic", crests, tiers) == nil, "99 is not enough")
assert(Crest.merge({ Pistol = { Secret = 500 } }, "Pistol", "Secret", crests, tiers) == nil, "Secret is the top")
assert(Crest.merge({ Pistol = { Basic = 100 } }, "Pistol", "Mythic", crests, tiers) == nil, "unknown tier")
assert(Crest.merge({ Gone = { Basic = 100 } }, "Gone", "Basic", crests, tiers) == nil, "unknown crest")
assert(Crest.merge({}, "Pistol", "Basic", crests, tiers) == nil, "not owned")
assert(Crest.merge({ Alpha = { Basic = 100 } }, "Alpha", "Basic", crests, tiers), "a free crest merges real copies")
assert(Crest.merge({ Alpha = { Basic = 1 } }, "Alpha", "Basic", crests, tiers) == nil, "the free floor never counts")
local once = Crest.merge({ Pistol = { Basic = 100 } }, "Pistol", "Basic", crests, tiers) :: any
assert(Crest.merge({ Pistol = once }, "Pistol", "Basic", crests, tiers) == nil, "a second merge has no copies left")
assert(Crest.nextTier("Basic", tiers) == "Gold" and Crest.nextTier("Secret", tiers) == nil, "nextTier")

-- the bonus of a tier
assert(Crest.bonusAt({ speed = 0.1 }, "Gold", tiers).speed == 0.2, "Gold doubles the bonus")
assert(Crest.bonusAt({ speed = 0.1 }, "Basic", tiers).speed == 0.1, "Basic keeps it")
assert(next(Crest.bonusAt(nil, "Gold", tiers)) == nil, "no bonus stays none")

-- what the window is given
local view = Crest.view({ Pistol = { Gold = 1, Basic = 0 }, Gone = true }, crests, tiers)
assert(view.Alpha.Basic == 1 and view.Pistol.Gold == 1 and view.Pistol.Basic == nil and view.Gone == nil, "view")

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
	tiers = tiers,
	itemSlots = 6,
	maxLevel = function(_id: string): number
		return 5
	end,
}

local function bad(change: (row: any) -> ()): boolean
	local copy = {
		Broken = {
			Name = "Broken Crest",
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

-- the tier rules of Config
local function badTiers(change: (t: any) -> ()): boolean
	local t = { Order = { "Basic", "Gold" }, Mult = { Basic = 1, Gold = 2 }, MergeCost = 100 }
	change(t)
	local r = table.clone(rules)
	r.tiers = t
	return not pcall(Crest.validate, crests, r)
end
assert(not badTiers(function() end), "good tiers pass")
assert(
	badTiers(function(t)
		t.MergeCost = 1
	end),
	"a merge cost under 2 is refused"
)
assert(
	badTiers(function(t)
		t.Mult.Gold = nil
	end),
	"a tier with no multiplier is refused"
)
assert(
	badTiers(function(t)
		t.Mult.Gold = 0
	end),
	"a multiplier of 0 is refused"
)

-- available: every starting weapon must be unlocked
assert(Crest.available(crests.Pistol, { "Pistol" }), "its weapon is unlocked")
assert(not Crest.available(crests.Pistol, { "Katana" }), "its weapon is locked")
local both = { Name = "Both", Weapon = "Blue", Weapons = { "Blue", "Red" } }
assert(Crest.available(both, { "Red", "Blue" }), "both weapons unlocked")
assert(not Crest.available(both, { "Blue" }), "one of two weapons is not enough")
assert(Crest.give({ WhipCrest = { Gold = 1 } }, "WhipCrest", "Basic", 1, tiers).Gold == 1, "give keeps the other tiers")

-- toGrant: a crest whose weapons need unlocking is given once they all are
local grantable = { Broken = crests.Broken, Pistol = crests.Pistol, Both = both }
local start = { "Katana", "Pistol" }
local function same(a: { string }, b: { string }): boolean
	return table.concat(a, ",") == table.concat(b, ",")
end
assert(same(Crest.toGrant({}, grantable, start, start), {}), "nothing unlocked beyond the start: nothing given")
assert(same(Crest.toGrant({}, grantable, { "Katana", "Pistol", "Blue" }, start), {}), "one of two weapons: not given")
assert(same(Crest.toGrant({}, grantable, { "Katana", "Pistol", "Blue", "Red" }, start), { "Both" }), "both: given")
assert(
	same(Crest.toGrant({ Both = { Basic = 0, Gold = 1 } }, grantable, { "Blue", "Red" }, start), {}),
	"owned at any tier, even 0 Basic after a merge: not given again"
)
assert(
	same(Crest.toGrant({}, grantable, { "Pistol" }, {}), { "Pistol" }),
	"a weapon not at the start counts as an unlock"
)

assert(
	Crest.describe(
		{
			Name = "A",
			Weapon = "BlastTag",
			Weapons = { "BlastTag", "Seal" },
			Items = { Magnet = 1 },
			Bonus = { damage = 0.1 },
		},
		{ BlastTag = { Name = "BlastTag", Title = "Blast Tag" }, Seal = { Name = "Seal" } },
		{ Magnet = { Name = "Magnet" }, Might = { Stat = "damage", PerLevel = 0.15, Info = "damage dealt" } }
	) == "Starts with Blast Tag and Seal and Magnet.\n+10% damage dealt",
	"the card names what a run starts with and the bonus"
)

do
	local owned = { Broken = true, Pistol = { Basic = 1, Gold = 2 } }
	local id, tier = Crest.resolveSecond(owned, "Pistol", "Gold", "Alpha", crests, tiers)
	assert(id == "Pistol" and tier == "Gold", "second: kept")
	id, tier = Crest.resolveSecond(owned, "Pistol", "Secret", "Alpha", crests, tiers)
	assert(id == "Pistol" and tier == "Basic", "second: no copy of that tier falls back to the first tier")
	assert(Crest.resolveSecond(owned, "Pistol", "Gold", "Pistol", crests, tiers) == nil, "second: not the first again")
	assert(Crest.resolveSecond(owned, "", "", "Alpha", crests, tiers) == nil, "second: none chosen")
	assert(Crest.resolveSecond(owned, nil, nil, "Alpha", crests, tiers) == nil, "second: an old save")
	assert(Crest.resolveSecond(owned, "Gone", "Basic", "Alpha", crests, tiers) == nil, "second: removed from Config")
	assert(Crest.resolveSecond({}, "Pistol", "Basic", "Alpha", crests, tiers) == nil, "second: not owned")
end

do
	local owned = { Broken = true, Pistol = { Basic = 1, Gold = 2 } }
	local function ids(held): string
		local out = {}
		for _, h in held do
			table.insert(out, `{h.id}:{h.tier}`)
		end
		return table.concat(out, ",")
	end

	local held = Crest.held(owned, "Alpha", "Basic", "Pistol", "Gold", 2, crests, tiers)
	assert(ids(held) == "Alpha:Basic,Pistol:Gold", "held: both with two slots, got " .. ids(held))
	held = Crest.held(owned, "Alpha", "Basic", "Pistol", "Gold", 1, crests, tiers)
	assert(ids(held) == "Alpha:Basic", "held: one without the pass")

	local two = { { id = "A", tier = "Basic" }, { id = "B", tier = "Basic" } }
	assert(ids(Crest.hold(two, "C", "Gold", 2)) == "B:Basic,C:Gold", "hold: the oldest leaves")
	assert(ids(Crest.hold(two, "A", "Gold", 2)) == "B:Basic,A:Gold", "hold: a held crest changes tier, not doubled")
	assert(ids(Crest.hold({ two[1] }, "B", "Basic", 2)) == "A:Basic,B:Basic", "hold: fills the free slot")
	assert(ids(Crest.hold({ two[1] }, "B", "Basic", 1)) == "B:Basic", "hold: one slot swaps")
	assert(ids(Crest.drop(two, "A")) == "B:Basic", "drop: takes it out")
	assert(ids(Crest.drop({ two[1] }, "A")) == "A:Basic", "drop: the last one stays")

	local weapons, items = Crest.starting({
		{ Weapon = "Blue", Weapons = { "Blue", "Red" }, Items = { Magnet = 1 } },
		{ Weapon = "Red", Items = { Magnet = 2 } },
	})
	assert(table.concat(weapons, ",") == "Blue,Red", "starting: every weapon once")
	assert(items.Magnet == 2, "starting: the higher item level")
end

print("Crest ok")
