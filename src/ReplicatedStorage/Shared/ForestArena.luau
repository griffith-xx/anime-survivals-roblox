--!strict
-- The forest arena: an open fighting floor with a band of slim trees round it. layout() is plain maths so a Lune
-- spec can run it (tests/ForestArena.spec); build() needs Roblox. Made by MapService when a run starts.
-- The floor of the arena is at y = 0, as the enemy, gem and coffin heights assume (the band and the ground past it are
-- a little lower, so no two tops are on the same plane). X is east, Z is south.
local ForestArena = {}

local SPAWN_CLEAR = 10 -- no trunk within this of the walkable edge: enemies appear there (Config.Enemy.SpawnDepthMax)
local CELL = 7.5 -- jittered-grid spacing between trees
local BARRIER_HEIGHT = 80
local OUTSIDE_HALF = 700 -- the dark ground past the band, so no void shows
local TREE_BASE = -0.25 -- the band's floor, where a trunk stands

export type Tree = { x: number, z: number, h: number, yaw: number, kind: number }
export type Cfg = { HalfX: number, HalfZ: number, Margin: number, BandDepth: number, Seed: number }
-- A row of Config.Maps for this builder: the numbers of Cfg, the last two inside `Trees`.
export type Map = { HalfX: number, HalfZ: number, Margin: number, Trees: { BandDepth: number, Seed: number } }

-- Every tree, from `random` (a function that gives a number from 0 up to but not including 1): one in each cell of
-- the band, jittered, none in the walkable floor or the enemy spawn strip. Trees nearest the arena are a little
-- taller, so the first row reads as a wall.
function ForestArena.layout(cfg: Cfg, random: () -> number): { Tree }
	local function rand(a: number, b: number): number
		return a + random() * (b - a)
	end
	local keepX, keepZ = cfg.HalfX - cfg.Margin + SPAWN_CLEAR, cfg.HalfZ - cfg.Margin + SPAWN_CLEAR
	local outX, outZ = cfg.HalfX + cfg.BandDepth, cfg.HalfZ + cfg.BandDepth
	local trees: { Tree } = {}
	local x = -outX
	while x < outX do
		local z = -outZ
		while z < outZ do
			local tx, tz = x + rand(0, CELL), z + rand(0, CELL)
			local inKeepOut = math.abs(tx) < keepX and math.abs(tz) < keepZ
			if not inKeepOut and math.abs(tx) < outX - 2 and math.abs(tz) < outZ - 2 then
				local d = math.min(math.abs(tx) - keepX, math.abs(tz) - keepZ)
				local h = rand(16, 26) + math.clamp(10 - d, 0, 8)
				table.insert(trees, { x = tx, z = tz, h = h, yaw = rand(0, 360), kind = math.floor(random() * 3) + 1 })
			end
			z += CELL
		end
		x += CELL
	end
	return trees
end

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color, p.Material = name, size, cf, color, mat
	p.Anchored = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Builds the whole map into a Folder named "Map" under `parent` and returns it plus the tree count.
function ForestArena.build(row: Map, parent: Instance): (Folder, number)
	local cfg: Cfg = {
		HalfX = row.HalfX,
		HalfZ = row.HalfZ,
		Margin = row.Margin,
		BandDepth = row.Trees.BandDepth,
		Seed = row.Trees.Seed,
	}
	local greens = { Color3.fromRGB(28, 84, 44), Color3.fromRGB(38, 105, 52), Color3.fromRGB(52, 128, 60) }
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

	-- trees: the trunk is solid, the crown is not (looks only)
	local random = Random.new(cfg.Seed)
	local trees = ForestArena.layout(cfg, function()
		return random:NextNumber()
	end)
	local folder = Instance.new("Folder")
	folder.Name = "Trees"
	for _, t in trees do
		local model = Instance.new("Model")
		model.Name = "Tree"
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
		model.Parent = folder
	end
	folder.Parent = map
	map.Parent = parent
	return map, #trees
end

return ForestArena
