local Evolution = require("../src/ReplicatedStorage/Shared/Evolution")
local Loadout = require("../src/ReplicatedStorage/Shared/Loadout")
local OfferRoll = require("../src/ReplicatedStorage/Shared/OfferRoll")

local cap = function(id: string): number
	return if id == "Purple"
			or id == "Cannon"
			or id == "DragonSlash"
			or id == "MoonReaper"
			or id == "ChainStorm"
			or id == "ShadowDance"
			or id == "Sanctuary"
			or id == "ChainTalisman"
		then 1
		else 5
end
local first = function(_: number): number
	return 1
end
local recipeA = { To = "Purple", Weapons = { "Blue", "Red" } }
local recipeB = { To = "Storm", Weapon = "Pistol", Item = "Haste" }

local function held(weapons, items)
	local l = { weapons = {}, items = {} }
	for _, w in weapons do
		table.insert(l.weapons, { id = w[1], level = w[2] })
	end
	for _, i in items or {} do
		table.insert(l.items, { id = i[1], level = i[2] })
	end
	return l
end

-- ready, recipe A: two weapons, both at their maximum
assert(
	Evolution.ready(held({ { "Blue", 5 }, { "Red", 5 } }), { recipeA }, cap) == recipeA,
	"Blue and Red at the maximum make recipe A ready"
)
assert(
	Evolution.ready(held({ { "Red", 5 }, { "Blue", 5 } }), { recipeA }, cap) == recipeA,
	"the order they are held in does not matter"
)
assert(Evolution.ready(held({ { "Blue", 4 }, { "Red", 5 } }), { recipeA }, cap) == nil, "Blue at 4 of 5 is not ready")
assert(Evolution.ready(held({ { "Blue", 5 } }), { recipeA }, cap) == nil, "Red missing is not ready")
assert(
	Evolution.ready(held({ { "Blue", 5 }, { "Red", 5 }, { "Purple", 1 } }), { recipeA }, cap) == nil,
	"a player who already holds Purple does not get a second one"
)

-- ready, recipe B: a weapon at its maximum and an item at any level
assert(
	Evolution.ready(held({ { "Pistol", 5 } }, { { "Haste", 1 } }), { recipeB }, cap) == recipeB,
	"Pistol at the maximum with Haste at level 1 makes recipe B ready"
)
assert(Evolution.ready(held({ { "Pistol", 5 } }), { recipeB }, cap) == nil, "the item missing is not ready")
assert(
	Evolution.ready(held({ { "Pistol", 4 } }, { { "Haste", 3 } }), { recipeB }, cap) == nil,
	"the weapon below its maximum is not ready, whatever the item"
)
assert(
	Evolution.ready(
		held({ { "Blue", 5 }, { "Red", 5 }, { "Pistol", 5 } }, { { "Haste", 2 } }),
		{ recipeA, recipeB },
		cap
	) == recipeA,
	"with two recipes ready the first in the list is returned"
)

