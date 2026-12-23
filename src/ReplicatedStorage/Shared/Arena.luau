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

-- Where an enemy appears: on the edge of what a player can walk (|x| <= limitX, |z| <= limitZ), `depth` studs past it,
-- in the trees. `along` (0 up to but not including 1) is how far round the edge, going once round, so a uniform
-- `along` spreads enemies over all four sides by their length, whatever the player does.
function Arena.edgeSpawn(limitX: number, limitZ: number, along: number, depth: number): (number, number)
	local t = along * 4 * (limitX + limitZ)
	if t < 2 * limitZ then
		return limitX + depth, -limitZ + t
	end
	t -= 2 * limitZ
	if t < 2 * limitX then
		return limitX - t, limitZ + depth
	end
	t -= 2 * limitX
	if t < 2 * limitZ then
		return -limitX - depth, limitZ - t
	end
	t -= 2 * limitZ
	return -limitX + t, -limitZ - depth
end

-- Where a ring of `count` enemies stands, `radius` studs round (cx, cz), as x, z pairs. A place past what an enemy may
-- stand on (limitX, limitZ) is left out: pulling it in would stack them on the wall.
function Arena.ringSpots(
	cx: number,
	cz: number,
	radius: number,
	count: number,
	limitX: number,
	limitZ: number
): { number }
	local spots: { number } = {}
	for k = 0, count - 1 do
		local angle = k / count * 2 * math.pi
		local x, z = cx + math.cos(angle) * radius, cz + math.sin(angle) * radius
		if math.abs(x) <= limitX and math.abs(z) <= limitZ then
			table.insert(spots, x)
			table.insert(spots, z)
		end
	end
	return spots
end

-- Where a horde that runs through (cx, cz) starts: rows `across` wide and `spacing` apart, the front one `distance`
-- studs out at `angle`, or toward the middle of the arena when that side has no room for it. Returns the places as x, z
-- pairs and the unit direction they run.
function Arena.rushSpots(
	cx: number,
	cz: number,
	angle: number,
	distance: number,
	count: number,
	across: number,
	spacing: number,
	limitX: number,
	limitZ: number
): ({ number }, number, number)
	local ux, uz = math.cos(angle), math.sin(angle)
	local far = distance + (math.ceil(count / across) - 1) * spacing
	local out = math.sqrt(cx * cx + cz * cz)
	if (math.abs(cx + ux * far) > limitX or math.abs(cz + uz * far) > limitZ) and out > 1e-6 then
		ux, uz = -cx / out, -cz / out
	end
	local spots: { number } = {}
	for k = 0, count - 1 do
		local back = distance + (k // across) * spacing
		local side = (k % across - (across - 1) / 2) * spacing
		table.insert(spots, cx + ux * back - uz * side)
		table.insert(spots, cz + uz * back + ux * side)
	end
	return spots, -ux, -uz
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
