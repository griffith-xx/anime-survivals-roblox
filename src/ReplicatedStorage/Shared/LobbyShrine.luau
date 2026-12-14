--!strict
-- The lobby map: an open shrine courtyard. A torii over each party pad, a stone path, lanterns and
-- sakura all round, closed in by a white
-- tile-roofed wall. The layout functions are plain maths so a Lune spec can run it (tests/LobbyShrine.spec); build()
-- needs Roblox. Made by LobbyService when a lobby server starts. The floor is at y = 0, X is east, Z is south, so the
-- pads (north) are at negative Z.
local LobbyShrine = {}

LobbyShrine.HalfX = 56 -- the decorated courtyard is 2 * HalfX by 2 * HalfZ studs, centred on the origin
LobbyShrine.HalfZ = 52
LobbyShrine.SpawnZ = 16 -- the spawn point, facing north to the pads
local PATH_HALF = 8
local BAND = 34 -- how far past the fence the sakura reach; the ground ends a little further, with sky around it
local WALL_OUT = BAND + 3 -- the outer wall, this far past the fence, at the edge of the ground
local PLAZA = { halfX = 36, south = -18, north = -42 } -- the gravel square under the torii
local LANTERNS =
	{ { -11, -10 }, { 11, -10 }, { -11, 6 }, { 11, 6 }, { -11, 24 }, { 11, 24 }, { -34, -22 }, { 34, -22 } }
local DECOR_STEP = 9
local SPAWN_CLEAR = 8

export type Patch = { x: number, z: number, kind: string }
export type Tree = { x: number, z: number, h: number, yaw: number }

-- Sakura scattered at random, a few in the courtyard and most outside the fence, never closer than a gap to each
-- other. None on the path, the plaza or the fence line.
function LobbyShrine.sakuraLayout(random: () -> number): { Tree }
	local hx, hz = LobbyShrine.HalfX, LobbyShrine.HalfZ
	local trees: { Tree } = {}
	local function scatter(
		count: number,
		halfX: number,
		halfZ: number,
		gap: number,
		tall: number,
		allowed: (number, number) -> boolean
	)
		local placed = 0
		for _ = 1, count * 100 do
			if placed == count then
				break
			end
			local x, z = (random() * 2 - 1) * halfX, (random() * 2 - 1) * halfZ
			local free = allowed(x, z)
			for _, t in trees do
				free = free and (t.x - x) ^ 2 + (t.z - z) ^ 2 >= gap * gap
			end
			if free then
				table.insert(trees, { x = x, z = z, h = 11 + random() * (tall - 11), yaw = random() * 360 })
				placed += 1
			end
		end
	end
	scatter(14, hx - 4, hz - 4, 13, 17, function(x, z)
		local onPath = math.abs(x) < PATH_HALF + 8 and z > PLAZA.south
		local onPlaza = math.abs(x) < PLAZA.halfX + 5 and z < PLAZA.south + 4 and z > PLAZA.north - 3
		return not (onPath or onPlaza)
	end)
	scatter(70, hx + BAND, hz + BAND, 10, 24, function(x, z)
		return math.abs(x) > hx + 5 or math.abs(z) > hz + 5
	end)
	return trees
end

-- One floor patch per grid cell, moved at random inside it. None on the path, the plaza or the spawn point.
function LobbyShrine.decorLayout(random: () -> number): { Patch }
	local halfX, halfZ = LobbyShrine.HalfX - 3, LobbyShrine.HalfZ - 3
	local nx, nz = math.floor(2 * halfX / DECOR_STEP), math.floor(2 * halfZ / DECOR_STEP)
	local patches: { Patch } = {}
	for i = 0, nx - 1 do
		for k = 0, nz - 1 do
			local x = -halfX + 2 * halfX * (i + random()) / nx
			local z = -halfZ + 2 * halfZ * (k + random()) / nz
			local r = random()
			local onPath = math.abs(x) < PATH_HALF + 2
			local onPlaza = math.abs(x) < PLAZA.halfX + 2 and z < PLAZA.south + 2 and z > PLAZA.north - 2
			local onSpawn = x * x + (z - LobbyShrine.SpawnZ) ^ 2 <= SPAWN_CLEAR ^ 2
			if not (onPath or onPlaza or onSpawn) then
				local kind = if r < 0.5 then "grass" elseif r < 0.88 then "petals" else "rock"
				table.insert(patches, { x = x, z = z, kind = kind })
			end
		end
	end
	return patches
end

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color = name, size, cf, color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Walked through, and ignored by raycasts.
local function soft(p: BasePart): BasePart
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	return p
end