-- apply
local l = held({ { "Katana", 2 }, { "Blue", 5 }, { "Pistol", 1 }, { "Red", 5 } }, { { "Might", 3 } })
assert(Evolution.apply(l, recipeA) == true, "recipe A applies")
assert(
	#l.weapons == 3
		and l.weapons[1].id == "Katana"
		and l.weapons[2].id == "Purple"
		and l.weapons[2].level == 1
		and l.weapons[3].id == "Pistol",
	"Purple takes the place of the first of the two, the others keep their order"
)
assert(#l.items == 1 and l.items[1].id == "Might" and l.items[1].level == 3, "the items are untouched")

l = held({ { "Pistol", 5 } }, { { "Haste", 3 } })
assert(Evolution.apply(l, recipeB) == true, "recipe B applies")
assert(#l.weapons == 1 and l.weapons[1].id == "Storm" and l.weapons[1].level == 1, "the weapon is replaced at level 1")
assert(#l.items == 1 and l.items[1].id == "Haste" and l.items[1].level == 3, "the item stays")

l = held({ { "Blue", 5 } })
assert(Evolution.apply(l, recipeA) == false, "Red missing: nothing to apply")
assert(#l.weapons == 1 and l.weapons[1].id == "Blue" and l.weapons[1].level == 5, "a failed apply changes nothing")

-- what the chest relies on
assert(#Loadout.chestRoll(held({ { "Bolt", 1 } }), cap, 0, first) == 0, "a count of 0 rolls no upgrade")
assert(#Loadout.upgradable(held({ { "Purple", 1 } }), cap) == 0, "a Purple at its maximum of 1 is not upgradable")
for _, c in OfferRoll.candidates("weapon", { { id = "Purple", level = 1 } }, { "Blue" }, 6, cap) do
	assert(c.id ~= "Purple", "a held Purple is never offered an upgrade")
end

-- usedUp: the weapons of a recipe whose result is held, however it came to be held (evolved or started with)
local function sorted(list)
	table.sort(list)
	return table.concat(list, ",")
end
assert(
	sorted(Evolution.usedUp(held({ { "Purple", 1 }, { "Pistol", 1 } }), { recipeA })) == "Blue,Red",
	"Purple held: Blue and Red are used up"
)
assert(
	#Evolution.usedUp(held({ { "Blue", 5 }, { "Red", 5 } }), { recipeA }) == 0,
	"Purple not held: nothing is used up"
)
assert(
	sorted(Evolution.usedUp(held({ { "Storm", 1 } }), { recipeA, recipeB })) == "Pistol",
	"a recipe B weapon is used up too"
)
l = held({ { "Blue", 5 }, { "Red", 5 } })
Evolution.apply(l, recipeA)
assert(sorted(Evolution.usedUp(l, { recipeA })) == "Blue,Red", "after an evolution too")

-- The real recipe B (Config.Evolutions): Pistol at its maximum plus a Clone Scroll at any level makes Cannon.
local cannon = { To = "Cannon", Weapon = "Pistol", Item = "CloneScroll" }
assert(
	Evolution.ready(held({ { "Pistol", 5 } }, { { "CloneScroll", 1 } }), { cannon }, cap) == cannon,
	"Pistol 5 with a Clone Scroll makes Cannon ready"
)
assert(
	Evolution.ready(held({ { "Pistol", 4 } }, { { "CloneScroll", 3 } }), { cannon }, cap) == nil,
	"Pistol at 4 of 5 is not ready"
)
assert(Evolution.ready(held({ { "Pistol", 5 } }), { cannon }, cap) == nil, "no Clone Scroll is not ready")
l = held({ { "Katana", 2 }, { "Pistol", 5 } }, { { "CloneScroll", 2 } })
assert(Evolution.apply(l, cannon) == true, "the Cannon recipe applies")
assert(
	l.weapons[2].id == "Cannon" and l.weapons[2].level == 1 and #l.weapons == 2,
	"Cannon takes the Pistol's slot at level 1"
)
assert(l.items[1].id == "CloneScroll" and l.items[1].level == 2, "the Clone Scroll stays, at its level")
assert(sorted(Evolution.usedUp(l, { cannon })) == "Pistol", "the Pistol is used up once Cannon is held")

-- The real recipe B for the Whip: Whip at its maximum plus a Vitality at any level makes DragonSlash.
local dragon = { To = "DragonSlash", Weapon = "Whip", Item = "Vitality" }
assert(
	Evolution.ready(held({ { "Whip", 5 } }, { { "Vitality", 1 } }), { dragon }, cap) == dragon,
	"Whip 5 with a Vitality makes DragonSlash ready"
)
assert(
	Evolution.ready(held({ { "Whip", 4 } }, { { "Vitality", 3 } }), { dragon }, cap) == nil,
	"Whip at 4 of 5 is not ready"
)
assert(Evolution.ready(held({ { "Whip", 5 } }), { dragon }, cap) == nil, "no Vitality is not ready")
l = held({ { "Whip", 5 } }, { { "Vitality", 2 } })
assert(Evolution.apply(l, dragon) == true, "the DragonSlash recipe applies")
assert(
	l.weapons[1].id == "DragonSlash" and l.items[1].id == "Vitality",
	"DragonSlash replaces the Whip, the Vitality stays"
)

-- Katana at its maximum plus a Might at any level makes MoonReaper.
local moon = { To = "MoonReaper", Weapon = "Katana", Item = "Might" }
l = held({ { "Katana", 5 } }, { { "Might", 1 } })
assert(Evolution.apply(l, moon) == true, "the MoonReaper recipe applies")
assert(l.weapons[1].id == "MoonReaper" and l.items[1].id == "Might", "MoonReaper replaces the Katana, the Might stays")

-- Lightning at its maximum plus a Haste at any level makes ChainStorm.
local storm = { To = "ChainStorm", Weapon = "Lightning", Item = "Haste" }
l = held({ { "Lightning", 5 } }, { { "Haste", 1 } })
assert(Evolution.apply(l, storm) == true, "the ChainStorm recipe applies")
assert(l.weapons[1].id == "ChainStorm" and l.items[1].id == "Haste", "ChainStorm replaces Lightning, the Haste stays")

-- Kunai Fan at its maximum plus a Swift at any level makes ShadowDance.
local dance = { To = "ShadowDance", Weapon = "KunaiFan", Item = "Swift" }
l = held({ { "KunaiFan", 5 } }, { { "Swift", 1 } })
assert(Evolution.apply(l, dance) == true, "the ShadowDance recipe applies")
assert(l.weapons[1].id == "ShadowDance" and l.items[1].id == "Swift", "ShadowDance replaces Kunai Fan, the Swift stays")

-- Seal at its maximum plus a Guard at any level makes Sanctuary.
local holy = { To = "Sanctuary", Weapon = "Seal", Item = "Guard" }
l = held({ { "Seal", 5 } }, { { "Guard", 1 } })
assert(Evolution.apply(l, holy) == true, "the Sanctuary recipe applies")
assert(l.weapons[1].id == "Sanctuary" and l.items[1].id == "Guard", "Sanctuary replaces the Seal, the Guard stays")

-- Blast Tag at its maximum plus a Magnet at any level makes ChainTalisman.
local tags = { To = "ChainTalisman", Weapon = "BlastTag", Item = "Magnet" }
l = held({ { "BlastTag", 5 } }, { { "Magnet", 1 } })
assert(Evolution.apply(l, tags) == true, "the ChainTalisman recipe applies")
assert(l.weapons[1].id == "ChainTalisman" and l.items[1].id == "Magnet", "ChainTalisman replaces Blast Tag, the Magnet stays")

-- The Index card says how a weapon or an item takes part in a recipe.
local hints = {
	{ To = "Purple", Weapons = { "Blue", "Red" } },
	{ To = "MoonReaper", Weapon = "Katana", Item = "Might" },
}
local function title(id: string): string
	return "the " .. id
end
assert(
	Evolution.hint("Katana", hints, title) == "At max level with the Might, a chest turns it into the MoonReaper.",
	"a weapon's hint names the item"
)
assert(
	Evolution.hint("Might", hints, title) == "With this, a chest turns a max level the Katana into the MoonReaper.",
	"an item's hint names the weapon"
)
assert(
	Evolution.hint("Red", hints, title) == "At max level with a max level the Blue, a chest merges them into the Purple.",
	"a merge hint names the other weapon"
)
assert(Evolution.hint("GaleRing", hints, title) == nil, "no recipe, no hint")

print("Evolution ok")
