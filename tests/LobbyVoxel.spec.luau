local LobbyVoxel = require("../src/ReplicatedStorage/Shared/LobbyVoxel")

-- Config.Lobby.Pads and PadHalf as { x, z } (that file uses Roblox types, so Lune cannot load it).
local pads, padHalf = { { -20, -28 }, { 0, -28 }, { 20, -28 } }, 6

-- A seeded generator for the spec (Lune has no Random).
local function generator(seed: number): () -> number
	local state = seed
	return function()
		state = state * 16807 % 2147483647
		return state / 2147483647
	end
end

local cfg = LobbyVoxel.Config
local items = LobbyVoxel.layout(pads, padHalf, generator(cfg.Seed))
-- everything inside the wall, nothing solid on the spawn, on the way to the pads or on a pad
LobbyVoxel.check(pads, padHalf, items)

local count: { [string]: number } = {}
for _, it in items do
	count[it.n] = (count[it.n] or 0) + 1
end
assert(count.ToriiPillar == 2 and count.Portal and count.Portal > 0, "a torii with a portal")
assert(count.StallPlinth == 2, `two stalls: {count.StallPlinth}`)
assert(count.BoardFrame == 1, "a leaderboard")
local sx, sz = LobbyVoxel.shopPoint(0, 6)
assert(math.abs(sx + 42) < 1e-9 and math.abs(sz - 30) < 1e-9, "the point in front of the shop counter, east of the stall")
sx, sz = LobbyVoxel.shopPoint(4, 4.3)
assert(math.abs(sx + 43.7) < 1e-9 and math.abs(sz - 26) < 1e-9, "local x runs along world -Z, local z along world +X")
assert(count.DummyBase == nil, "no training dummies (owner, 2026-12-16)")
assert(count.LanternBase and count.LanternBase >= 8, "stone lanterns")
assert(count.Blossom and count.Blossom > 100, "sakura")
assert(count.Bloom and count.Bloom > 100, `floor too bare: {count.Bloom} flowers`)
assert(count.PadMarker == nil, "LobbyService draws the pads, the map must not")

-- every pad stands wholly on one paved slab (the terrace)
for i, p in pads do
	local covered = false
	for _, it in items do
		if
			it.n == "PathBase"
			and math.abs(it.x - p[1]) + padHalf <= it.sx / 2
			and math.abs(it.z - p[2]) + padHalf <= it.sz / 2
		then
			covered = true
		end
	end
	assert(covered, `pad {i} is not on the terrace`)
	assert(math.abs(p[1]) + padHalf < cfg.HalfX and math.abs(p[2]) + padHalf < cfg.HalfZ, `pad {i} does not fit`)
end

-- the spawn is the middle of the plaza and the plaza is clear of anything solid and tall
for _, it in items do
	local onPlaza = (it.x - cfg.Plaza.x) ^ 2 + (it.z - cfg.Plaza.z) ^ 2 < (cfg.Plaza.r - 1) ^ 2
	assert(not (onPlaza and it.cc and it.y + it.sy / 2 > 2.2), `{it.n} stands on the plaza`)
end

local again = LobbyVoxel.layout(pads, padHalf, generator(cfg.Seed))
assert(#again == #items and again[1].x == items[1].x and again[#again].z == items[#items].z, "same seed: same lobby")

print("LobbyVoxel.spec ok", #items)
