--!nonstrict
-- The lobby map (owner, 2026-12-24: replaces the shrine courtyard): a wide open town square in studded blocks. A round
-- paved plaza with a fountain, four stalls round it that each open a window (Upgrades, Crests, Chest Shop, Index), the
-- party pads and a big portal to the north, two leaderboard stand-ins to the south, ponds, gazebos, benches, trees, lamps
-- and flowers, and a ring of houses on the edge of the ground. No fence: everything up to that edge can be walked on.
-- layout() is plain maths so a Lune spec can run it (tests/LobbyVoxel.spec); build() needs Roblox. Made by LobbyService when
-- a lobby server starts. X is east, Y up, Z south; the floor is y = 0; the player faces north (-Z) from the spawn.

local LobbyVoxel = {}

LobbyVoxel.Config = {
	HalfX = 165, -- walkable ground 330 x 330, houses included; an invisible barrier on its edge stops a fall
	HalfZ = 165,
	Seed = 3,
	BarrierHeight = 200, -- over the highest roof plus a double jump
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

local GRASS, DIRT = { 98, 196, 72 }, { 150, 106, 70 }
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
		{ n = "Yard", hx = cfg.HalfX + 3, hz = cfg.HalfZ + 3, top = 0, c = GRASS, m = "Plastic", studs = true },
	}
end

