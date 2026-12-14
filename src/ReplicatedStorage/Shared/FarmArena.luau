--!strict
-- The farm arena: an open fighting yard with low walk-through veg plots and hay stacks, closed in by a fence, a wall
-- of hay bales, cornfield rows, and a barn and a silo on the north side. layout() is plain maths so a Lune spec can run it (tests/FarmArena.spec); build() needs
-- Roblox. Made by MapService when a run starts, from the owner's Farm.luau (yard added 2026-12-14).
-- The arena floor is at y = 0, as the enemy, gem and coffin heights assume; the band and the ground past it are a
-- little lower, so no two tops are on the same plane. X is east, Z is south.
local FarmArena = {}

local SPAWN_CLEAR = 10 -- nothing but the fence within this of the walkable edge: enemies appear there
local BARRIER_HEIGHT = 80
local OUTSIDE_HALF = 700 -- the dark ground past the band, so no void shows
local BASE = -0.25 -- the top of the band floor: props outside the fence stand on it

export type Cfg = { HalfX: number, HalfZ: number, Margin: number, BandDepth: number, Seed: number }
-- A box, cylinder or ball: s is "Block", "CylY" or "Ball"; x, y, z the centre; sx, sy, sz the size; c = { r, g, b };
-- m the Enum.Material name; cc whether it collides; deco a yard prop, also ignored by raycasts.
export type Item = {
	n: string,
	s: string,
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	yaw: number,
	rx: number,
	c: { number },
	m: string,
	cc: boolean,
	deco: boolean?,
}

