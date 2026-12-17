--!strict
-- The mage arena (a world of magic at night): an open stone floor with a painted rune circle in the middle, low
-- mushrooms, crystal shards and rune stones on it, mana crystals as the light, one loose row of ruins and wizard
-- towers round it, then two rows of dark spires and towers behind, and floating islands in the sky. layout functions
-- are plain maths (a Lune spec runs them); build() needs Roblox. Made by MapService when a run starts.
-- The floor of the arena is at y = 0 (enemy, gem and coffin heights assume it); the band and the ground past it are a
-- little lower so no two tops are on one plane. X is east, Z is south. Colours are {r, g, b} 0-255.
local MageArena = {}

local BASE = -0.25 -- the band's floor, where a prop stands
local BARRIER_HEIGHT = 80
local OUTSIDE_HALF = 700 -- the dark ground past the band, so no void shows
local DECOR_STEP = 14 -- spacing of the mushroom / shard / rune stone patches on the floor
local DECOR_CLEAR = 34 -- no patch inside the rune circle (radius 31)
local LIGHT_STEP = 72 -- size of a grid cell for the mana crystals: about 6 on the yard (48 was too many, owner)
local LIGHT_CLEAR = 38
local SPAWN_STRIP = 10 -- enemies appear 2-10 studs past the walkable edge, so that strip stays empty
MageArena.DECOR_STEP, MageArena.DECOR_CLEAR, MageArena.LIGHT_CLEAR = DECOR_STEP, DECOR_CLEAR, LIGHT_CLEAR
MageArena.SPAWN_STRIP = SPAWN_STRIP

local FLOOR = { 46, 44, 74 }
local BAND = { 32, 28, 56 }
local OUTSIDE = { 14, 12, 32 }
local STONE = { 74, 70, 110 }
local STONE_DARK = { 52, 48, 84 }
local ROOF = { 100, 60, 156 }
local CYAN = { 90, 215, 255 }
local VIOLET = { 176, 112, 255 }
local CYAN_DIM = { 50, 150, 200 } -- Neon under the bloom threshold: a soft glow on low things
local VIOLET_DIM = { 120, 70, 200 }
local WINDOW = { 255, 214, 140 }
local STEM = { 205, 196, 230 }
local SPIRE = { 52, 46, 96 }
local SPIRE_FAR = { 82, 72, 138 }
local ISLE_TOP = { 40, 66, 92 }

-- s is Block, Ball, Cyl (upright: sx = sz = the width, sy = the height) or Wedge (rises toward its +Z). Turned by yaw
-- degrees about Y, then rx degrees about its own X. glow is the colour of a PointLight on it.
export type Piece = {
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
	yaw: number,
	rx: number,
	glow: { number }?,
}
export type Cfg = { HalfX: number, HalfZ: number, Margin: number }
-- A row of Config.Maps for this builder.
export type Map = { HalfX: number, HalfZ: number, Margin: number, BandDepth: number, Seed: number }

local function add(
	out: { Piece },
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
	rx: number?,
	glow: { number }?
)
	table.insert(out, {
		n = n,
		s = s,
		x = x,
		y = y,
		z = z,
		sx = sx,
		sy = sy,
		sz = sz,
		c = c,
		m = m,
		yaw = yaw or 0,
		rx = rx or 0,
		glow = glow,
	})
end

local function shade(c: { number }, k: number): { number }
	return { c[1] * k, c[2] * k, c[3] * k }
end

-- The yaw (degrees) that turns a block's local Z to point along (dx, dz), and its local X along it.
local function faceYaw(dx: number, dz: number): number
	return math.deg(math.atan2(dx, dz))
end
local function alongYaw(dx: number, dz: number): number
	return math.deg(math.atan2(-dz, dx))
end

