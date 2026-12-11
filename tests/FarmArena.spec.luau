local FarmArena = require("../src/ReplicatedStorage/Shared/FarmArena")

local cfg = { HalfX = 150, HalfZ = 105, Margin = 4, BandDepth = 40, Seed = 7 }

-- A seeded generator for the spec (Lune has no Random).
local function generator(seed: number): () -> number
	local state = seed
	return function()
		state = state * 16807 % 2147483647
		return state / 2147483647
	end
end

local items = FarmArena.layout(cfg, generator(cfg.Seed))
assert(#items > 500, `farm too sparse: {#items} items`)

local keepX, keepZ = cfg.HalfX - cfg.Margin + 10, cfg.HalfZ - cfg.Margin + 10
local outX, outZ = cfg.HalfX + cfg.BandDepth, cfg.HalfZ + cfg.BandDepth
local fences, bales, corn, landmarks = 0, 0, 0, 0
for i, it in items do
	local nearX, nearZ = math.abs(it.x) - it.sx / 2, math.abs(it.z) - it.sz / 2
	local isFence = string.find(it.n, "Fence") ~= nil
	if isFence then
		fences += 1
	else
		assert(
			nearX >= keepX - 0.01 or nearZ >= keepZ - 0.01,
			`item {i} ({it.n}) stands in the arena or the spawn strip`
		)
		-- nothing sinks into the band floor (top at -0.25); the fence stands on the arena floor (top at 0)
		assert(it.y - it.sy / 2 >= -0.25 - 0.01, `item {i} ({it.n}) is below the band floor`)
	end
	assert(
		math.abs(it.x) + it.sx / 2 <= outX + 2 and math.abs(it.z) + it.sz / 2 <= outZ + 2,
		`item {i} ({it.n}) is outside the ground`
	)
	if it.n == "Hay" then
		bales += 1
	elseif it.n == "Corn" then
		corn += 1
	elseif string.find(it.n, "Barn") or it.n == "Silo" then
		landmarks += 1
	end
end
assert(fences > 0 and bales > 0 and corn > 0 and landmarks > 0, "a farm has a fence, hay, corn, a barn and a silo")

local again = FarmArena.layout(cfg, generator(cfg.Seed))
assert(#again == #items and again[1].x == items[1].x and again[#again].z == items[#items].z, "same seed: same farm")

print("FarmArena.spec ok", #items)