-- Every prop of the farm, from `random` (a function that gives a number from 0 up to but not including 1).
function FarmArena.layout(cfg: Cfg, random: () -> number): { Item }
	local function rand(a: number, b: number): number
		return a + random() * (b - a)
	end
	local items: { Item } = {}
	local function add(
		n: string,
		s: string,
		x: number,
		y: number,
		z: number,
		sx: number,
		sy: number,
		sz: number,
		c: { number },
		m: string,
		o: { yaw: number?, rx: number?, cc: boolean?, deco: boolean? }?
	)
		local opt = o or {}
		table.insert(items, {
			n = n,
			s = s,
			x = x,
			y = y,
			z = z,
			sx = sx,
			sy = sy,
			sz = sz,
			yaw = opt.yaw or 0,
			rx = opt.rx or 0,
			c = c,
			m = m,
			cc = opt.cc ~= false,
			deco = opt.deco,
		})
	end

	local walkX, walkZ = cfg.HalfX - cfg.Margin, cfg.HalfZ - cfg.Margin
	local keepX, keepZ = walkX + SPAWN_CLEAR, walkZ + SPAWN_CLEAR
	local outX, outZ = cfg.HalfX + cfg.BandDepth, cfg.HalfZ + cfg.BandDepth

	-- fence on the walkable edge: posts every ~7 studs, two rails
	local wood = { 128, 92, 56 }
	local function span(half: number, step: number): { number }
		local n = math.ceil(2 * half / step)
		local t = {}
		for i = 0, n do
			table.insert(t, -half + 2 * half * i / n)
		end
		return t
	end
	for _, x in span(walkX, 7) do
		for _, sg in { -1, 1 } do
			add("FencePost", "Block", x, 2.5, sg * walkZ, 0.9, 5, 0.9, wood, "Wood")
		end
	end
	for _, z in span(walkZ, 7) do
		for _, sg in { -1, 1 } do
			add("FencePost", "Block", sg * walkX, 2.5, z, 0.9, 5, 0.9, wood, "Wood")
		end
	end
	for _, h in { 2.0, 3.8 } do
		for _, sg in { -1, 1 } do
			add("FenceRail", "Block", 0, h, sg * walkZ, 2 * walkX, 0.5, 0.5, wood, "Wood")
			add("FenceRail", "Block", sg * walkX, h, 0, 0.5, 0.5, 2 * walkZ, wood, "Wood")
		end
	end

	-- hay bale wall just outside the spawn strip, a second layer on about 60% of them
	local function bale(x: number, z: number, alongX: boolean)
		local sx, sz = if alongX then 6 else 5, if alongX then 5 else 6
		local col = { 214 + rand(-14, 10), 178 + rand(-14, 10), 84 + rand(-10, 10) }
		add("Hay", "Block", x, BASE + 2.25, z, sx, 4.5, sz, col, "Fabric")
		if random() < 0.6 then
			local j = rand(-1, 1) -- slide along the row only, never toward the arena
			add(
				"Hay",
				"Block",
				if alongX then x + j else x,
				BASE + 4.5 + 2.25,
				if alongX then z else z + j,
				sx,
				4.5,
				sz,
				col,
				"Fabric"
			)
		end
	end
	for _, sg in { -1, 1 } do
		local x = -(keepX + 3)
		while x <= keepX + 3 do
			bale(x, sg * (keepZ + 3), true)
			x += 6.4
		end
		local z = -(keepZ - 3)
		while z <= keepZ - 3 do
			bale(sg * (keepX + 3), z, false)
			z += 6.4
		end
	end

	-- landmarks on the north side (z < 0): barn and silo. rects = x0, x1, z0, z1 (corn stays out)
	local rects = { { -23, 23, -146, -116 }, { 28, 44, -138, -124 } }
	local red = { 150, 38, 30 }
	add("BarnWall", "Block", 0, BASE + 7, -131, 40, 14, 26, red, "Wood")
	add("BarnDoor", "Block", 0, BASE + 5, -117.7, 9, 10, 0.6, { 70, 40, 24 }, "Wood")
	for _, sg in { -1, 1 } do -- gable roof: two slabs tilted 30 degrees about X
		add(
			"BarnRoof",
			"Block",
			0,
			BASE + 14 + 4.1,
			-131 + sg * 6.5,
			42,
			0.8,
			15.8,
			{ 80, 80, 88 },
			"Metal",
			{ rx = sg * -30 }
		)
	end
	for _, hw in { 11, 8, 5, 2 } do -- stepped fill under the roof at both gable ends
		local top = 0.577 * (13 - hw)
		for _, sg in { -1, 1 } do
			add("BarnGable", "Block", sg * 19.6, BASE + 14 + top / 2, -131, 0.8, top, 2 * hw, red, "Wood")
		end
	end
	add("Silo", "CylY", 36, BASE + 14, -131, 12, 28, 12, { 176, 178, 184 }, "Metal")
	add("SiloDome", "Ball", 36, BASE + 28, -131, 12, 12, 12, { 140, 60, 50 }, "Metal")

	-- cornfield: straight rows of 8 to 12 stud segments, gaps between them, parallel to the nearest edge
	local function blocked(x: number, z: number, sx: number, sz: number): boolean
		for _, r in rects do
			if x + sx / 2 > r[1] - 2 and x - sx / 2 < r[2] + 2 and z + sz / 2 > r[3] - 2 and z - sz / 2 < r[4] + 2 then
				return true
			end
		end
		return false
	end
	local function row(alongX: boolean, c: number, from: number, to: number)
		local p = from
		while p < to do
			local len = math.min(rand(8, 12), to - p)
			if len > 3 then
				local mid = p + len / 2
				local h = rand(13, 18)
				local x, z = if alongX then mid else c, if alongX then c else mid
				local sx, sz = if alongX then len else 2.8, if alongX then 2.8 else len
				if not blocked(x, z, sx, sz) then
					local col = { rand(70, 100), rand(120, 150), rand(40, 60) }
					add("Corn", "Block", x, BASE + h / 2, z, sx, h, sz, col, "Grass")
					add(
						"CornTop",
						"Block",
						x,
						BASE + h + 0.5,
						z,
						if alongX then sx * 0.9 else 1.6,
						1.2,
						if alongX then 1.6 else sz * 0.9,
						{ 200, 170, 70 },
						"Grass",
						{ cc = false }
					)
				end
			end
			p += len + 1
		end
	end
	local zc = keepZ + 7 + 2.5
	while zc + 1.4 <= outZ - 1 do
		for _, sg in { -1, 1 } do
			row(true, sg * zc, -outX + 1, outX - 1)
		end
		zc += 5
	end
	local xc = keepX + 7 + 2.5
	while xc + 1.4 <= outX - 1 do
		for _, sg in { -1, 1 } do
			row(false, sg * xc, -(keepZ + 7), keepZ + 7)
		end
		xc += 5
	end

	-- the yard: veg plots and small hay stacks in a checkerboard, all walked through
	local function deco(
		n: string,
		s: string,
		x: number,
		y: number,
		z: number,
		sx: number,
		sy: number,
		sz: number,
		c: { number },
		m: string,
		yaw: number?,
		rx: number?
	)
		add(n, s, x, y, z, sx, sy, sz, c, m, { yaw = yaw, rx = rx, cc = false, deco = true })
	end
	local function cabbage(x: number, z: number)
		deco("Leaves", "Block", x, 0.4, z, 2.2, 0.25, 2.2, { 58, 118, 62 }, "Grass", rand(0, 90))
		deco("Cabbage", "Ball", x, 1, z, 1.5, 1.5, 1.5, { 150, 196, 110 }, "SmoothPlastic")
	end
	local function pumpkin(x: number, z: number)
		deco("Pumpkin", "Ball", x, 1.1, z, 1.8, 1.8, 1.8, { 224, 128, 40 }, "SmoothPlastic")
		deco("Stem", "Block", x, 2.2, z, 0.35, 0.6, 0.35, { 70, 110, 45 }, "Wood")
	end
	local function beet(x: number, z: number)
		local yaw = rand(0, 180)
		deco("Beet", "Ball", x, 0.55, z, 0.9, 0.9, 0.9, { 150, 40, 70 }, "SmoothPlastic")
		for _, rx in { -22, 22 } do
			deco("Leaf", "Block", x, 1.4, z, 0.8, 1.6, 0.2, { 60, 134, 52 }, "Grass", yaw, rx)
		end
	end
	local crops = { cabbage, pumpkin, beet }
	local straw = { 214, 178, 84 }
	local function hayStack(x: number, z: number)
		local yaw = rand(0, 180)
		local a = math.rad(yaw)
		local function bit(dx: number, y: number, dz: number, sx: number, sy: number, sz: number, turn: number?)
			local wx, wz = x + dx * math.cos(a) + dz * math.sin(a), z - dx * math.sin(a) + dz * math.cos(a)
			deco("Straw", "Block", wx, y, wz, sx, sy, sz, straw, "Fabric", yaw + (turn or 0))
		end
		bit(0, 0.6, -1.05, 3.6, 1.2, 2)
		bit(0, 0.6, 1.05, 3.6, 1.2, 2)
		bit(0, 1.8, 0, 3.6, 1.2, 2, rand(-12, 12))
		bit(3.6, 0.6, rand(-1, 1), 3.6, 1.2, 2, rand(50, 100))
		for _ = 1, 8 do -- loose straw on the ground
			bit(rand(-5, 6), 0.06, rand(-4, 4), 1.5, 0.12, 0.3, rand(0, 180))
		end
	end
	local plots = 0
	for i, x in { -115, -69, -23, 23, 69, 115 } do
		for k, z in { -76, -38, 0, 38, 76 } do
			if (i + k) % 2 == 0 then
				plots += 1
				deco("Soil", "Block", x, 0.15, z, 22, 0.3, 14, { 105, 74, 48 }, "Ground")
				local crop = crops[plots % 3 + 1]
				for _, dz in { -4.5, 0, 4.5 } do
					for p = 0, 5 do
						crop(x - 8.75 + p * 3.5, z + dz)
					end
				end
			else
				hayStack(x + rand(-5, 5), z + rand(-5, 5))
			end
		end
	end

	return items