-- The circle in the middle, painted not Neon: three rings, each covered inside by floor colour so only a thin line shows,
-- six bars of a hexagram and eight small diamonds. All a hair above the floor and walked through.
function MageArena.runes(): { Piece }
	local out: { Piece } = {}
	local top = 0
	for i, d in { 62, 44, 22 } do
		top += 0.1
		add(out, "RuneRing", "Cyl", 0, top - 0.05, 0, d, 0.1, d, if i == 1 then VIOLET else CYAN, "SmoothPlastic")
		top += 0.1
		add(out, "RuneFloor", "Cyl", 0, top - 0.05, 0, d - 1.2, 0.1, d - 1.2, FLOOR, "Slate")
	end
	local R = 20 -- the points of the star; each side is R * sqrt(3) long and R / 2 from the centre
	for k = 0, 5 do
		local a = math.rad(30 + 60 * k)
		add(
			out,
			"RuneBar",
			"Block",
			R / 2 * math.cos(a),
			0.65,
			R / 2 * math.sin(a),
			R * math.sqrt(3),
			0.1,
			0.6,
			VIOLET,
			"SmoothPlastic",
			alongYaw(-math.sin(a), math.cos(a))
		)
	end
	for k = 0, 7 do
		local a = math.rad(22.5 + 45 * k)
		add(
			out,
			"RuneDiamond",
			"Block",
			26 * math.cos(a),
			0.25,
			26 * math.sin(a),
			1.4,
			0.1,
			1.4,
			CYAN,
			"SmoothPlastic",
			45
		)
	end
	return out
end

-- One patch per grid cell, moved at random inside it, so the floor is covered without visible rows: glowing
-- mushrooms, crystal shards or a rune stone.
function MageArena.decorLayout(cfg: Cfg, random: () -> number): { Piece }
	local function rand(a: number, b: number): number
		return a + random() * (b - a)
	end
	local halfX, halfZ = cfg.HalfX - cfg.Margin - 4, cfg.HalfZ - cfg.Margin - 4
	local nx, nz = math.floor(2 * halfX / DECOR_STEP), math.floor(2 * halfZ / DECOR_STEP)
	local out: { Piece } = {}
	for i = 0, nx - 1 do
		for k = 0, nz - 1 do
			local x = -halfX + 2 * halfX * (i + random()) / nx
			local z = -halfZ + 2 * halfZ * (k + random()) / nz
			local r, violet = random(), random() < 0.5
			if x * x + z * z > DECOR_CLEAR ^ 2 then
				if r < 0.45 then
					for _ = 1, 3 do
						local h, d = rand(0.9, 1.7), rand(1.0, 1.7)
						local ox, oz = rand(-2, 2), rand(-2, 2)
						add(out, "Stem", "Cyl", x + ox, h / 2, z + oz, 0.35, h, 0.35, STEM, "SmoothPlastic")
						add(
							out,
							"Cap",
							"Ball",
							x + ox,
							h + d * 0.1,
							z + oz,
							d,
							d,
							d,
							if violet then VIOLET_DIM else CYAN_DIM,
							"SmoothPlastic"
						)
					end
				elseif r < 0.75 then
					for _ = 1, 4 do
						local h = rand(1.2, 2.8)
						add(
							out,
							"Shard",
							"Block",
							x + rand(-1.8, 1.8),
							h / 2 - 0.1,
							z + rand(-1.8, 1.8),
							0.45,
							h,
							0.45,
							if violet then VIOLET_DIM else CYAN_DIM,
							"Neon",
							rand(0, 360),
							rand(-20, 20)
						)
					end
				else
					local yaw = rand(0, 360)
					add(out, "RuneStone", "Block", x, 0.15, z, 3.2, 0.3, 3.2, STONE_DARK, "Slate", yaw)
					for _, turn in { 45, -45 } do
						add(
							out,
							"Glyph",
							"Block",
							x,
							0.34,
							z,
							2.2,
							0.08,
							0.3,
							if violet then VIOLET_DIM else CYAN_DIM,
							"Neon",
							yaw + turn
						)
					end
				end
			end
		end
	end
	return out
end