-- A cylinder standing on `y`.
local function post(parent: Instance, name: string, x: number, y: number, z: number, d: number, h: number, c: Color3)
	local p =
		part(parent, name, Vector3.new(h, d, d), CFrame.new(x, y + h / 2, z) * CFrame.Angles(0, 0, math.rad(90)), c)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function torii(parent: Instance, x: number, z: number)
	local red, black = Color3.fromRGB(204, 62, 40), Color3.fromRGB(38, 34, 36)
	local stone, straw = Color3.fromRGB(165, 162, 154), Color3.fromRGB(206, 176, 108)
	local function at(dx: number, y: number): CFrame
		return CFrame.new(x + dx, y, z)
	end
	for _, side in { -1, 1 } do
		post(parent, "Plinth", x + side * 7.5, 0, z, 2.8, 0.8, stone)
		post(parent, "Foot", x + side * 7.5, 0.8, z, 2.1, 2, black)
		post(parent, "Pillar", x + side * 7.5, 2.8, z, 1.6, 10, red)
		-- the cap's ends turn up
		part(
			parent,
			"CapTip",
			Vector3.new(2, 0.7, 1.8),
			at(side * 8.6, 13.55) * CFrame.Angles(0, 0, side * math.rad(14)),
			black
		)
	end
	part(parent, "Tie", Vector3.new(17.6, 0.9, 0.8), at(0, 10.4), red)
	part(parent, "Lintel", Vector3.new(16, 0.9, 1.2), at(0, 12.6), red)
	part(parent, "Cap", Vector3.new(16, 0.7, 1.8), at(0, 13.4), black)
	part(parent, "Plaque", Vector3.new(1.8, 1.7, 0.6), at(0, 11.5), black)
	part(
		parent,
		"PlaqueFace",
		Vector3.new(1.2, 1.1, 0.2),
		at(0, 11.5) * CFrame.new(0, 0, 0.35),
		Color3.fromRGB(214, 172, 70)
	)
	soft(part(parent, "Rope", Vector3.new(13.6, 0.55, 0.55), at(0, 9.3) * CFrame.new(0, 0, 0.7), straw))
	for _, dx in { -4, 0, 4 } do -- zigzag paper strips
		for i = 0, 2 do
			local cf = at(dx + (if i % 2 == 0 then 0 else 0.35), 8.7 - i * 0.55) * CFrame.new(0, 0, 0.7)
			soft(part(parent, "Paper", Vector3.new(0.5, 0.6, 0.1), cf, Color3.fromRGB(245, 244, 238)))
		end
	end
end

local function lantern(parent: Instance, x: number, z: number)
	local stone, dark = Color3.fromRGB(160, 158, 150), Color3.fromRGB(122, 120, 116)
	post(parent, "Base", x, 0, z, 3, 0.8, dark)
	post(parent, "Stem", x, 0.8, z, 1.1, 2.2, stone)
	part(parent, "Table", Vector3.new(2.4, 0.4, 2.4), CFrame.new(x, 3.2, z), dark)
	part(
		parent,
		"Light",
		Vector3.new(1.5, 1.3, 1.5),
		CFrame.new(x, 4.05, z),
		Color3.fromRGB(235, 165, 80),
		Enum.Material.Neon
	)
	for _, dx in { -0.8, 0.8 } do
		for _, dz in { -0.8, 0.8 } do
			part(parent, "Frame", Vector3.new(0.3, 1.3, 0.3), CFrame.new(x + dx, 4.05, z + dz), stone)
		end
	end
	part(parent, "Roof", Vector3.new(3.2, 0.5, 3.2), CFrame.new(x, 4.95, z), dark)
	part(parent, "RoofTop", Vector3.new(2, 0.5, 2), CFrame.new(x, 5.45, z), dark)
	part(parent, "Finial", Vector3.one * 0.8, CFrame.new(x, 6.05, z), stone).Shape = Enum.PartType.Ball
end

local function sakura(parent: Instance, x: number, y: number, z: number, h: number, yaw: number)
	local pinks = { Color3.fromRGB(244, 170, 192), Color3.fromRGB(250, 199, 214), Color3.fromRGB(232, 142, 172) }
	local trunk = post(parent, "Trunk", x, y, z, h * 0.09, h * 0.58, Color3.fromRGB(92, 62, 52))
	trunk.Material = Enum.Material.Wood
	local function crown(cf: CFrame, d: number, color: Color3)
		local p = part(parent, "Blossom", Vector3.one * d, cf, color)
		p.Shape, p.CanCollide = Enum.PartType.Ball, false
	end
	crown(CFrame.new(x, y + h * 0.74, z), h * 0.5, pinks[1])
	for i = 1, 4 do
		local a = math.rad(yaw + i * 90)
		local offset =
			Vector3.new(math.cos(a) * h * 0.27, h * (if i % 2 == 0 then 0.6 else 0.68), math.sin(a) * h * 0.27)
		crown(CFrame.new(Vector3.new(x, y, z) + offset), h * (if i % 2 == 0 then 0.34 else 0.4), pinks[i % 3 + 1])
	end
