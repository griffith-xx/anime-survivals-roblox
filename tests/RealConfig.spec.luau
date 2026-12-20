-- Config.Crests and Config.Items as shipped (Config.validate runs only when a server starts in Studio).
local fs = require("@lune/fs")
local Crest = require("../src/ReplicatedStorage/Shared/Crest")
local Loadout = require("../src/ReplicatedStorage/Shared/Loadout")
local crests = require("../src/ReplicatedStorage/Shared/Config/Crests")
local items = require("../src/ReplicatedStorage/Shared/Config/Items")
local CrestBox = require("../src/ReplicatedStorage/Shared/CrestBox")
local crestBox = require("../src/ReplicatedStorage/Shared/Config/CrestBox")
local crestLuck = require("../src/ReplicatedStorage/Shared/Config/CrestLuck")

-- The weapon files use Color3, which Lune does not have: the ids come from the file names.
local weapons = {}
for _, file in fs.readDir("src/ReplicatedStorage/Shared/Config/Weapons") do
	weapons[file:gsub("%.luau$", "")] = {}
end

-- The numbers of Config.CrestTiers and Config.Loadout (Config/init needs Roblox, so they are repeated here).
Crest.validate(crests, {
	weapons = weapons,
	items = items,
	stats = Loadout.neutral(),
	tiers = {
		Order = { "Basic", "Gold", "Rainbow", "Secret" },
		Mult = { Basic = 1, Gold = 2, Rainbow = 3, Secret = 5 },
		MergeCost = 100,
	},
	itemSlots = 6,
	maxLevel = function(id: string): number
		local def = weapons[id] or items[id]
		return if def and def.MaxLevel then def.MaxLevel else 5
	end,
})
for id, def in items do
	assert(def.Name == id, `Config.Items.{id}: Name must be "{id}"`)
	assert(type(def.PerLevel) == "number", `Config.Items.{id}: PerLevel is a number`)
	assert((Loadout.neutral() :: any)[def.Stat] ~= nil, `Config.Items.{id}: unknown Stat {tostring(def.Stat)}`)
end
for _, chest in crestBox.Chests do
	CrestBox.validate(
		{ Odds = chest.Odds, Price = chest.Price, Counts = crestBox.Counts },
		crestLuck,
		{ "Basic", "Gold", "Rainbow", "Secret" }
	)
end
for _, id in crestBox.Order do
	assert(crestBox.Chests[id], `Config.CrestBox.Order: no chest {id}`)
end

-- Prism Beam is aimed by walking (owner, 2026-12-20): Count beams, a Turn speed, a Spread, and no Spin any more.
do
	local text = fs.readFile("src/ReplicatedStorage/Shared/Config/Weapons/PrismBeam.luau")
	assert(text:find("\n\tCount = 1,", 1, true), "PrismBeam needs Count = 1 so Clone Scroll adds beams")
	assert(text:find("\n\tTurn = ", 1, true), "PrismBeam needs a Turn speed")
	assert(text:find("\n\tSpread = ", 1, true), "PrismBeam needs a Spread angle")
	assert(not text:find("Spin", 1, true), "PrismBeam has no Spin any more")
end

print("RealConfig ok")