-- The light of the map: mana crystals (a Neon crystal on a dark rock, with a PointLight), walked through. One cluster
-- per big grid cell moved at random inside it, alternating violet and cyan.
function MageArena.lights(cfg: Cfg, random: () -> number): { Piece }
	local walkX, walkZ = cfg.HalfX - cfg.Margin, cfg.HalfZ - cfg.Margin
	local halfX, halfZ = walkX - 4, walkZ - 4 -- a cluster reaches about 2 studs from its centre
	local nx, nz = math.floor(2 * halfX / LIGHT_STEP), math.floor(2 * halfZ / LIGHT_STEP)
	local out: { Piece } = {}
	local count = 0
	for i = 0, nx - 1 do
		for k = 0, nz - 1 do
			local x = -halfX + 2 * halfX * (i + random()) / nx
			local z = -halfZ + 2 * halfZ * (k + random()) / nz
			if x * x + z * z > LIGHT_CLEAR ^ 2 then
				count += 1
				local glow = if count % 2 == 0 then CYAN else VIOLET
				local yaw = (count * 137) % 360 -- a different turn for each cluster, no random needed
				add(out, "CrystalBase", "Block", x, 0.5, z, 3.2, 1.0, 3.0, STONE_DARK, "Slate", yaw)
				add(out, "Crystal", "Block", x, 3.0, z, 1.3, 4.2, 1.3, glow, "Neon", yaw, 8, glow)
				add(out, "CrystalSmall", "Block", x + 1.2, 1.9, z + 0.6, 0.8, 2.4, 0.8, glow, "Neon", yaw, -14)
				add(out, "CrystalSmall", "Block", x - 1.1, 1.8, z - 0.7, 0.7, 2.2, 0.7, glow, "Neon", yaw, 16)
			end
		end
	end
	return out
end

