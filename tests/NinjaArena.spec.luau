local NinjaArena = require("../src/ReplicatedStorage/Shared/NinjaArena")

-- The numbers of Config/Maps/Ninja.luau (that file uses Roblox types, so Lune cannot load it).
local cfg = { HalfX = 150, HalfZ = 105, Margin = 4, BandDepth = 32, Seed = 11 }

-- A seeded generator for the spec (Lune has no Random).
local function generator(seed: number): () -> number
	local state = seed
	return function()
		state = state * 16807 % 2147483647
		return state / 2147483647
	end
end

local items = NinjaArena.layout(cfg, generator(cfg.Seed))
NinjaArena.check(cfg, items) -- the owner's own checks: nothing in the arena or the spawn strip, nothing outside the wall

local houses, towers, gate, lowWall = 0, 0, 0, 0
for _, it in items do
	if string.find(it.n, "Plinth") then
		houses += 1
	elseif string.find(it.n, "TowerBase") then
		towers += 1
	elseif string.find(it.n, "GateDoor") then
		gate += 1
	elseif string.find(it.n, "Fence") then
		lowWall += 1
	end
end
assert(
	houses > 0 and towers > 0 and gate > 0 and lowWall > 0,
	`a village has houses, towers, a gate and a low wall: {houses} {towers} {gate} {lowWall}`
)

local again = NinjaArena.layout(cfg, generator(cfg.Seed))
assert(#again == #items and again[1].x == items[1].x and again[#again].z == items[#items].z, "same seed: same village")

print("NinjaArena.spec ok", #items)
