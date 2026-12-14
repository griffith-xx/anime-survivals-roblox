local LobbyShrine = require("../src/ReplicatedStorage/Shared/LobbyShrine")

-- A seeded generator for the spec (Lune has no Random).
local function generator(seed: number): () -> number
	local state = seed
	return function()
		state = state * 16807 % 2147483647
		return state / 2147483647
	end
end

local hx, hz = LobbyShrine.HalfX, LobbyShrine.HalfZ

-- Config.Lobby.Pads (12 x 12) and their torii (19 wide) are inside the walls.
for _, x in { -20, 0, 20 } do
	assert(math.abs(x) + 9.5 < hx and 28 + 6 < hz, `pad at x {x} does not fit`)
end

local patches = LobbyShrine.decorLayout(generator(2026))
assert(#patches > 50, `floor too bare: {#patches} patches`)
for i, p in patches do
	assert(math.abs(p.x) < hx and math.abs(p.z) < hz, `patch {i} is outside the walls`)
	assert(math.abs(p.x) >= 10, `patch {i} is on the path`)
	assert(p.x * p.x + (p.z - LobbyShrine.SpawnZ) ^ 2 > 64, `patch {i} is on the spawn point`)
end

local trees = LobbyShrine.sakuraLayout(generator(2026))
assert(#trees > 75, `too few sakura: {#trees}`)
for i, t in trees do
	local inside = math.abs(t.x) < hx and math.abs(t.z) < hz
	assert(not (inside and math.abs(t.x) < 16 and t.z > -18), `tree {i} is on the path`)
	assert(not (inside and math.abs(t.x) < 36 and t.z < -18 and t.z > -42), `tree {i} is on the plaza`)
	assert(math.abs(t.x) > hx + 5 or math.abs(t.z) > hz + 5 or inside, `tree {i} is in the gap round the courtyard`)
	for k = i + 1, #trees do
		assert((t.x - trees[k].x) ^ 2 + (t.z - trees[k].z) ^ 2 >= 100, `trees {i} and {k} are too close`)
	end
end

print("LobbyShrine.spec ok", #trees, #patches)