end

-- Outside the walls, so nothing here collides or casts a shadow.
-- One straight run of the outer shrine wall, `length` long, its +Z face toward the courtyard: stone base, white
-- plaster between dark posts, and a tiled gable roof. Outside the walls, so nothing collides or casts a shadow.
local function shrineWall(parent: Instance, at: CFrame, length: number)
	local stone, white = Color3.fromRGB(150, 146, 136), Color3.fromRGB(236, 232, 222)
	local wood, line = Color3.fromRGB(70, 50, 40), Color3.fromRGB(186, 182, 172)
	local tile, rib = Color3.fromRGB(66, 70, 78), Color3.fromRGB(92, 96, 106)
	local function piece(name: string, size: Vector3, cf: CFrame, color: Color3): Part
		local p = part(parent, name, size, at * cf, color)
		soft(p)
		return p
	end
	piece("WallBase", Vector3.new(length, 2, 2.6), CFrame.new(0, 0.75, 0), stone)
	piece("Plaster", Vector3.new(length, 9.5, 2), CFrame.new(0, 6.5, 0), white)
	for _, y in { 4.4, 6.5, 8.6 } do
		piece("PlasterLine", Vector3.new(length, 0.2, 0.1), CFrame.new(0, y, 1.03), line)
	end
	local posts = math.floor(length / 8)
	for i = 0, posts do
		local x = -length / 2 + 0.5 + (length - 1) * i / posts
		piece("WallPost", Vector3.new(0.8, 9.5, 2.4), CFrame.new(x, 6.5, 0), wood)
	end
	piece("Beam", Vector3.new(length, 0.8, 2.8), CFrame.new(0, 11.65, 0), wood)
	for _, side in { -1, 1 } do
		local slope = CFrame.new(0, 12.7, side * 1.15) * CFrame.Angles(side * math.rad(28), 0, 0)
		piece("Roof", Vector3.new(length, 0.5, 2.6), slope, tile)
		if side == 1 then -- only the slope that is seen from the courtyard
			for x = -length / 2 + 2, length / 2 - 2, 4 do
				piece("RoofTile", Vector3.new(0.7, 0.4, 2.7), slope * CFrame.new(x, 0.4, 0), rib)
			end
		end
	end
	local ridge = piece("Ridge", Vector3.new(length, 0.9, 0.9), CFrame.new(0, 13.45, 0), tile)
	ridge.Shape = Enum.PartType.Cylinder
end

local function decorate(folder: Instance, patches: { Patch }, random: Random)
	local function rand(a: number, b: number): number
		return random:NextNumber(a, b)
	end
	local blades = { Color3.fromRGB(78, 134, 54), Color3.fromRGB(96, 152, 62) }
	local pinks = { Color3.fromRGB(244, 170, 192), Color3.fromRGB(250, 205, 218) }
	for _, patch in patches do
		local at = CFrame.new(patch.x, 0, patch.z)
		if patch.kind == "grass" then
			for i = 1, 6 do
				local h = rand(0.7, 1.5)
				local base = at * CFrame.new(rand(-1.4, 1.4), 0, rand(-1.4, 1.4))
				local blade = Instance.new("WedgePart")
				blade.Name, blade.Size = "Grass", Vector3.new(0.25, h, 0.55)
				blade.CFrame = base * CFrame.Angles(0, rand(0, 6.28), 0) * CFrame.new(0, h / 2, 0)
				blade.Color, blade.Material, blade.Anchored = blades[i % 2 + 1], Enum.Material.SmoothPlastic, true
				soft(blade).Parent = folder
			end
		elseif patch.kind == "petals" then
			for i = 1, 9 do
				local cf = at * CFrame.new(rand(-3, 3), 0.1, rand(-3, 3)) * CFrame.Angles(0, rand(0, 6.28), 0)
				soft(part(folder, "Petal", Vector3.new(0.6, 0.08, 0.4), cf, pinks[i % 2 + 1]))
			end
		else
			local w = rand(1.2, 2.2)
			local turn = CFrame.Angles(rand(-0.35, 0.35), rand(0, 6.28), rand(-0.35, 0.35))
			local stone = Color3.fromRGB(140, 142, 136)
			soft(part(folder, "Stone", Vector3.new(w, w * 0.6, w * 0.8), at * CFrame.new(0, w * 0.15, 0) * turn, stone))
		end
	end
