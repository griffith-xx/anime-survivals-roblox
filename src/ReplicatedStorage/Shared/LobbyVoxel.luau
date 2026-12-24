--!nonstrict
-- The lobby map (owner, 2026-12-24: replaces the shrine courtyard): a wide open town square in studded blocks. A round
-- paved plaza with a fountain, four stalls round it that each open a window (Upgrades, Crests, Chest Shop, Index), the
-- party pads and a big portal to the north, two leaderboard stand-ins to the south, trees, lamps and flowers, a low hedge
-- on the walkable edge and a skyline of houses behind it.
-- layout() is plain maths so a Lune spec can run it (tests/LobbyVoxel.spec); build() needs Roblox. Made by LobbyService when
-- a lobby server starts. X is east, Y up, Z south; the floor is y = 0; the player faces north (-Z) from the spawn.

local LobbyVoxel = {}

LobbyVoxel.Config = {
	HalfX = 130, -- walkable yard 260 x 260; the invisible barrier stands on this line
	HalfZ = 130,
	Seed = 3,
	OutsideHalf = 400,
	BarrierHeight = 80,
	PlazaRadius = 52,
	Spawn = { x = 0, z = 30 }, -- south of the fountain, facing the pads
	PortalZ = -118,
	-- A stall: where it stands and which way it faces (yaw 90: its front, local +Z, looks east). Shop is also checked by
	-- PlayerDataService when a chest is bought.
	Stalls = {
		Upgrades = { X = -92, Z = -38, Yaw = 90, Title = "Upgrades", Npc = "Trainer" },
		Crests = { X = 92, Z = -38, Yaw = -90, Title = "Crests", Npc = "Sage" },
		Shop = { X = -92, Z = 38, Yaw = 90, Title = "Chest Shop", Npc = "Merchant" },
		Index = { X = 92, Z = 38, Yaw = -90, Title = "Index", Npc = "Librarian" },
	},
	OpenAt = 14, -- a stall's window opens within OpenRadius of the point this far out of its front
	OpenRadius = 9,
}

LobbyVoxel.CounterTop = 5.8 -- world y of a stall's counter top
LobbyVoxel.NpcFloor = 2.8 -- world y a stallkeeper stands on: a step, or the counter hides them
LobbyVoxel.CounterAt = 4 -- local z of the counter's middle

local GRASS, GRASS_FAR = { 98, 196, 72 }, { 88, 170, 70 }
local PAVE, PAVE_EDGE, GOLD = { 214, 218, 228 }, { 130, 136, 155 }, { 255, 206, 90 }
local STONE, STONE_D, IRON = { 176, 180, 192 }, { 112, 116, 140 }, { 55, 60, 80 }
local WOOD_L, WOOD_D, TRUNK = { 214, 160, 100 }, { 120, 76, 44 }, { 130, 86, 52 }
local WHITE, WATER, LANT = { 250, 250, 252 }, { 70, 200, 255 }, { 255, 214, 120 }
local LEAF, HEDGE = { 84, 190, 70 }, { 60, 150, 56 }
local FLOWERS = { { 255, 110, 170 }, { 255, 220, 60 }, { 255, 255, 255 }, { 180, 120, 255 } }
local ROOFS = {
	Upgrades = { { 230, 70, 70 }, { 190, 46, 60 }, { 255, 214, 170 } }, -- roof, roof shade, wall
	Crests = { { 70, 130, 240 }, { 48, 100, 200 }, { 200, 226, 255 } },
	Shop = { { 70, 190, 90 }, { 44, 150, 72 }, { 205, 245, 200 } },
	Index = { { 170, 90, 225 }, { 135, 65, 190 }, { 240, 215, 255 } },
}
local HOUSES = { { 255, 214, 170 }, { 200, 226, 255 }, { 255, 200, 210 }, { 225, 230, 240 } }
local HOUSE_ROOFS = { { 210, 80, 70 }, { 80, 110, 190 }, { 120, 90, 170 }, { 60, 150, 130 } }