-- half extent of a part on world X and Z, from its yaw
local function halfExtent(it)
	local a = math.rad(it.yaw)
	local c, s = math.abs(math.cos(a)), math.abs(math.sin(a))
	return (c * it.sx + s * it.sz) / 2, (s * it.sx + c * it.sz) / 2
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
			L("StallRoof", 0, 18 + (i - 1) * 2.2, -1, tier[1], 2.2, tier[2], tier[3])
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
			box("Leaves", x + l[1] * h, l[2] * h, z + l[3] * h, d, d * 0.75, d, LEAF, "Plastic", { studs = true })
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

	-- the houses on the edge of the ground, fronts to the square
	local function house(x, z, yaw)
		local L = frame(x, z, yaw)
		local w, h, roof = math.floor(rand(24, 34)), math.floor(rand(24, 36)), pick(HOUSE_ROOFS)
		L("House", 0, h / 2, 0, w, h, 26, pick(HOUSES))
		L("HouseBase", 0, 1, 0, w + 1, 2, 27, STONE_D)
		L("HouseRoof", 0, h + 2, 0, w + 4, 4, 30, roof)
		L("HouseRoof", 0, h + 6, 0, w * 0.6, 4, 18, roof)
		L("Chimney", w * 0.25, h + 8, -5, 3, 8, 3, STONE_D)
		L("Door", 0, 5, 13.2, 6, 10, 0.4, WOOD_D, "Wood", SOFT)
		L("DoorKnob", 1.8, 5, 13.5, 0.7, 0.7, 0.3, GOLD, "SmoothPlastic", SOFT)
		L("Awning", 0, 11.2, 14.8, 9, 1, 4, roof) -- a step up to the roof
		for y = 16, h - 5, 10 do
			for _, sg in { -1, 1 } do
				L("WindowFrame", sg * w * 0.25, y, 13.1, 6.4, 6.4, 0.3, WHITE, "SmoothPlastic", SOFT)
				L("Window", sg * w * 0.25, y, 13.3, 5, 5, 0.3, { 120, 200, 250 }, "SmoothPlastic", SOFT)
				L("WindowBox", sg * w * 0.25, y - 3.8, 13.6, 6.4, 1, 1.4, WOOD_L, "Wood", SOFT)
				L("WindowFlowers", sg * w * 0.25, y - 3, 13.6, 5.4, 0.8, 1, pick(FLOWERS), "SmoothPlastic", SOFT)
			end
		end
	end
	for i = 0, 7 do
		local x = -146 + i * 292 / 7
		house(x, -146, 0)
		house(x, 146, 180)
	end
	for i = 0, 5 do
		local z = -105 + i * 42
		house(-146, z, 90)
		house(146, z, -90)
	end
	box("Earth", 0, -10, 0, hx * 2 + 2, 16, hz * 2 + 2, DIRT, "SmoothPlastic", FAR)

	-- a pond between the stalls of each side, with a little arched bridge over it
	for _, sg in { -1, 1 } do
		local x = sg * 90
		box("PondRim", x, 0.3, 0, 26, 0.6, 24, STONE)
		box("PondWater", x, 0.65, 0, 22, 0.2, 20, WATER, "SmoothPlastic", SOFT)
		for _ = 1, 5 do
			box("LilyPad", x + rand(-9, 9), 0.8, rand(-8, 8), 2.2, 0.1, 2.2, LEAF, "SmoothPlastic", SOFT)
		end
		for k = -2, 2 do
			box(
				"Bridge",
				x + k * 5.6,
				1.5 - math.abs(k) * 0.45,
				0,
				5.6,
				0.5,
				6,
				if k % 2 == 0 then WOOD_L else WOOD_D,
				"Wood"
			)
		end
	end

	-- gazebos by the portal
	for _, sg in { -1, 1 } do
		local x, z = sg * 80, -82
		box("GazeboFloor", x, 0.4, z, 18, 0.8, 18, WOOD_L, "Wood")
		for _, dx in { -7.5, 7.5 } do
			for _, dz in { -7.5, 7.5 } do
				box("GazeboPost", x + dx, 6.8, z + dz, 1.4, 12, 1.4, WHITE)
			end
		end
		for i, w in { 22, 16, 9, 3 } do
			box("GazeboRoof", x, 13 + i * 1.6, z, w, 1.6, w, if i % 2 == 0 then WHITE else { 230, 90, 110 })
		end
		box("GazeboTable", x, 2.4, z, 5, 0.6, 5, WOOD_D, "Wood")
		box("GazeboTable", x, 1.4, z, 1.2, 1.4, 1.2, WOOD_D, "Wood")
	end

	-- benches round the plaza, facing the fountain
	for _, at in
		{ { -45, 0, 90 }, { 45, 0, -90 }, { -24, -40, 30 }, { 24, -40, -30 }, { -24, 40, 150 }, { 24, 40, -150 } }
	do
		local L = frame(at[1], at[2], at[3])
		L("Bench", 0, 1.6, 0, 8, 0.5, 2.4, WOOD_L, "Wood")
		L("Bench", 0, 3, -1.1, 8, 1.6, 0.4, WOOD_L, "Wood")
		for _, side in { -1, 1 } do
			L("BenchLeg", side * 3.4, 1, 0, 0.6, 1.4, 2.2, IRON)
		end
	end

	-- planters with flowers beside the road to the portal and banners along it
	for _, sg in { -1, 1 } do
		for _, z in { -58, -72 } do
			box("Planter", sg * 15, 1, z, 5, 1.4, 5, STONE)
			flowers(sg * 15, z, 1.8, 5)
			box("BannerPole", sg * 20, 7, z, 0.6, 14, 0.6, IRON)
			box(
				"Banner",
				sg * 20 - sg * 2,
				11,
				z,
				3.4,
				5,
				0.3,
				if z == -58 then { 170, 100, 255 } else GOLD,
				"SmoothPlastic",
				SOFT
			)
		end
	end

	-- crates and barrels beside the stalls
	for id, stall in cfg.Stalls do
		local L = frame(stall.X, stall.Z, stall.Yaw)
		L("Crate", -20, 2, 2, 4, 4, 4, WOOD_L, "Wood")
		L("Crate", -20.4, 5.2, 1.6, 2.4, 2.4, 2.4, WOOD_D, "Wood", { yaw = 25 })
		local bx, bz = LobbyVoxel.stallPoint(id, 20, 3)
		disc("Barrel", bx, bz, 3.4, 0, 4.4, WOOD_D, "Wood")
		disc("BarrelBand", bx, bz, 3.6, 3, 3.5, IRON, "SmoothPlastic", SOFT)
	end

	for _, at in { { 16, 66 }, { 16, 92 }, { 62, -28 }, { 62, 28 } } do
		lamp(at[1], at[2])
		lamp(-at[1], at[2])
	end

	-- tufts, stones and flowers over the grass that is still bare
	local function free(x, z)
		for _, it in items do
			local ex, ez = halfExtent(it)
			if math.abs(x - it.x) < ex + 2 and math.abs(z - it.z) < ez + 2 then
				return false
			end
		end
		return true
	end
	local placed, tries = 0, 0
	while placed < 160 and tries < 2000 do
		tries += 1
		local x, z = rand(-hx + 32, hx - 32), rand(-hz + 32, hz - 32)
		if free(x, z) then
			placed += 1
			if placed % 4 == 0 then
				local w = rand(1.2, 2.4)
				box("Stone", x, w * 0.3, z, w, w * 0.6, w * 0.8, { 150, 152, 158 }, "SmoothPlastic", SOFT)
			elseif placed % 4 == 1 then
				flowers(x, z, 1.2, 2)
			else
				for i = -1, 1 do
					local h = rand(0.8, 1.6)
					box("Tuft", x + i * 0.5, h / 2, z + rand(-0.5, 0.5), 0.35, h, 0.35, LEAF, "SmoothPlastic", SOFT)
				end
			end
		end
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

-- Self-check: nothing but what is marked far is past the walkable edge, and nothing solid between 2.2 and 6 studs up stands on the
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
		if it.cc and not it.far and it.y + it.sy / 2 > 2.2 and it.y - it.sy / 2 < 6 then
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
