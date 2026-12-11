--!strict
-- Rules of a closed arena (the forest map): where spawns may stand and where its trees go. Plain numbers only,
-- so a Lune spec can run it (tests/Arena.spec).
local Arena = {}

export type Tree = { x: number, z: number, scale: number, band: boolean }
export type ArenaMap = {
	HalfX: number,
	HalfZ: number,
	Margin: number,
	Trees: { BandDepth: number, Spacing: number, Scatter: number, ClearRadius: number, Seed: number },
}

-- Where an enemy appears: in the trees, outside what a player can walk (|x| <= limitX, |z| <= limitZ). A point inside
-- is pushed out through the nearest wall, to `depth` studs past it; a point already outside stays. Either way it ends no
-- further than `maxOut` studs past the limit, so it is never far out in the empty ground behind the trees.
function Arena.spawnOutside(
	x: number,
	z: number,
	limitX: number,
	limitZ: number,
	depth: number,
	maxOut: number
): (number, number)
	if math.abs(x) <= limitX and math.abs(z) <= limitZ then
		local toEast, toWest, toSouth, toNorth = limitX - x, x + limitX, limitZ - z, z + limitZ
		local nearest = math.min(toEast, toWest, toSouth, toNorth)
		if nearest == toEast then
			x = limitX + depth
		elseif nearest == toWest then
			x = -limitX - depth
		elseif nearest == toSouth then
			z = limitZ + depth
		else
			z = -limitZ - depth
		end
	end
	return math.clamp(x, -(limitX + maxOut), limitX + maxOut), math.clamp(z, -(limitZ + maxOut), limitZ + maxOut)
end

-- Park-Miller: a seeded generator that does not touch math.random's global state.
local function generator(seed: number): () -> number
	local state = math.max(1, math.floor(seed) % 2147483647)
	local function nextValue(): number
		state = state * 16807 % 2147483647
		return state / 2147483647
	end
	nextValue()
	nextValue()
	return nextValue
end

-- The point `t` studs along the perimeter of the rectangle of half sizes (a, b), going round once.
local function onPerimeter(a: number, b: number, t: number): (number, number)
	if t < 2 * b then
		return a, -b + t
	end
	t -= 2 * b
	if t < 2 * a then
		return a - t, b
	end
	t -= 2 * a
	if t < 2 * b then
		return -a, b - t
	end
	t -= 2 * b
	return -a + t, -b
end

-- Every tree of the map, from its seed: a band of Trees.BandDepth studs round the outside of the arena,
-- laid in rectangular layers one Spacing apart, and Trees.Scatter trees inside it, away from the spawn point.
function Arena.treePositions(map: ArenaMap): { Tree }
	local cfg = map.Trees
	local random = generator(cfg.Seed)
	local trees: { Tree } = {}

	local d = cfg.Spacing / 2
	while d < cfg.BandDepth do
		local a, b = map.HalfX + d, map.HalfZ + d
		local perimeter = 4 * (a + b)
		local count = math.ceil(perimeter / cfg.Spacing)
		for i = 0, count - 1 do
			local x, z = onPerimeter(a, b, i / count * perimeter)
			table.insert(trees, {
				x = x + (random() * 2 - 1) * 0.3 * cfg.Spacing,
				z = z + (random() * 2 - 1) * 0.3 * cfg.Spacing,
				scale = 0.8 + random() * 0.5,
				band = true,
			})
		end
		d += cfg.Spacing
	end

	local limitX, limitZ = map.HalfX - map.Margin, map.HalfZ - map.Margin
	for _ = 1, cfg.Scatter do
		local x, z
		repeat
			x, z = (random() * 2 - 1) * limitX, (random() * 2 - 1) * limitZ
		until x * x + z * z >= cfg.ClearRadius * cfg.ClearRadius
		table.insert(trees, { x = x, z = z, scale = 0.8 + random() * 0.5, band = false })
	end
	return trees
end

return Arena