end

-- Builds the lobby into a Folder named "LobbyMap" under `parent`, with a torii over each of `pads`, and returns it.
function LobbyShrine.build(pads: { Vector3 }, parent: Instance): Folder
	local hx, hz = LobbyShrine.HalfX, LobbyShrine.HalfZ

	-- The grey plate (and Studio's default Baseplate) would fight the floor at y = 0.
	for _, name in { "Ground", "Baseplate" } do
		local old = parent:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	-- The place's spawn plate: inside the walls, facing the pads, not seen.
	local plate = parent:FindFirstChildWhichIsA("SpawnLocation")
	if plate then
		plate.CFrame = CFrame.new(0, plate.Size.Y / 2, LobbyShrine.SpawnZ)
		plate.Transparency, plate.CanCollide = 1, false
		local decal = plate:FindFirstChildOfClass("Decal")
		if decal then
			decal:Destroy()
		end
	end

	local map = Instance.new("Folder")
	map.Name = "LobbyMap"
	local grass, gravel = Color3.fromRGB(112, 160, 82), Color3.fromRGB(178, 170, 152)

	local ground = Vector3.new((hx + BAND + 6) * 2, 2, (hz + BAND + 6) * 2)
	part(map, "Floor", ground, CFrame.new(0, -1, 0), grass, Enum.Material.Grass)
	local plazaDepth = PLAZA.south - PLAZA.north
	soft(
		part(
			map,
			"Plaza",
			Vector3.new(PLAZA.halfX * 2, 0.2, plazaDepth),
			CFrame.new(0, -0.04, PLAZA.north + plazaDepth / 2),
			gravel,
			Enum.Material.Pebble
		)
	)
	soft(
		part(
			map,
			"Path",
			Vector3.new(PATH_HALF * 2, 0.2, 34 - PLAZA.south),
			CFrame.new(0, -0.05, (34 + PLAZA.south) / 2),
			gravel,
			Enum.Material.Pebble
		)
	)
	for i = 0, 11 do
		for _, side in { -1, 1 } do
			local z = PLAZA.south + 2 + i * 4.3
			local tone = if (i + side) % 2 == 0 then 150 else 164
			local slab = part(
				map,
				"Flagstone",
				Vector3.new(3.6, 0.2, 4),
				CFrame.new(side * 1.9, 0.02, z),
				Color3.fromRGB(tone, tone, tone - 6)
			)
			soft(slab)
		end
	end

	-- invisible walls in front of the shrine wall; they overhang at the corners so there is no seam
	local walkX, walkZ = hx + WALL_OUT - 1.5, hz + WALL_OUT - 1.5
	local function wall(sx: number, sz: number, px: number, pz: number)
		local w = part(map, "Wall", Vector3.new(sx, 60, sz), CFrame.new(px, 30, pz), Color3.new())
		w.Transparency = 1
	end
	wall(walkX * 2 + 8, 4, 0, -walkZ - 2)
	wall(walkX * 2 + 8, 4, 0, walkZ + 2)
	wall(4, walkZ * 2 + 8, -walkX - 2, 0)
	wall(4, walkZ * 2 + 8, walkX + 2, 0)

	for _, at in pads do
		torii(map, at.X, at.Z - 4)
	end
	for _, at in LANTERNS do
		lantern(map, at[1], at[2])
	end

	local random = Random.new(2026) -- change the seed for another arrangement
	local trees = LobbyShrine.sakuraLayout(function()
		return random:NextNumber()
	end)
	for _, t in trees do
		local model = Instance.new("Model")
		model.Name = "Tree"
		sakura(model, t.x, 0, t.z, t.h, t.yaw)
		model.Parent = map
	end

	local ax, az = hx + WALL_OUT, hz + WALL_OUT
	local enclosure = Instance.new("Folder")
	enclosure.Name = "ShrineWall"
	shrineWall(enclosure, CFrame.new(0, 0, -az), ax * 2 + 2.6)
	shrineWall(enclosure, CFrame.new(0, 0, az) * CFrame.Angles(0, math.pi, 0), ax * 2 + 2.6)
	shrineWall(enclosure, CFrame.new(-ax, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), az * 2 - 2.6)
	shrineWall(enclosure, CFrame.new(ax, 0, 0) * CFrame.Angles(0, -math.pi / 2, 0), az * 2 - 2.6)
	enclosure.Parent = map

	local decor = Instance.new("Folder")
	decor.Name = "Decor"
	decorate(
		decor,
		LobbyShrine.decorLayout(function()
			return random:NextNumber()
		end),
		random
	)
	decor.Parent = map

	map.Parent = parent
	return map
end

return LobbyShrine
