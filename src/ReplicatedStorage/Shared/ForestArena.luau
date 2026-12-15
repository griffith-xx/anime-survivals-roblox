--!strict
-- The forest arena: an open fighting floor with flowers, grass and rocks on it, one loose row of round trees round it
-- and two rows of pines behind (from the owner's new forest, 2026-12-14). layout() and decorLayout() are plain maths so
-- a Lune spec can run them (tests/ForestArena.spec); build() needs Roblox. Made by MapService when a run starts.
-- The floor of the arena is at y = 0, as the enemy, gem and coffin heights assume (the band and the ground past it are
-- a little lower, so no two tops are on the same plane). X is east, Z is south.
local ForestArena = {}

-- off = studs outside the walkable edge, step = spacing along the side. The first is past the enemy spawn strip.
local ROWS = {
	{ off = 16, step = 24, hMin = 16, hMax = 26, pine = false },
	{ off = 45, step = 13, hMin = 28, hMax = 42, pine = true },
	{ off = 80, step = 20, hMin = 50, hMax = 72, pine = true },
}
local DECOR_STEP = 14 -- spacing of the grass / flower / rock patches on the arena floor
local DECOR_SPAWN_CLEAR = 10 -- no patch this close to the spawn point
ForestArena.ROWS, ForestArena.DECOR_STEP, ForestArena.DECOR_SPAWN_CLEAR = ROWS, DECOR_STEP, DECOR_SPAWN_CLEAR -- for the spec
local BARRIER_HEIGHT = 80
local OUTSIDE_HALF = 700 -- the dark ground past the band, so no void shows
local TREE_BASE = -0.25 -- the band's floor, where a trunk stands

export type Row = { off: number, step: number, hMin: number, hMax: number, pine: boolean }
export type Tree = { x: number, z: number, h: number, yaw: number, kind: number, pine: boolean }
export type Patch = { x: number, z: number, kind: string }
export type Cfg = {
	HalfX: number,
	HalfZ: number,
	Margin: number,
	BandDepth: number,
	Rows: { Row },
	DecorStep: number,
	DecorSpawnClear: number,
}
-- A row of Config.Maps for this builder.
export type Map = { HalfX: number, HalfZ: number, Margin: number, Trees: { BandDepth: number, Seed: number } }

-- Every tree, from `random` (a function that gives a number from 0 up to but not including 1). A tree is moved at
-- random along its side but only outward across it, so none drifts into the walkable floor or the spawn strip.
function ForestArena.layout(cfg: Cfg, random: () -> number): { Tree }
	local function rand(a: number, b: number): number
		return a + random() * (b - a)
	end
	local walkX, walkZ = cfg.HalfX - cfg.Margin, cfg.HalfZ - cfg.Margin
	local trees: { Tree } = {}
	for _, row in cfg.Rows do
		local ax, az = walkX + row.off, walkZ + row.off
		local function add(x: number, z: number)
			local h, yaw, kind = rand(row.hMin, row.hMax), rand(0, 360), math.floor(random() * 3) + 1
			table.insert(trees, { x = x, z = z, h = h, yaw = yaw, kind = kind, pine = row.pine })
		end
		local nx, nz = math.ceil(2 * ax / row.step), math.ceil(2 * az / row.step)
		local j = row.step / 4
		for _, side in { -1, 1 } do
			for i = 0, nx do
				add(-ax + 2 * ax * i / nx + rand(-j, j), side * (az + rand(0, 6)))
			end
			for i = 1, nz - 1 do
				add(side * (ax + rand(0, 6)), -az + 2 * az * i / nz + rand(-j, j))
			end
		end
	end
	return trees
end

-- One floor patch per grid cell, moved at random inside it, so the floor is covered without visible rows.
function ForestArena.decorLayout(cfg: Cfg, random: () -> number): { Patch }
	local halfX, halfZ = cfg.HalfX - cfg.Margin - 4, cfg.HalfZ - cfg.Margin - 4
	local nx, nz = math.floor(2 * halfX / cfg.DecorStep), math.floor(2 * halfZ / cfg.DecorStep)
	local patches: { Patch } = {}
	for i = 0, nx - 1 do
		for k = 0, nz - 1 do
			local x = -halfX + 2 * halfX * (i + random()) / nx
			local z = -halfZ + 2 * halfZ * (k + random()) / nz
			local r = random()
			if x * x + z * z > cfg.DecorSpawnClear ^ 2 then
				local kind = if r < 0.55 then "grass" elseif r < 0.82 then "flower" else "rock"
				table.insert(patches, { x = x, z = z, kind = kind })
			end
		end
	end
	return patches
end

-- The light of the map: clusters of glowing blue stones (a Neon stone on a dark rock, with a blue PointLight), walked
-- through. Scattered over the whole yard like the grass and flowers, but only one cluster per big grid cell.
local ROCK = { 70, 80, 96 }
local GLOW = { 90, 170, 255 }
local LIGHT_STEP = 48 -- size of a grid cell: about 20 clusters on the yard

export type Piece = {
	n: string,
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	c: { number },
	m: string,
	yaw: number,
	rx: number,
	light: boolean,
}

-- Every piece of every stone cluster, one cluster per grid cell moved at random inside it. Plain maths, so a Lune spec
-- can run it.
function ForestArena.lights(cfg: Cfg, random: () -> number): { Piece }
	local walkX, walkZ = cfg.HalfX - cfg.Margin, cfg.HalfZ - cfg.Margin
	local pieces: { Piece } = {}
	local function cluster(x: number, z: number)
		local yaw = (#pieces * 137) % 360 -- a different turn for each cluster, no random needed
		local function add(
			n: string,
			dx: number,
			y: number,
			dz: number,
			sx: number,
			sy: number,
			c: { number },
			m: string,
			rx: number,
			light: boolean
		)
			table.insert(pieces, {
				n = n,
				x = x + dx,
				y = y,
				z = z + dz,
				sx = sx,
				sy = sy,
				sz = sx,
				c = c,
				m = m,
				yaw = yaw,
				rx = rx,
				light = light,
			})
		end
		add("StoneBase", 0, 0.5, 0, 2.6, 1.0, ROCK, "Slate", 0, false)
		add("StoneGlow", 0, 1.9, 0, 1.4, 2.8, GLOW, "Neon", 8, true)
		add("StoneGlowSmall", 1.1, 1.2, 0.6, 0.9, 1.5, GLOW, "Neon", -10, false)
		add("StoneGlowSmall", -1.0, 1.1, -0.6, 0.8, 1.3, GLOW, "Neon", 12, false)
	end
	local halfX, halfZ = walkX - 4, walkZ - 4 -- a cluster reaches about 2 studs from its centre
	local nx, nz = math.floor(2 * halfX / LIGHT_STEP), math.floor(2 * halfZ / LIGHT_STEP)
	for i = 0, nx - 1 do
		for k = 0, nz - 1 do
			local x = -halfX + 2 * halfX * (i + random()) / nx
			local z = -halfZ + 2 * halfZ * (k + random()) / nz
			if x * x + z * z > cfg.DecorSpawnClear ^ 2 then
				cluster(x, z)
			end
		end
	end
	return pieces
end

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color, p.Material = name, size, cf, color, mat
	p.Anchored = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- A far pine: two crossed triangles of two wedges each, so it reads from any angle. Looks only.
local function pine(model: Model, t: Tree)
	local width = t.h * 0.6
	local far = t.h > 45 -- paler and bluer in the far row, a cheap haze
	local base = if far then Color3.fromRGB(62, 104, 92) else Color3.fromRGB(30, 76, 50)
	local color = base:Lerp(Color3.new(), (t.kind - 1) * 0.08)
	for i = 0, 3 do
		local turn = math.rad(t.yaw + (i // 2) * 90 + (if i % 2 == 0 then 90 else -90))
		-- a WedgePart rises toward its +Z, so each half sits behind the centre line and rises into it
		local cf = CFrame.new(t.x, TREE_BASE + t.h / 2, t.z) * CFrame.Angles(0, turn, 0) * CFrame.new(0, 0, -width / 4)
		local p = Instance.new("WedgePart")
		p.Name, p.Size, p.CFrame = "Pine", Vector3.new(1, t.h, width / 2), cf
		p.Color, p.Material = color, Enum.Material.SmoothPlastic
		p.Anchored, p.CanCollide, p.CastShadow = true, false, false
		p.Parent = model
	end
end

-- A round tree of the front row: the trunk is solid, the crown is not.
local function broadleaf(model: Model, t: Tree)
	local greens = { Color3.fromRGB(28, 84, 44), Color3.fromRGB(38, 105, 52), Color3.fromRGB(52, 128, 60) }
	local width = t.h * 0.07
	local trunk = part(
		model,
		"Trunk",
		Vector3.new(t.h * 0.6, width, width),
		CFrame.new(t.x, TREE_BASE + t.h * 0.3, t.z) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(88, 58, 34),
		Enum.Material.Wood
	)
	trunk.Shape = Enum.PartType.Cylinder
	-- a slim tall crown: 3 to 5 balls stacked up the trunk, widest at the bottom
	for i = 1, 2 + t.kind do
		local d = t.h * (0.34 - 0.055 * (i - 1))
		local a = math.rad(t.yaw + i * 137)
		local off = Vector3.new(math.cos(a), 0, math.sin(a)) * t.h * 0.03
		local crown = part(
			model,
			"Canopy",
			Vector3.one * d,
			CFrame.new(Vector3.new(t.x, TREE_BASE + t.h * (0.42 + 0.15 * (i - 1)), t.z) + off),
			greens[(i + t.kind) % 3 + 1],
			Enum.Material.Grass
		)
		crown.Shape = Enum.PartType.Ball
		crown.CanCollide = false
	end
end

-- Grass, flowers and stones on the floor: walked through, and ignored by raycasts.
local function decorate(folder: Folder, patches: { Patch }, random: Random)
	local blades = { Color3.fromRGB(78, 134, 54), Color3.fromRGB(96, 152, 62) }
	local petals = { Color3.fromRGB(245, 214, 66), Color3.fromRGB(240, 240, 232), Color3.fromRGB(232, 120, 160) }
	local function rand(a: number, b: number): number
		return random:NextNumber(a, b)
	end
	local function deco(class: string, size: Vector3, cf: CFrame, color: Color3): BasePart
		local p = Instance.new(class) :: BasePart
		p.Name, p.Size, p.CFrame, p.Color, p.Material = "Decor", size, cf, color, Enum.Material.SmoothPlastic
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Parent = folder
		return p
	end
	for _, patch in patches do
		local at = CFrame.new(patch.x, 0, patch.z) -- on top of the arena floor
		if patch.kind == "grass" then
			for i = 1, 7 do
				local h = rand(0.9, 1.9)
				local base = at * CFrame.new(rand(-1.6, 1.6), 0, rand(-1.6, 1.6))
				local cf = base * CFrame.Angles(0, rand(0, 6.28), 0) * CFrame.new(0, h / 2, 0)
				deco("WedgePart", Vector3.new(0.25, h, 0.6), cf, blades[i % 2 + 1])
			end
		elseif patch.kind == "flower" then
			local petal = petals[random:NextInteger(1, 3)]
			for _ = 1, 5 do
				local h = rand(0.9, 1.7)
				local base = at * CFrame.new(rand(-2, 2), 0, rand(-2, 2))
				deco("Part", Vector3.new(0.15, h, 0.15), base * CFrame.new(0, h / 2, 0), blades[1])
				local head = deco("Part", Vector3.one * 0.85, base * CFrame.new(0, h, 0), petal) :: Part
				head.Shape = Enum.PartType.Ball
			end
		else
			-- tilted, half-buried blocks read as low-poly stones
			local w = rand(1.8, 3.6)
			for i, s in { w, w * 0.55 } do
				local turn = CFrame.Angles(rand(-0.35, 0.35), rand(0, 6.28), rand(-0.35, 0.35))
				local cf = at * CFrame.new((i - 1) * w * 0.75, s * 0.15, 0) * turn
				local rock = deco("Part", Vector3.new(s, s * 0.65, s * 0.85), cf, Color3.fromRGB(138, 142, 134))
				rock.CastShadow = true
			end
		end
	end
end

-- Builds the whole map into a Folder named "Map" under `parent` and returns it plus the tree count.
function ForestArena.build(row: Map, parent: Instance): (Folder, number)
	local cfg: Cfg = {
		HalfX = row.HalfX,
		HalfZ = row.HalfZ,
		Margin = row.Margin,
		BandDepth = row.Trees.BandDepth,
		Rows = ROWS,
		DecorStep = DECOR_STEP,
		DecorSpawnClear = DECOR_SPAWN_CLEAR,
	}
	local map = Instance.new("Folder")
	map.Name = "Map"

	-- ground: three layers whose tops are at -0.5 / -0.25 / 0, so no two are on one plane (MISTAKE.md 24: all solid)
	local function slab(name: string, halfX: number, halfZ: number, top: number, color: Color3)
		part(map, name, Vector3.new(halfX * 2, 2, halfZ * 2), CFrame.new(0, top - 1, 0), color, Enum.Material.Grass)
	end
	slab("Outside", OUTSIDE_HALF, OUTSIDE_HALF, -0.5, Color3.fromRGB(18, 52, 30))
	slab("ForestFloor", cfg.HalfX + cfg.BandDepth, cfg.HalfZ + cfg.BandDepth, -0.25, Color3.fromRGB(34, 86, 44))
	slab("ArenaFloor", cfg.HalfX - cfg.Margin, cfg.HalfZ - cfg.Margin, 0, Color3.fromRGB(120, 168, 82))

	-- invisible walls on the walkable edge; they overhang at the corners so there is no seam
	local wx, wz, th, h = cfg.HalfX - cfg.Margin, cfg.HalfZ - cfg.Margin, 4, BARRIER_HEIGHT
	local function wall(name: string, sx: number, sz: number, px: number, pz: number)
		local p = part(
			map,
			name,
			Vector3.new(sx, h, sz),
			CFrame.new(px, h / 2, pz),
			Color3.new(),
			Enum.Material.SmoothPlastic
		)
		p.Transparency = 1
	end
	wall("WallN", wx * 2 + th * 2, th, 0, -wz - th / 2)
	wall("WallS", wx * 2 + th * 2, th, 0, wz + th / 2)
	wall("WallW", th, wz * 2 + th * 2, -wx - th / 2, 0)
	wall("WallE", th, wz * 2 + th * 2, wx + th / 2, 0)

	local random = Random.new(row.Trees.Seed)
	local trees = ForestArena.layout(cfg, function()
		return random:NextNumber()
	end)
	local treeFolder = Instance.new("Folder")
	treeFolder.Name = "Trees"
	for _, t in trees do
		local model = Instance.new("Model")
		model.Name = "Tree"
		if t.pine then
			pine(model, t)
		else
			broadleaf(model, t)
		end
		model.Parent = treeFolder
	end
	treeFolder.Parent = map

	local decorRandom = Random.new(row.Trees.Seed + 1)
	local patches = ForestArena.decorLayout(cfg, function()
		return decorRandom:NextNumber()
	end)
	local decorFolder = Instance.new("Folder")
	decorFolder.Name = "Decor"
	decorate(decorFolder, patches, decorRandom)
	decorFolder.Parent = map

	local lightFolder = Instance.new("Folder")
	lightFolder.Name = "Lights"
	local lightRandom = Random.new(row.Trees.Seed + 2)
	for _, pc in
		ForestArena.lights(cfg, function()
			return lightRandom:NextNumber()
		end)
	do
		local p = part(
			lightFolder,
			pc.n,
			Vector3.new(pc.sx, pc.sy, pc.sz),
			CFrame.new(pc.x, pc.y, pc.z) * CFrame.Angles(0, math.rad(pc.yaw), 0) * CFrame.Angles(math.rad(pc.rx), 0, 0),
			Color3.fromRGB(pc.c[1], pc.c[2], pc.c[3]),
			(Enum.Material :: any)[pc.m]
		)
		-- walked through and ignored by raycasts, like the floor decoration
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		if pc.light then
			local glow = Instance.new("PointLight")
			glow.Color, glow.Range, glow.Brightness, glow.Shadows = Color3.fromRGB(110, 180, 255), 14, 1.5, false
			glow.Parent = p
		end
	end
	lightFolder.Parent = map

	map.Parent = parent
	return map, #trees
end

return ForestArena