-- Two wedges across two wedges: a pointed shape that reads from any angle, from base up to base + h. Looks only.
local function spire(
	out: { Piece },
	x: number,
	base: number,
	z: number,
	h: number,
	w: number,
	yaw: number,
	c: { number }
)
	for i = 0, 3 do
		local turn = yaw + (i // 2) * 90 + (if i % 2 == 0 then 90 else -90)
		local q = w / 4 -- a WedgePart rises toward its +Z, so each half sits behind the centre line and rises into it
		add(
			out,
			"Spire",
			"Wedge",
			x - q * math.sin(math.rad(turn)),
			base + h / 2,
			z - q * math.cos(math.rad(turn)),
			1,
			h,
			w / 2,
			c,
			"SmoothPlastic",
			turn
		)
	end
end

-- A wizard tower: stone body with lit windows toward the arena, a balcony, a narrower top, a purple roof of stacked
-- discs and a glowing tip. (ox, oz) points away from the arena.
local function tower(out: { Piece }, x: number, z: number, ox: number, oz: number, h: number)
	local y = BASE
	add(out, "Plinth", "Cyl", x, y + 1.5, z, 13, 3, 13, STONE_DARK, "Slate")
	y += 3
	local body = h * 0.5
	add(out, "Body", "Cyl", x, y + body / 2, z, 9.6, body, 9.6, STONE, "Slate")
	local face = math.atan2(-oz, -ox)
	for i, turn in { -0.5, 0, 0.5 } do
		local dx, dz = math.cos(face + turn), math.sin(face + turn)
		add(
			out,
			"Window",
			"Block",
			x + dx * 4.9,
			y + body * (0.3 + 0.25 * i),
			z + dz * 4.9,
			1.2,
			2.4,
			0.5,
			WINDOW,
			"Neon",
			faceYaw(dx, dz)
		)
	end
	y += body
	add(out, "Balcony", "Cyl", x, y + 0.75, z, 12, 1.5, 12, STONE_DARK, "Slate")
	y += 1.5
	local upper = h * 0.25
	add(out, "Upper", "Cyl", x, y + upper / 2, z, 7.2, upper, 7.2, STONE, "Slate")
	add(
		out,
		"Window",
		"Block",
		x - ox * 3.7,
		y + upper / 2,
		z - oz * 3.7,
		1.2,
		2.4,
		0.5,
		WINDOW,
		"Neon",
		faceYaw(-ox, -oz)
	)
	y += upper
	for i, d in { 9.4, 7.0, 4.6, 2.2 } do
		add(out, "Roof", "Cyl", x, y + (i - 0.5) * 2.6, z, d, 2.6, d, ROOF, "SmoothPlastic")
	end
	add(out, "Finial", "Ball", x, y + 4 * 2.6 + 0.6, z, 1.6, 1.6, 1.6, CYAN, "Neon")
end

-- A column on a plinth. "full" has a capital, a glowing rune band and a crystal floating above; "broken" is cut off with a
-- chunk lying beside it; "plain" is the full one without the crystal (the posts of an arch).
local function pillar(out: { Piece }, x: number, z: number, h: number, mode: string, yaw: number)
	local y = BASE
	add(out, "Plinth", "Block", x, y + 0.6, z, 3.6, 1.2, 3.6, STONE_DARK, "Slate")
	if mode == "broken" then
		local shaft = h * 0.55
		add(out, "Shaft", "Cyl", x, y + 1.2 + shaft / 2, z, 2.4, shaft, 2.4, STONE, "Slate")
		add(out, "Stump", "Block", x, y + 1.2 + shaft + 0.4, z, 2.4, 1.2, 2.4, STONE, "Slate", yaw, 15)
		add(
			out,
			"Chunk",
			"Cyl",
			x + 3 * math.cos(math.rad(yaw)),
			y + 1.2,
			z + 3 * math.sin(math.rad(yaw)),
			2.4,
			5,
			2.4,
			STONE,
			"Slate",
			yaw,
			90
		)
		return
	end
	local shaft = h - 2.4
	add(out, "Shaft", "Cyl", x, y + 1.2 + shaft / 2, z, 2.4, shaft, 2.4, STONE, "Slate")
	add(out, "RuneBand", "Cyl", x, y + 1.2 + shaft * 0.6, z, 2.7, 0.35, 2.7, CYAN, "Neon")
	add(out, "Capital", "Block", x, y + 1.2 + shaft + 0.6, z, 3.4, 1.2, 3.4, STONE_DARK, "Slate")
	if mode == "full" then
		add(out, "Floater", "Block", x, y + h + 3.5, z, 1.5, 1.5, 1.5, VIOLET, "Neon", 45, 45)
	end
end

-- Two plain pillars with a lintel across them and a glowing line under it. alongX: the arch runs east-west.
local function arch(out: { Piece }, x: number, z: number, h: number, alongX: boolean)
	local dx, dz = if alongX then 6 else 0, if alongX then 0 else 6
	pillar(out, x - dx, z - dz, h, "plain", 0)
	pillar(out, x + dx, z + dz, h, "plain", 0)
	local top = BASE + h + 1.2
	local yaw = if alongX then 0 else 90
	add(out, "Lintel", "Block", x, top, z, 15, 1.8, 3.2, STONE, "Slate", yaw)
	add(out, "LintelGlow", "Block", x, top - 1.1, z, 10, 0.35, 0.35, VIOLET, "Neon", yaw)
end

-- A tall stone with a glowing rune stripe on the face toward the arena and a crystal floating above it.
local function obelisk(out: { Piece }, x: number, z: number, ox: number, oz: number, h: number)
	add(out, "Plinth", "Block", x, BASE + 0.4, z, 4.6, 0.8, 4.6, STONE_DARK, "Slate")
	add(out, "Stone", "Block", x, BASE + 0.8 + h / 2, z, 2.6, h, 2.6, STONE, "Slate")
	add(
		out,
		"Stripe",
		"Block",
		x - ox * 1.35,
		BASE + 0.8 + h * 0.5,
		z - oz * 1.35,
		if ox ~= 0 then 0.15 else 0.35,
		h * 0.5,
		if ox ~= 0 then 0.35 else 0.15,
		CYAN,
		"Neon"
	)
	add(out, "Floater", "Block", x, BASE + 0.8 + h + 3, z, 2.2, 2.2, 2.2, CYAN, "Neon", 45, 45)
end

export type Row = { off: number, step: number, hMin: number, hMax: number, kind: string }
-- off = studs outside the walkable edge, step = spacing along the side. The first is past the enemy spawn strip.
local ROWS: { Row } = {
	{ off = 22, step = 26, hMin = 12, hMax = 18, kind = "near" },
	{ off = 50, step = 24, hMin = 26, hMax = 40, kind = "spire" },
	{ off = 86, step = 34, hMin = 44, hMax = 68, kind = "far" },
}
MageArena.ROWS = ROWS

-- Every ruin, tower and spire of the three rows. A prop is moved at random along its side but only outward across it,
-- so none drifts into the walkable floor or the spawn strip.
function MageArena.layout(cfg: Cfg, random: () -> number): { Piece }
	local function rand(a: number, b: number): number
		return a + random() * (b - a)
	end
	local walkX, walkZ = cfg.HalfX - cfg.Margin, cfg.HalfZ - cfg.Margin
	local out: { Piece } = {}
	for _, row in ROWS do
		local ax, az = walkX + row.off, walkZ + row.off
		local nx, nz = math.ceil(2 * ax / row.step), math.ceil(2 * az / row.step)
		local j = row.step / 6
		-- (ox, oz) is the outward direction of the side the prop stands on
		local function place(x: number, z: number, ox: number, oz: number)
			local r = random()
			if row.kind == "near" then
				if r < 0.2 then
					tower(out, x, z, ox, oz, rand(18, 30))
				elseif r < 0.55 then
					pillar(
						out,
						x,
						z,
						rand(row.hMin, row.hMax),
						if random() < 0.4 then "broken" else "full",
						rand(0, 360)
					)
				elseif r < 0.78 then
					arch(out, x, z, rand(row.hMin, row.hMax), oz ~= 0)
				else
					obelisk(out, x, z, ox, oz, rand(14, 22))
				end
				return
			end
			-- far rows: dark silhouettes, a pale haze on the far one
			local h = rand(row.hMin, row.hMax)
			local c = shade(if row.kind == "far" then SPIRE_FAR else SPIRE, rand(0.8, 1.1))
			if r < 0.55 then
				spire(out, x, BASE, z, h, h * 0.34, rand(0, 360), c)
			else
				local d = h * 0.2
				add(out, "SilhouetteBody", "Cyl", x, BASE + h * 0.31, z, d, h * 0.62, d, c, "SmoothPlastic")
				spire(out, x, BASE + h * 0.62, z, h * 0.38, d * 1.5, rand(0, 360), c)
				add(
					out,
					"Window",
					"Block",
					x - ox * d / 2,
					BASE + h * 0.4,
					z - oz * d / 2,
					d * 0.22,
					d * 0.3,
					0.4,
					WINDOW,
					"Neon",
					faceYaw(-ox, -oz)
				)
			end
		end
		for _, side in { -1, 1 } do
			for i = 0, nx do
				place(-ax + 2 * ax * i / nx + rand(-j, j), side * (az + rand(0, 6)), 0, side)
			end
			for i = 1, nz - 1 do
				place(side * (ax + rand(0, 6)), -az + 2 * az * i / nz + rand(-j, j), side, 0)
			end
		end
	end
	return out
end

-- Floating islands high over the ground past the arena: a grassy top, rock tiers hanging under it, a crystal and a
-- tiny spire. Placed on a wide ellipse so none is above the arena. Looks only.
function MageArena.islands(cfg: Cfg, random: () -> number): { Piece }
	local function rand(a: number, b: number): number
		return a + random() * (b - a)
	end
	local out: { Piece } = {}
	local count = 14
	for i = 0, count - 1 do
		local a = 2 * math.pi * (i + rand(0.2, 0.8)) / count
		local off = rand(70, 130)
		local x, z = (cfg.HalfX + off) * 1.2 * math.cos(a), (cfg.HalfZ + off) * 1.2 * math.sin(a)
		local y, r = rand(80, 140), rand(10, 18)
		add(out, "IsleTop", "Cyl", x, y, z, 2 * r, 2.2, 2 * r, ISLE_TOP, "Grass")
		local under = y - 1.1
		for _, tier in { { 0.8, 4 }, { 0.55, 4.5 }, { 0.3, 5 } } do
			add(
				out,
				"IsleRock",
				"Cyl",
				x,
				under - tier[2] / 2,
				z,
				2 * r * tier[1],
				tier[2],
				2 * r * tier[1],
				STONE_DARK,
				"Slate"
			)
			under -= tier[2]
		end
		add(
			out,
			"IsleCrystal",
			"Block",
			x + r * 0.45,
			y + 1.1 + r * 0.27,
			z,
			r * 0.12,
			r * 0.55,
			r * 0.12,
			if i % 2 == 0 then VIOLET else CYAN,
			"Neon",
			0,
			6
		)
		spire(out, x - r * 0.2, y + 1.1, z, r * 1.4, r * 0.5, rand(0, 360), SPIRE_FAR)
	end
	return out
end

local function make(folder: Folder, p: Piece)
	local part: BasePart
	local cf = CFrame.new(p.x, p.y, p.z) * CFrame.Angles(0, math.rad(p.yaw), 0) * CFrame.Angles(math.rad(p.rx), 0, 0)
	local size = Vector3.new(p.sx, p.sy, p.sz)
	if p.s == "Wedge" then
		part = Instance.new("WedgePart")
	else
		local block = Instance.new("Part")
		if p.s == "Ball" then
			block.Shape = Enum.PartType.Ball
		elseif p.s == "Cyl" then
			-- a Roblox cylinder lies along its X: stand it up, and its length is the height
			block.Shape = Enum.PartType.Cylinder
			size = Vector3.new(p.sy, p.sx, p.sz)
			cf = cf * CFrame.Angles(0, 0, math.rad(90))
		end
		part = block
	end
	part.Name, part.Size, part.CFrame = p.n, size, cf
	part.Color, part.Material = Color3.fromRGB(p.c[1], p.c[2], p.c[3]), (Enum.Material :: any)[p.m]
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, p.sy >= 8
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	local glow = p.glow
	if glow then
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows =
			Color3.fromRGB(glow[1], glow[2], glow[3]), 16, 0.8, false
		light.Parent = part
	end
	part.Parent = folder
end

local function solid(map: Folder, name: string, size: Vector3, cf: CFrame, c: { number }, transparency: number)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Anchored = name, size, cf, true
	p.Color, p.Material, p.Transparency = Color3.fromRGB(c[1], c[2], c[3]), Enum.Material.Slate, transparency
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = map
end

-- Builds the whole map into a Folder named "Map" under `parent` and returns it plus the number of props.
function MageArena.build(row: Map, parent: Instance): (Folder, number)
	local cfg: Cfg = { HalfX = row.HalfX, HalfZ = row.HalfZ, Margin = row.Margin }
	local map = Instance.new("Folder")
	map.Name = "Map"

	-- ground: three layers whose tops are at -0.5 / -0.25 / 0, so no two are on one plane (MISTAKE.md 24: all solid)
	local function slab(name: string, halfX: number, halfZ: number, top: number, c: { number })
		solid(map, name, Vector3.new(halfX * 2, 2, halfZ * 2), CFrame.new(0, top - 1, 0), c, 0)
	end
	slab("Outside", OUTSIDE_HALF, OUTSIDE_HALF, -0.5, OUTSIDE)
	slab("MageBand", row.HalfX + row.BandDepth, row.HalfZ + row.BandDepth, -0.25, BAND)
	slab("ArenaFloor", row.HalfX - row.Margin, row.HalfZ - row.Margin, 0, FLOOR)

	-- invisible walls on the walkable edge; they overhang at the corners so there is no seam
	local wx, wz, th, h = row.HalfX - row.Margin, row.HalfZ - row.Margin, 4, BARRIER_HEIGHT
	local function wall(name: string, sx: number, sz: number, px: number, pz: number)
		solid(map, name, Vector3.new(sx, h, sz), CFrame.new(px, h / 2, pz), { 0, 0, 0 }, 1)
	end
	wall("WallN", wx * 2 + th * 2, th, 0, -wz - th / 2)
	wall("WallS", wx * 2 + th * 2, th, 0, wz + th / 2)
	wall("WallW", th, wz * 2 + th * 2, -wx - th / 2, 0)
	wall("WallE", th, wz * 2 + th * 2, wx + th / 2, 0)

	local function generator(offset: number): () -> number
		local random = Random.new(row.Seed + offset)
		return function()
			return random:NextNumber()
		end
	end
	local total = 0
	local groups: { { string | { Piece } } } = {
		{ "Rune", MageArena.runes() },
		{ "Decor", MageArena.decorLayout(cfg, generator(1)) },
		{ "Lights", MageArena.lights(cfg, generator(2)) },
		{ "Props", MageArena.layout(cfg, generator(0)) },
		{ "Islands", MageArena.islands(cfg, generator(3)) },
	}
	for _, group in groups do
		local folder = Instance.new("Folder")
		folder.Name = group[1] :: string
		for _, p in group[2] :: { Piece } do
			make(folder, p)
			total += 1
		end
		folder.Parent = map
	end

	map.Parent = parent
	return map, total
end

return MageArena
