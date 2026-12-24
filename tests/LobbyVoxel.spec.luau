local LobbyVoxel = require("../src/ReplicatedStorage/Shared/LobbyVoxel")

-- Config.Lobby.Pads and PadHalf as { x, z } (that file uses Roblox types, so Lune cannot load it).
local pads, padHalf = { { -26, -92 }, { 0, -92 }, { 26, -92 } }, 6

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
-- everything inside the edge, nothing solid on the spawn, on a pad, or in front of a stall
LobbyVoxel.check(pads, padHalf, items)

local count: { [string]: number } = {}
for _, it in items do
	count[it.n] = (count[it.n] or 0) + 1
end
assert(count.StallPlinth == 4, `four stalls: {count.StallPlinth}`)
for id in cfg.Stalls do
	assert(count[`Sign_{id}`] == 1, `the {id} stall needs one sign`)
end
assert(count.BoardPanel == 2, "two leaderboards")
assert(count.PortalPillar == 2 and count.PortalLintel == 1, "a portal")
assert(count.PadFrame == #pads, "a frame under every pad")
assert(count.Hedge == nil, "no fence (owner, 2026-12-24)")
assert(count.House == 28, `a ring of houses: {count.House}`)
assert(count.PondRim == 2 and count.GazeboFloor == 2, "two ponds and two gazebos")
assert(#LobbyVoxel.grounds() == 1, "one ground, no outer plate")

local x, z = LobbyVoxel.stallPoint("Shop", 0, cfg.OpenAt)
assert(math.abs(x + 78) < 1e-9 and math.abs(z - 38) < 1e-9, "the point in front of the shop, east of the stall")
x, z = LobbyVoxel.stallPoint("Shop", 4, 4)
assert(math.abs(x + 88) < 1e-9 and math.abs(z - 34) < 1e-9, "local x runs along world -Z, local z along world +X")

-- every pad stands wholly on the terrace, under the pad's own top (0.4)
for i, p in pads do
	local covered = false
	for _, it in items do
		if
			it.n == "Path"
			and math.abs(it.x - p[1]) + padHalf <= it.sx / 2
			and math.abs(it.z - p[2]) + padHalf <= it.sz / 2
		then
			covered = true
			assert(it.y + it.sy / 2 < 0.4, "the terrace hides the pads")
		end
	end
	assert(covered, `pad {i} is not on the terrace`)
end

-- two stalls' windows never open from one spot
for a in cfg.Stalls do
	for b in cfg.Stalls do
		if a ~= b then
			local ax, az = LobbyVoxel.stallPoint(a, 0, cfg.OpenAt)
			local bx, bz = LobbyVoxel.stallPoint(b, 0, cfg.OpenAt)
			assert(math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2) > cfg.OpenRadius * 3, `{a} and {b} are too close`)
		end
	end
end

local again = LobbyVoxel.layout(pads, padHalf, generator(cfg.Seed))
assert(#again == #items and again[1].x == items[1].x and again[#again].z == items[#items].z, "same seed: same lobby")

print("LobbyVoxel.spec ok", #items)