-- World X and Z of a point of a stall given in the stall's own frame: `lx` along its width, `lz` out of its front.
function LobbyVoxel.stallPoint(id: string, lx: number, lz: number): (number, number)
	local stall = LobbyVoxel.Config.Stalls[id]
	local a = math.rad(stall.Yaw)
	return stall.X + lx * math.cos(a) + lz * math.sin(a), stall.Z - lx * math.sin(a) + lz * math.cos(a)
end

-- Flat ground slabs (top, half sizes, colour), 2 studs thick.
function LobbyVoxel.grounds()
	local cfg = LobbyVoxel.Config
	return {
		{ n = "Outside", hx = cfg.OutsideHalf, hz = cfg.OutsideHalf, top = -0.5, c = GRASS_FAR, m = "Grass" },
		{ n = "Yard", hx = cfg.HalfX + 8, hz = cfg.HalfZ + 8, top = 0, c = GRASS, m = "Plastic", studs = true },
	}
end

-- `pads` are the party pads as { x, z }, `padHalf` their half size, `random()` gives 0 up to (not including) 1.
-- Returns a flat list of parts: {n, s = Block|CylY, x,y,z (centre), sx,sy,sz, yaw, c = {r,g,b}, m, cc, deco, far, studs}
-- cc = collides. deco = ignored by raycasts and casts no shadow. far = past the walkable edge, exempt from the bounds check.
function LobbyVoxel.layout(pads, padHalf, random)
	local cfg = LobbyVoxel.Config
	local hx, hz = cfg.HalfX, cfg.HalfZ
	local function rand(a, b)
		return a + random() * (b - a)
	end
	local function pick(t)
		return t[math.floor(random() * #t) + 1]
	end
	local items = {}
	local SOFT = { cc = false, deco = true }
	local FAR = { cc = false, deco = true, far = true }

	local function add(n, s, x, y, z, sx, sy, sz, c, m, o)
		o = o or {}
		table.insert(items, {
			n = n,
			s = s,
			x = x,
			y = y,
			z = z,
			sx = sx,
			sy = sy,
			sz = sz,
			yaw = o.yaw or 0,
			c = c,
			m = m or "SmoothPlastic",
			cc = o.cc ~= false,
			deco = o.deco,
			far = o.far,
			studs = o.studs,
		})
	end
	local function box(n, x, y, z, sx, sy, sz, c, m, o)
		add(n, "Block", x, y, z, sx, sy, sz, c, m, o)
	end
	-- an upright cylinder of diameter `d` from y0 to y1
	local function disc(n, x, z, d, y0, y1, c, m, o)
		add(n, "CylY", x, (y0 + y1) / 2, z, d, y1 - y0, d, c, m, o)
	end
	-- a prop with its own frame: lx / lz are measured from its centre and turned by yaw; its front is local +Z
	local function frame(cx, cz, yaw)
		local a = math.rad(yaw)
		local ca, sa = math.cos(a), math.sin(a)
		return function(n, lx, y, lz, sx, sy, sz, c, m, o)
			o = o or {}
			box(n, cx + lx * ca + lz * sa, y, cz - lx * sa + lz * ca, sx, sy, sz, c, m, {
				yaw = yaw + (o.yaw or 0),
				cc = o.cc,
				deco = o.deco,
				far = o.far,
				studs = o.studs,
			})
		end
	end

	-- paving: the round plaza, the paths to the stalls and to the pads
	disc("PlazaRim", 0, 0, cfg.PlazaRadius * 2 + 8, -0.2, 0.4, PAVE_EDGE)
	disc("Plaza", 0, 0, cfg.PlazaRadius * 2, -0.2, 0.5, PAVE)
	disc("PlazaBand", 0, 0, 60, -0.2, 0.6, GOLD)
	disc("PlazaMid", 0, 0, 52, -0.2, 0.7, { 196, 200, 214 })
	local function path(x1, z1, x2, z2, top)
		box("Path", (x1 + x2) / 2, top - 0.25, (z1 + z2) / 2, x2 - x1, 0.5, z2 - z1, PAVE)
	end
	path(-11, -80, 11, -46, 0.45) -- plaza to pads
	path(-11, 46, 11, 110, 0.45) -- south
	for _, sg in { -1, 1 } do
		for _, z in { -38, 38 } do
			path(math.min(sg * 34, sg * 80), z - 8, math.max(sg * 34, sg * 80), z + 8, 0.45)
		end
	end
	-- the pad terrace stays under the pads' own top (LobbyService draws the pads, 0.4 high)
	local padX = 0
	for _, p in pads do
		padX = math.max(padX, math.abs(p[1]) + padHalf + 10)
	end
	path(-padX, pads[1][2] - padHalf - 8, padX, pads[1][2] + padHalf + 8, 0.2)
	for _, p in pads do
		box("PadFrame", p[1], 0.15, p[2], padHalf * 2 + 3, 0.3, padHalf * 2 + 3, IRON)
	end

	-- the fountain in the middle
	disc("FountainBasin", 0, 0, 26, 0.7, 2.7, STONE)
	disc("FountainWater", 0, 0, 22, 2.7, 3.1, WATER, "Neon", SOFT)
	disc("FountainStem", 0, 0, 5, 2.7, 9.2, STONE)
	disc("FountainBowl", 0, 0, 11, 8.8, 10, STONE)
	disc("FountainWater", 0, 0, 9, 10, 10.4, WATER, "Neon", SOFT)
	for i = 0, 4 do
		local w = 3 - i * 0.4
		box("FountainJet", 0, 11.4 + i * 1.8, 0, w, 2 - i * 0.2, w, { 110, 225, 255 }, "Neon", {
			yaw = i * 22,
			cc = false,
			deco = true,
		})
	end

	-- the four stalls
	for _, id in { "Upgrades", "Crests", "Shop", "Index" } do
		local stall = cfg.Stalls[id]
		local roof, shade, wall = ROOFS[id][1], ROOFS[id][2], ROOFS[id][3]
		local L = frame(stall.X, stall.Z, stall.Yaw)
		local high = { cc = false }
		L("StallPlinth", 0, 0.5, 0, 34, 1, 24, STONE)
		L("StallBack", 0, 9, -9, 30, 16, 2, wall)
		for _, sg in { -1, 1 } do
			L("StallSide", sg * 14, 9, -3, 2, 16, 12, wall)
			L("StallPost", sg * 14, 9, 7, 2.6, 16, 2.6, WHITE)
			L("StallWindow", sg * 8, 11, -7.9, 6, 6, 0.3, { 130, 210, 255 }, "SmoothPlastic", SOFT)
		end
		L("KeeperStep", 0, (1 + LobbyVoxel.NpcFloor) / 2, -1, 6, LobbyVoxel.NpcFloor - 1, 4, WOOD_D, "Wood")
		L("StallCounter", 0, 3, LobbyVoxel.CounterAt, 22, 4, 4, WOOD_L, "Wood")
		L("StallCounterTop", 0, 5.4, LobbyVoxel.CounterAt, 23, 0.8, 5, { 240, 200, 140 }, "Wood")
		for i, tier in { { 36, 26, roof }, { 30, 21, shade }, { 24, 16, roof }, { 16, 10, shade } } do
			L("StallRoof", 0, 18 + (i - 1) * 2.2, -1, tier[1], 2.2, tier[2], tier[3], "SmoothPlastic", high)
		end
		for i = 0, 8 do
			local c = if i % 2 == 0 then roof else WHITE
			L("StallAwning", -14.4 + i * 3.6, 15.6, 11, 3.6, 2.6, 1, c, "SmoothPlastic", SOFT)
		end
		L(`Sign_{id}`, 0, 19, 12.6, 18, 4.2, 0.6, WOOD_D, "Wood", SOFT)
		-- what is on the counter; the shop's chests are real models that LobbyService puts there
		if id == "Upgrades" then
			for i, lx in { -8, -4, 4, 8 } do
				L("Goods", lx, 6.8 + (i % 2), 4, 2, 2 + (i % 2) * 2, 2, { 255, 100, 90 }, "Neon", SOFT)
			end
		elseif id == "Crests" then
			for _, lx in { -7, 0, 7 } do
				L("Goods", lx, 7.6, 4, 2, 3, 2, { 90, 230, 255 }, "Neon", SOFT)
			end
		elseif id == "Index" then
			for i, lx in { -8, -5, -2, 4, 7 } do
				local c = ({ { 230, 70, 80 }, { 70, 130, 230 }, { 80, 190, 100 } })[i % 3 + 1]
				L("Goods", lx, 7.2, 4, 2, 2.8, 2.6, c, "SmoothPlastic", SOFT)
			end
		end
	end

	-- the portal behind the pads: two pillars, a lintel and stepped neon squares
	local pz = cfg.PortalZ
	for _, sg in { -1, 1 } do
		box("PortalPillar", sg * 15, 15, pz, 7, 30, 7, STONE_D)
		box("PortalCap", sg * 15, 31.5, pz, 9, 3, 9, GOLD, "SmoothPlastic", { cc = false })
		box("PortalGem", sg * 15, 35, pz, 3, 4, 3, { 90, 220, 255 }, "Neon", { yaw = 45, cc = false, deco = true })
	end
	box("PortalLintel", 0, 28, pz, 37, 6, 6, STONE_D, "SmoothPlastic", { cc = false })
	for k, ring in
		{ { 23, { 170, 100, 255 } }, { 18, { 105, 55, 200 } }, { 13, { 190, 130, 255 } }, { 7, { 235, 210, 255 } } }
	do
		box("Portal", 0, 12.5, pz + (k - 1) * 0.3, ring[1], ring[1], 0.4, ring[2], "Neon", SOFT)
	end

	-- leaderboards (stand-ins: no game code is behind them yet)
	for _, sg in { -1, 1 } do
		local L = frame(sg * 34, 92, 180 + sg * 20)
		for _, side in { -1, 1 } do
			L("BoardLeg", side * 8, 6, 0, 2, 12, 2, IRON)
		end
		L("BoardPanel", 0, 13, 0, 20, 16, 1.6, { 40, 44, 64 })
		for i, c in { { 255, 200, 50 }, { 210, 215, 230 }, { 220, 140, 80 }, { 80, 190, 255 }, { 80, 190, 255 } } do
			L("BoardBar", 1, 18.5 - (i - 1) * 2.7, 1, 13, 1.7, 0.4, c, "Neon", SOFT)
			L("BoardRank", -7.5, 18.5 - (i - 1) * 2.7, 1, 1.7, 1.7, 0.4, WHITE, "SmoothPlastic", SOFT)
		end
	end

	local function lamp(x, z)
		box("LampPost", x, 4, z, 0.8, 8, 0.8, IRON)
		box("LampLight", x, 8.6, z, 2, 1.6, 2, LANT, "Neon")
		box("LampCap", x, 9.7, z, 2.6, 0.6, 2.6, IRON)
	end
	for _, at in { { 20, 48 }, { 48, 14 }, { 48, -14 }, { 20, -52 } } do
		lamp(at[1], at[2])
		lamp(-at[1], at[2])
	end

	local function tree(x, z, h)
		box("Trunk", x, h * 0.25, z, 3, h * 0.5, 3, TRUNK, "Wood")
		for _, l in { { 0, 0.68, 0, 0.62 }, { 0.18, 0.55, 0.14, 0.4 }, { -0.2, 0.6, -0.1, 0.42 }, { 0, 0.98, 0, 0.36 } } do
			local d = l[4] * h
			box("Leaves", x + l[1] * h, l[2] * h, z + l[3] * h, d, d * 0.75, d, LEAF, "Plastic", {
				cc = false,
				studs = true,
			})
		end
	end
	local function flowers(x, z, r, n)
		for _ = 1, n do
			local fx, fz = x + rand(-r, r), z + rand(-r, r)
			box("Stem", fx, 0.5, fz, 0.3, 1, 0.3, HEDGE, "SmoothPlastic", SOFT)
			box("Bloom", fx, 1.2, fz, 1, 0.7, 1, pick(FLOWERS), "SmoothPlastic", SOFT)
		end
	end
	for _, at in
		{ { 48, -68 }, { 62, 0 }, { 52, 70 }, { 112, -94 }, { 116, 0 }, { 110, 94 }, { 68, -110 }, { 70, 112 } }
	do
		for _, sg in { -1, 1 } do
			tree(sg * at[1], at[2], rand(17, 24))
			flowers(sg * at[1], at[2], 7, 9)
		end
	end

	-- a low hedge along the walkable edge, open sky above it
	for i = -hx, hx, 13 do
		for _, sg in { -1, 1 } do
			box("Hedge", i, 2, sg * (hz + 3), 12, 4, 5, HEDGE, "SmoothPlastic", FAR)
			box("Hedge", sg * (hx + 3), 2, i, 5, 4, 12, HEDGE, "SmoothPlastic", FAR)
		end
	end
	-- the houses behind it
	local function house(x, z)
		local w, h, roof = rand(24, 34), rand(22, 46), pick(HOUSE_ROOFS)
		box("House", x, h / 2, z, w, h, 26, pick(HOUSES), "SmoothPlastic", FAR)
		box("HouseRoof", x, h + 2, z, w + 4, 4, 30, roof, "SmoothPlastic", FAR)
		box("HouseRoof", x, h + 6, z, w * 0.6, 4, 18, roof, "SmoothPlastic", FAR)
	end
	for i = -hx - 20, hx + 20, 43 do
		house(i, -hz - 42)
		house(i, hz + 42)
		house(-hx - 44, i)
		house(hx + 44, i)
	end
	for _ = 1, 12 do
		local a, r, y = rand(0, 6.28), rand(180, 330), rand(100, 150)
		local cx, cz = math.sin(a) * r, math.cos(a) * r
		for _ = 1, 5 do
			local w = rand(20, 44)
			box("Cloud", cx + rand(-28, 28), y + rand(-2, 2), cz + rand(-16, 16), w, w * 0.4, w * 0.75, WHITE, nil, FAR)
		end
	end

	return items
end

-- half extent of a part on world X and Z, from its yaw
local function halfExtent(it)
	local a = math.rad(it.yaw)
	local c, s = math.abs(math.cos(a)), math.abs(math.sin(a))
	return (c * it.sx + s * it.sz) / 2, (s * it.sx + c * it.sz) / 2
end

-- Self-check: nothing but what is marked far is past the walkable edge, and nothing solid and above 2.2 studs stands on the
-- spawn, on a pad or in front of a stall.
function LobbyVoxel.check(pads, padHalf, items)
	local cfg = LobbyVoxel.Config
	local clear = {}
	local function keep(x, z, half)
		table.insert(clear, { x - half, z - half, x + half, z + half })
	end
	keep(cfg.Spawn.x, cfg.Spawn.z, 6)
	for _, p in pads do
		keep(p[1], p[2], padHalf + 1)
	end
	for id in cfg.Stalls do
		local x, z = LobbyVoxel.stallPoint(id, 0, cfg.OpenAt)
		keep(x, z, 4)
	end
	for _, it in items do
		local ex, ez = halfExtent(it)
		if not it.far then
			assert(
				math.abs(it.x) + ex <= cfg.HalfX and math.abs(it.z) + ez <= cfg.HalfZ,
				("%s at %.1f,%.1f past the walkable edge"):format(it.n, it.x, it.z)
			)
		end
		-- the fountain is round: its corners are not there, so its own radius is used
		if it.cc and not it.far and it.y + it.sy / 2 > 2.2 then
			for _, r in clear do
				assert(
					it.x + ex <= r[1] or it.x - ex >= r[3] or it.z + ez <= r[2] or it.z - ez >= r[4],
					("%s at %.1f,%.1f blocks an open spot"):format(it.n, it.x, it.z)
				)
			end
		end
		if it.deco then
			assert(not it.cc, it.n .. " deco must walk through")
		end
	end
end

-- Builds the lobby into a Folder named "LobbyMap" under `parent` and returns it. `pads` are Config.Lobby.Pads and `padHalf`
-- Config.Lobby.PadHalf: LobbyService draws the pads themselves, the terrace and the path here are made to fit them.
function LobbyVoxel.build(pads: { Vector3 }, padHalf: number, parent: Instance): Folder
	local cfg = LobbyVoxel.Config

	-- The grey plate (and Studio's default Baseplate) would fight the floor at y = 0.
	for _, name in { "Ground", "Baseplate" } do
		local old = parent:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	-- The place's spawn plate: south of the fountain, facing the pads, not seen.
	local plate = parent:FindFirstChildWhichIsA("SpawnLocation")
	if plate then
		plate.CFrame = CFrame.new(cfg.Spawn.x, 0.7 + plate.Size.Y / 2, cfg.Spawn.z)
		plate.Transparency, plate.CanCollide = 1, false
		local decal = plate:FindFirstChildOfClass("Decal")
		if decal then
			decal:Destroy()
		end
	end

	local map = Instance.new("Folder")
	map.Name = "LobbyMap"

	for _, g in LobbyVoxel.grounds() do
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.Material, p.Color = g.n, true, Enum.Material[g.m], Color3.fromRGB(g.c[1], g.c[2], g.c[3])
		p.Size, p.CFrame = Vector3.new(g.hx * 2, 2, g.hz * 2), CFrame.new(0, g.top - 1, 0)
		p.TopSurface = if g.studs then Enum.SurfaceType.Studs else Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = map
	end

	-- invisible wall on the walkable edge, overhanging at the corners so there is no seam
	local wx, wz, th, h = cfg.HalfX, cfg.HalfZ, 4, cfg.BarrierHeight
	local function barrier(name: string, sx: number, sz: number, px: number, pz: number)
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.Transparency = name, true, 1
		p.Size, p.CFrame = Vector3.new(sx, h, sz), CFrame.new(px, h / 2, pz)
		p.Parent = map
	end
	barrier("BarrierN", wx * 2 + th * 2, th, 0, -wz - th / 2)
	barrier("BarrierS", wx * 2 + th * 2, th, 0, wz + th / 2)
	barrier("BarrierW", th, wz * 2 + th * 2, -wx - th / 2, 0)
	barrier("BarrierE", th, wz * 2 + th * 2, wx + th / 2, 0)

	local padList = {}
	for _, at in pads do
		table.insert(padList, { at.X, at.Z })
	end
	local random = Random.new(cfg.Seed)
	local items = LobbyVoxel.layout(padList, padHalf, function()
		return random:NextNumber()
	end)
	local props = Instance.new("Folder")
	props.Name = "Props"
	props.Parent = map
	for _, it in items do
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.CanCollide = it.n, true, it.cc
		p.Color, p.Material = Color3.fromRGB(it.c[1], it.c[2], it.c[3]), Enum.Material[it.m]
		p.TopSurface = if it.studs then Enum.SurfaceType.Studs else Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		local cf = CFrame.new(it.x, it.y, it.z) * CFrame.Angles(0, math.rad(it.yaw), 0)
		if it.s == "CylY" then -- Roblox cylinders run along X: turn upright, swap extents
			p.Shape, p.Size = Enum.PartType.Cylinder, Vector3.new(it.sy, it.sx, it.sz)
			cf = cf * CFrame.Angles(0, 0, math.rad(90))
		else
			p.Size = Vector3.new(it.sx, it.sy, it.sz)
		end
		p.CFrame = cf
		if it.deco then -- ignored by raycasts and casts no shadow
			p.CanQuery, p.CanTouch, p.CastShadow = false, false, false
		end
		p.Parent = props
	end

	map.Parent = parent
	return map
end

return LobbyVoxel