end

-- Builds the whole map into a Folder named "Map" under `parent` and returns it plus the number of props. `map` is a
-- row of Config.Maps (HalfX, HalfZ, Margin, BandDepth, Seed).
function FarmArena.build(map: Cfg, parent: Instance): (Folder, number)
	local folder = Instance.new("Folder")
	folder.Name = "Map"

	local function slab(name: string, halfX: number, halfZ: number, top: number, color: Color3, mat: Enum.Material)
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.Material, p.Color = name, true, mat, color
		p.Size, p.CFrame = Vector3.new(halfX * 2, 2, halfZ * 2), CFrame.new(0, top - 1, 0)
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Parent = folder
	end
	-- tops at -0.5 / -0.25 / 0, so no two are on one plane (MISTAKE.md 24: all solid)
	slab("Outside", OUTSIDE_HALF, OUTSIDE_HALF, -0.5, Color3.fromRGB(20, 56, 32), Enum.Material.Grass)
	slab(
		"FieldSoil",
		map.HalfX + map.BandDepth,
		map.HalfZ + map.BandDepth,
		BASE,
		Color3.fromRGB(98, 72, 46),
		Enum.Material.Ground
	)
	slab(
		"ArenaFloor",
		map.HalfX - map.Margin,
		map.HalfZ - map.Margin,
		0,
		Color3.fromRGB(132, 168, 82),
		Enum.Material.Grass
	)

	-- invisible walls just outside the fence line; the fence is the visible boundary
	local wx, wz, th, h = map.HalfX - map.Margin, map.HalfZ - map.Margin, 4, BARRIER_HEIGHT
	local function wall(name: string, sx: number, sz: number, px: number, pz: number)
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.Transparency = name, true, 1
		p.Size, p.CFrame = Vector3.new(sx, h, sz), CFrame.new(px, h / 2, pz)
		p.Parent = folder
	end
	wall("WallN", wx * 2 + th * 2, th, 0, -wz - th / 2)
	wall("WallS", wx * 2 + th * 2, th, 0, wz + th / 2)
	wall("WallW", th, wz * 2 + th * 2, -wx - th / 2, 0)
	wall("WallE", th, wz * 2 + th * 2, wx + th / 2, 0)

	local random = Random.new(map.Seed)
	local items = FarmArena.layout(map, function()
		return random:NextNumber()
	end)
	local props = Instance.new("Folder")
	props.Name = "Props"
	for _, it in items do
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.CanCollide = it.n, true, it.cc
		p.Color, p.Material = Color3.fromRGB(it.c[1], it.c[2], it.c[3]), (Enum.Material :: any)[it.m]
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		local cf = CFrame.new(it.x, it.y, it.z) * CFrame.Angles(math.rad(it.rx), math.rad(it.yaw), 0)
		if it.s == "CylY" then -- Roblox cylinders run along X: turn upright, swap extents
			p.Shape, p.Size = Enum.PartType.Cylinder, Vector3.new(it.sy, it.sx, it.sz)
			cf = cf * CFrame.Angles(0, 0, math.rad(90))
		else
			p.Size = Vector3.new(it.sx, it.sy, it.sz)
			if it.s == "Ball" then
				p.Shape = Enum.PartType.Ball
			end
		end
		p.CFrame = cf
		if it.deco then -- ignored by raycasts so it never blocks attacks
			p.CanQuery, p.CanTouch, p.CastShadow = false, false, false
		end
		p.Parent = props
	end
	props.Parent = folder
	folder.Parent = parent
	return folder, #items
end

return FarmArena
