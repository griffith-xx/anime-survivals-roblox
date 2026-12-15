--!nonstrict
-- The ninja village arena, from the owner's Ninja.luau (2026-12-15): a walled village courtyard. An open sand yard with
-- light rings (low walk-through decor on it), a low stone wall on the walkable edge, a ring of ninja houses with stepped
-- tile roofs, an outer stone wall with a watchtower on each corner and a big wooden gate on the north side, oaks and
-- sakura outside the wall, mountains beyond. The same size as the forest and farm arenas.
-- The 10-stud strip beyond the low wall is kept empty (enemy spawn strip, 2-10 studs).
-- layout() is plain maths so a Lune spec can run it (tests/NinjaArena.spec); build() needs Roblox. Made by MapService when
-- a run starts. X is east, Y up, Z south.
-- The owner's file puts the arena floor at y = 1. The enemy, gem and grave heights assume y = 0, so layout() keeps the
-- owner's numbers and build() lowers everything by LIFT.
local NinjaArena = {}

local SPAWN_CLEAR = 10 -- nothing but the low wall within this of the walkable edge: enemies appear there
local DECOR_STEP = 10 -- spacing of the low patches on the yard
local BARRIER_HEIGHT = 80
local OUTSIDE_HALF = 700 -- the grass past the village ground, so no void shows
local LIFT = 1

local BASE = 0.75 -- top of the village ground; props outside the low wall stand on it

local PLASTERS = { { 236, 226, 200 }, { 226, 210, 178 }, { 240, 232, 212 } }
local ROOFS = { { 46, 98, 62 }, { 34, 86, 92 }, { 130, 40, 48 } } -- green, teal, maroon
local STONE = { 138, 136, 130 }
local BRICK = { 150, 148, 142 }
local TIMBER = { 92, 60, 38 }
local DARK = { 40, 30, 26 }
local DOOR = { 66, 42, 30 }
local PAPER = { 250, 238, 200 }
local LANT = { 255, 214, 130 }
local BANNER = { 222, 118, 38 }
local PINKS = { { 244, 176, 198 }, { 236, 150, 180 }, { 250, 200, 214 } }
local LEAVES = { { 60, 110, 56 }, { 76, 128, 62 }, { 52, 98, 52 } }
local FLOOR = { 206, 176, 120 }
local RING = { 236, 214, 168 }

-- Returns a flat list of parts: {n, s = Block|CylY|Ball|Wedge, x,y,z (centre), sx,sy,sz, yaw, rx, c = {r,g,b}, m, cc, deco, far}
-- Orientation of a part is Ry(yaw) * Rx(rx); a CylY stands on its Y axis. far = outside the walls, exempt from bounds.
-- Every prop of the village, from `random` (a function that gives a number from 0 up to but not including 1).
function NinjaArena.layout(cfg, random)
	local function rand(a, b)
		return a + random() * (b - a)
	end
	local function pick(t)
		return t[math.floor(random() * #t) + 1]
	end
	local items = {}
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
			rx = o.rx or 0,
			c = c,
			m = m,
			cc = o.cc ~= false,
			deco = o.deco,
			far = o.far,
		})
	end
	-- a prop with its own frame: lx / lz are measured from its centre and turned by yaw; its front is local +Z
	local function frame(cx, cz, yaw)
		local a = math.rad(yaw)
		local ca, sa = math.cos(a), math.sin(a)
		return function(n, s, lx, y, lz, sx, sy, sz, c, m, o)
			o = o or {}
			add(
				n,
				s,
				cx + lx * ca + lz * sa,
				y,
				cz - lx * sa + lz * ca,
				sx,
				sy,
				sz,
				c,
				m,
				{ yaw = yaw, rx = o.rx, cc = o.cc }
			)
		end
	end

	local walkX, walkZ = cfg.HalfX - cfg.Margin, cfg.HalfZ - cfg.Margin
	local keepX, keepZ = walkX + SPAWN_CLEAR, walkZ + SPAWN_CLEAR
	local outX, outZ = cfg.HalfX + cfg.BandDepth, cfg.HalfZ + cfg.BandDepth

	-- low stone wall on the walkable edge, a lantern pier every ~24 studs
	local function span(half, step)
		local n = math.ceil(2 * half / step)
		local t = {}
		for i = 0, n do
			table.insert(t, -half + 2 * half * i / n)
		end
		return t
	end
	for _, sg in { -1, 1 } do
		add("FenceWall", "Block", 0, 1 + 1.75, sg * walkZ, 2 * walkX, 3.5, 1.6, STONE, "Cobblestone")
		add("FenceCap", "Block", 0, 1 + 3.75, sg * walkZ, 2 * walkX + 0.6, 0.5, 2.2, BRICK, "Slate")
		add("FenceWall", "Block", sg * walkX, 1 + 1.75, 0, 1.6, 3.5, 2 * walkZ, STONE, "Cobblestone")
		add("FenceCap", "Block", sg * walkX, 1 + 3.75, 0, 2.2, 0.5, 2 * walkZ + 0.6, BRICK, "Slate")
	end
	local function pier(x, z)
		add("FencePier", "Block", x, 1 + 2.75, z, 2.4, 5.5, 2.4, BRICK, "Slate")
		add("FenceLantern", "Ball", x, 1 + 5.5 + 0.9, z, 1.8, 1.8, 1.8, LANT, "Neon")
	end
	for _, x in span(walkX, 24) do
		for _, sg in { -1, 1 } do
			pier(x, sg * walkZ)
		end
	end
	for i, z in span(walkZ, 24) do
		if i > 1 and z < walkZ - 1 then -- corners already have a pier from the x rows
			for _, sg in { -1, 1 } do
				pier(sg * walkX, z)
			end
		end
	end

	-- ninja house: plaster walls in a timber frame, porch, awning, paper windows, stepped hip roof of tiles
	local function house(cx, cz, yaw, w, d, wallH, roof)
		local L = frame(cx, cz, yaw)
		local plaster = pick(PLASTERS)
		local y1 = BASE + 1.2 -- floor level, on top of the plinth
		L("Plinth", "Block", 0, BASE + 0.6, 0, w + 1, 1.2, d + 1, STONE, "Cobblestone")
		L("Wall", "Block", 0, y1 + wallH / 2, 0, w - 0.4, wallH, d - 0.4, plaster, "SmoothPlastic")
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				L("Post", "Block", sx * w / 2, y1 + wallH / 2 + 0.3, sz * d / 2, 0.9, wallH + 0.6, 0.9, TIMBER, "Wood")
			end
		end
		for _, sg in { -1, 1 } do
			L("Beam", "Block", 0, y1 + wallH - 0.2, sg * d / 2, w + 0.9, 0.9, 0.9, TIMBER, "Wood")
			L("Beam", "Block", sg * w / 2, y1 + wallH - 0.2, 0, 0.9, 0.9, d + 0.9, TIMBER, "Wood")
		end
		L("Door", "Block", 0, y1 + 3.1, d / 2 - 0.1, 3.8, 6.2, 0.5, DOOR, "Wood")
		L("DoorFrame", "Block", 0, y1 + 6.45, d / 2 - 0.1, 4.8, 0.7, 0.8, TIMBER, "Wood")
		for _, sg in { -1, 1 } do
			local wx = sg * (w / 4 + 1)
			L("Shoji", "Block", wx, y1 + 4.6, d / 2 - 0.1, 3.2, 3.2, 0.4, PAPER, "SmoothPlastic")
			L("Bar", "Block", wx, y1 + 4.6, d / 2 + 0.15, 0.25, 3.4, 0.2, TIMBER, "Wood")
			L("Bar", "Block", wx, y1 + 4.6, d / 2 + 0.15, 3.4, 0.25, 0.2, TIMBER, "Wood")
		end
		L("Porch", "Block", 0, y1 + 0.2, d / 2 + 1.4, w - 2, 0.4, 2.8, TIMBER, "Wood")
		-- second storey: balcony ledge and rail, upper paper windows
		L("Balcony", "Block", 0, y1 + 8.7, d / 2 + 0.8, w - 1, 0.4, 1.6, TIMBER, "Wood")
		L("BalconyRail", "Block", 0, y1 + 9.7, d / 2 + 1.5, w - 1, 0.5, 0.3, TIMBER, "Wood")
		for _, sg in { -1, 1 } do
			L("Shoji", "Block", sg * (w / 4 + 1), y1 + 10.3, d / 2 - 0.1, 3.2, 2.6, 0.4, PAPER, "SmoothPlastic")
		end
		-- awning over the door, tilted down away from the wall; striped red and white on some houses
		if random() < 0.4 then
			for i, ax in { -2.4, -0.8, 0.8, 2.4 } do
				local col = if i % 2 == 0 then { 240, 234, 222 } else { 196, 52, 46 }
				L("Awning", "Block", ax, y1 + 7.0, d / 2 + 1.4, 1.6, 0.35, 3.2, col, "Fabric", { rx = 18 })
			end
		else
			L("Awning", "Block", 0, y1 + 7.0, d / 2 + 1.4, 6.4, 0.35, 3.2, TIMBER, "Wood", { rx = 18 })
		end
		-- hip roof as four stepped tiers (the reference is voxel art): each tier is one step smaller on every side
		local rw, rd = w + 4, d + 4
		local e = y1 + wallH + 0.2 -- eave height
		for k = 0, 3 do
			local lift = k * 5
			local col = { math.min(roof[1] + lift, 255), math.min(roof[2] + lift, 255), math.min(roof[3] + lift, 255) }
			L("Roof", "Block", 0, e + 0.5 + k * 0.95, 0, rw - k * rd / 4, 1.0, rd * (1 - k / 4), col, "Slate")
		end
		L("Ridge", "Block", 0, e + 0.5 + 3 * 0.95 + 0.8, 0, rw - 0.75 * rd + 0.6, 0.8, 1.8, TIMBER, "Slate")
		for _, sx in { -1, 1 } do
			local lx = sx * (w / 2 - 2.6)
			L("Lantern", "Ball", lx, e - 1.0, d / 2 + 1.1, 1.5, 1.5, 1.5, LANT, "Neon", { cc = false })
			L("String", "Block", lx, e + 0.2, d / 2 + 1.1, 0.12, 0.9, 0.12, TIMBER, "Wood", { cc = false })
		end
	end

	-- near row: a continuous ring of houses just outside the spawn strip, facing the yard.
	-- front faces local +Z, so yaw 0 = north row, 180 = south, 90 = west, 270 = east
	local sides = {
		{ yaw = 0, base = keepZ, half = keepX, sx = 0, sz = -1 },
		{ yaw = 180, base = keepZ, half = keepX, sx = 0, sz = 1 },
		{ yaw = 90, base = keepX, half = keepZ - 1, sx = -1, sz = 0 },
		{ yaw = 270, base = keepX, half = keepZ - 1, sx = 1, sz = 0 },
	}
	for _, sd in sides do
		local t, prev, tall = -sd.half, nil, false
		while true do
			local w = rand(14, 19)
			if t + w > sd.half then
				break
			end
			-- the north row leaves a forecourt in front of the gate
			if not (sd.yaw == 0 and t < 24 and t + w > -24) then
				local roof = pick(ROOFS)
				while roof == prev do
					roof = pick(ROOFS)
				end
				prev = roof
				tall = not tall -- neighbours differ in height so their overlapping eaves never share a plane
				local d = rand(15, 16.5)
				local off = sd.base + 2 + d / 2 + 2.5
				local tt = t + w / 2
				local cx = if sd.sx == 0 then tt else sd.sx * off
				local cz = if sd.sz == 0 then tt else sd.sz * off
				house(cx, cz, sd.yaw, w, d, (if tall then 12.2 else 10.6) + rand(-0.2, 0.2), roof)
			end
			t += w + 1
		end
	end

	-- outer wall: stone brick, 8 high, a buttress every ~28 studs on the inside
	local function outerWall(x, z, sx, sz)
		add("OuterWall", "Block", x, BASE + 4, z, sx, 8, sz, BRICK, "Cobblestone")
		add(
			"OuterCap",
			"Block",
			x,
			BASE + 8.5,
			z,
			if sx > sz then sx + 1 else 4,
			1,
			if sx > sz then 4 else sz + 1,
			STONE,
			"Slate"
		)
	end
	outerWall(0, -(outZ - 1.5), 2 * outX, 3)
	outerWall(0, outZ - 1.5, 2 * outX, 3)
	outerWall(-(outX - 1.5), 0, 3, 2 * outZ)
	outerWall(outX - 1.5, 0, 3, 2 * outZ)
	for _, x in span(outX - 12, 28) do
		for _, sg in { -1, 1 } do
			add(
				"OuterPier",
				"Block",
				x,
				BASE + 4.6,
				sg * (outZ - 1.5 - 2.2),
				3.2,
				9.2,
				1.4,
				STONE,
				"Cobblestone",
				{ cc = false }
			)
		end
	end

	-- watchtower on each corner: stepped stone base, timber room, open balcony under a hip roof, banners, lanterns.
	-- Scale 1.2 gives a 24-stud base, which fills the corner between the house rows and the walls.
	local function tower(sx, sz)
		local k = 1.2
		local T = frame(sx * (outX - 12), sz * (outZ - 12), 0)
		for i = 0, 2 do
			local w = k * (20 - 2 * i)
			T("TowerBase", "Block", 0, BASE + k * (3 + 6 * i), 0, w, k * 6, w, BRICK, "Cobblestone")
		end
		local y0 = BASE + k * 18
		T("TowerRoom", "Block", 0, y0 + k * 4, 0, k * 11.6, k * 8, k * 11.6, PLASTERS[1], "SmoothPlastic")
		for _, px in { -1, 1 } do
			for _, pz in { -1, 1 } do
				T("TowerPost", "Block", px * k * 5.8, y0 + k * 4, pz * k * 5.8, k, k * 8, k, TIMBER, "Wood")
			end
		end
		for _, sg in { -1, 1 } do
			T("Shoji", "Block", 0, y0 + k * 4.4, sg * k * 5.9, k * 5, k * 3.4, 0.3, PAPER, "SmoothPlastic")
			T("Shoji", "Block", sg * k * 5.9, y0 + k * 4.4, 0, 0.3, k * 3.4, k * 5, PAPER, "SmoothPlastic")
		end
		T("Deck", "Block", 0, y0 + k * 8.3, 0, k * 16, 0.6, k * 16, TIMBER, "Wood")
		for _, sg in { -1, 1 } do
			T("Rail", "Block", 0, y0 + k * 9.6, sg * k * 7.8, k * 16, 0.5, 0.4, TIMBER, "Wood")
			T("Rail", "Block", sg * k * 7.8, y0 + k * 9.6, 0, 0.4, 0.5, k * 16, TIMBER, "Wood")
		end
		T("Cabin", "Block", 0, y0 + k * 11.1, 0, k * 8, k * 5, k * 8, PLASTERS[2], "SmoothPlastic")
		for _, px in { -1, 1 } do
			for _, pz in { -1, 1 } do
				T("TowerPost", "Block", px * k * 7.2, y0 + k * 11.6, pz * k * 7.2, 0.9, k * 6, 0.9, TIMBER, "Wood")
				T(
					"Lantern",
					"Ball",
					px * k * 8.6,
					y0 + k * 13.4,
					pz * k * 8.6,
					1.5,
					1.5,
					1.5,
					LANT,
					"Neon",
					{ cc = false }
				)
			end
		end
		for i = 0, 3 do
			local w = k * (22 - 5 * i)
			T("Roof", "Block", 0, y0 + k * 15.1 + i * 1.2, 0, w, 1.3, w, ROOFS[1], "Slate")
		end
		-- banners hang on the two faces of the base that look into the village
		T("Banner", "Block", 0, BASE + k * 14.5, -sz * k * 8.15, k * 1.6, k * 6, 0.2, BANNER, "Fabric", { cc = false })
		T("Banner", "Block", -sx * k * 8.15, BASE + k * 14.5, 0, 0.2, k * 6, k * 1.6, BANNER, "Fabric", { cc = false })
	end
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			tower(sx, sz)
		end
	end

	-- gate in the north wall: stone pillars, a wooden double door with iron bands, orange banners
	local G = frame(0, -(outZ - 1.5), 0)
	for _, sg in { -1, 1 } do
		G("GatePillar", "Block", sg * 13, BASE + 11, 0, 6, 22, 6, BRICK, "Cobblestone")
		G("GatePillarCap", "Block", sg * 13, BASE + 22.5, 0, 6.8, 1, 6.8, STONE, "Slate")
		G("GateDoor", "Block", sg * 5, BASE + 8, 1.0, 9.6, 16, 1.2, { 150, 104, 60 }, "Wood")
		G("GateBanner", "Block", sg * 13, BASE + 14, 3.2, 2.4, 10, 0.25, BANNER, "Fabric", { cc = false })
	end
	G("GateWall", "Block", 0, BASE + 8, 0, 26, 16, 3, BRICK, "Cobblestone")
	G("GateLintel", "Block", 0, BASE + 20.5, 0, 32, 3, 5, STONE, "Cobblestone")
	for _, by in { 3, 8, 13 } do
		G("GateBand", "Block", 0, BASE + by, 1.7, 19.6, 0.9, 0.3, DARK, "Metal", { cc = false })
	end

	-- trees outside the wall: big oaks (voxel-style stacked blobs) and the odd sakura
	local function oak(x, z)
		local h = rand(24, 34)
		add(
			"OutTrunk",
			"CylY",
			x,
			BASE + h * 0.3,
			z,
			h * 0.09,
			h * 0.6,
			h * 0.09,
			{ 96, 66, 42 },
			"Wood",
			{ far = true }
		)
		for i = 1, 5 do
			local d = h * (0.58 - 0.08 * (i - 1))
			local a = rand(0, 6.28)
			add(
				"OutCanopy",
				"Ball",
				x + math.cos(a) * h * 0.06,
				BASE + h * (0.52 + 0.13 * (i - 1)),
				z + math.sin(a) * h * 0.06,
				d,
				d,
				d,
				pick(LEAVES),
				"Grass",
				{ cc = false, far = true }
			)
		end
	end
	local function sakura(x, z)
		local h = rand(16, 22)
		add("OutTrunk", "CylY", x, BASE + h * 0.3, z, 1.8, h * 0.6, 1.8, { 96, 66, 46 }, "Wood", { far = true })
		for i = 1, 3 do
			local d = h * (0.62 - 0.12 * (i - 1))
			local a = rand(0, 6.28)
			add(
				"OutCanopy",
				"Ball",
				x + math.cos(a) * 1.2,
				BASE + h * (0.5 + 0.22 * (i - 1)),
				z + math.sin(a) * 1.2,
				d,
				d,
				d,
				pick(PINKS),
				"SmoothPlastic",
				{ cc = false, far = true }
			)
		end
	end
	local function tree(x, z)
		if random() < 0.2 then
			sakura(x, z)
		else
			oak(x, z)
		end
	end
	local t = -(outX + 30)
	while t <= outX + 30 do
		tree(t + rand(-4, 4), -(outZ + rand(14, 40)))
		tree(t + rand(-4, 4), outZ + rand(14, 40))
		t += 24
	end
	t = -(outZ - 10)
	while t <= outZ - 10 do
		tree(-(outX + rand(14, 40)), t + rand(-4, 4))
		tree(outX + rand(14, 40), t + rand(-4, 4))
		t += 24
	end

	-- mountains: four crossed wedges, far beyond the walls, cold blue-grey
	local function mountain(x, z, h, W, c)
		local yaw = rand(0, 360)
		for i = 0, 3 do
			local turn = yaw + (i // 2) * 90 + (if i % 2 == 0 then 90 else -90)
			local a = math.rad(turn)
			add(
				"Mountain",
				"Wedge",
				x - W / 4 * math.sin(a),
				BASE + h / 2,
				z - W / 4 * math.cos(a),
				W * 0.3,
				h,
				W / 2,
				c,
				"SmoothPlastic",
				{ yaw = turn, cc = false, far = true }
			)
		end
	end
	for _, sd in { { 0, -1 }, { 0, 1 }, { 1, 0 }, { -1, 0 } } do
		local n = if sd[1] == 0 then 9 else 6
		for i = 0, n - 1 do
			local tm = (i - (n - 1) / 2) * 150 + rand(-30, 30)
			local dist = rand(220, 300)
			local x = if sd[1] == 0 then tm else sd[1] * (outX + dist)
			local z = if sd[1] == 0 then sd[2] * (outZ + dist) else tm
			local h = rand(55, 90)
			local k = rand(0, 14)
			mountain(x, z, h, h * 2, { 104 + k, 122 + k, 146 + k })
		end
	end

	-- yard: light concentric rings on the sand, and a thin square line (visual only, thin, walk-through)
	local function flat(n, s, x, z, sx, sz, top, c, m, o)
		add(n, s, x, top - 0.06, z, sx, 0.12, sz, c, m, o)
	end
	local paving = { deco = true, cc = false }
	flat("PavingRim", "CylY", 0, 0, 82, 82, 1.10, RING, "Sand", paving)
	flat("PavingDisc", "CylY", 0, 0, 76, 76, 1.16, FLOOR, "Sand", paving)
	flat("PavingRing", "CylY", 0, 0, 54, 54, 1.22, RING, "Sand", paving)
	flat("PavingCore", "CylY", 0, 0, 50, 50, 1.28, FLOOR, "Sand", paving)
	flat("PavingDot", "CylY", 0, 0, 22, 22, 1.34, RING, "Sand", paving)
	flat("PavingDot", "CylY", 0, 0, 18, 18, 1.40, FLOOR, "Sand", paving)
	for _, sg in { -1, 1 } do
		flat("PavingLine", "Block", 0, sg * (walkZ - 8), 2 * (walkX - 8), 0.8, 1.08, RING, "Sand", paving)
		flat("PavingLine", "Block", sg * (walkX - 8), 0, 0.8, 2 * (walkZ - 8), 1.08, RING, "Sand", paving)
	end

	local function deco(n, s, x, y, z, sx, sy, sz, c, m, o)
		o = o or {}
		o.cc, o.deco = false, true
		add(n, s, x, y, z, sx, sy, sz, c, m, o)
	end
	local BLADES = { { 120, 140, 70 }, { 140, 150, 80 }, { 104, 128, 62 } } -- dry olive tufts on sand
	-- a stone lantern: deco (walk-through) on the yard, solid in the gate forecourt
	local function stoneLantern(x, z, solid)
		local put = if solid then add else deco
		put("LanternBase", "Block", x, 1.3, z, 1.2, 0.6, 1.2, { 136, 134, 128 }, "Slate")
		put("LanternPost", "Block", x, 2.3, z, 0.6, 1.4, 0.6, { 136, 134, 128 }, "Slate")
		put("LanternHead", "Block", x, 3.5, z, 1.5, 1.0, 1.5, LANT, "Neon")
		put("LanternCap", "Block", x, 4.2, z, 2.2, 0.4, 2.2, { 100, 98, 100 }, "Slate")
	end
	for _, sx in { -34, -22, 22, 34 } do -- the forecourt in front of the gate is on the village ground, outside the yard
		stoneLantern(sx, -(keepZ + 8), true)
	end

	local gx, gz = walkX - 6, walkZ - 6
	local nx, nz = math.floor(2 * gx / DECOR_STEP), math.floor(2 * gz / DECOR_STEP)
	for i = 0, nx - 1 do
		for k = 0, nz - 1 do
			local x = -gx + 2 * gx * (i + random()) / nx
			local z = -gz + 2 * gz * (k + random()) / nz
			local r = random()
			if random() < 0.4 and x * x + z * z > 46 ^ 2 then -- darker / lighter sand, flat, breaks up the floor
				local dia, shade = rand(5, 8), rand(-14, 10)
				flat(
					"SandPatch",
					"CylY",
					x + rand(-1.5, 1.5),
					z + rand(-1.5, 1.5),
					dia,
					dia,
					1.03 + random() * 0.04,
					{ FLOOR[1] + shade, FLOOR[2] + shade, FLOOR[3] + shade },
					"Sand",
					paving
				)
			end
			if x * x + z * z > 46 ^ 2 then -- keep the ringed circle clean
				if r < 0.30 then
					for b = 1, 7 do
						local h = rand(0.9, 1.9)
						deco(
							"Grass",
							"Wedge",
							x + rand(-1.8, 1.8),
							1 + h / 2,
							z + rand(-1.8, 1.8),
							0.25,
							h,
							0.6,
							BLADES[b % 3 + 1],
							"SmoothPlastic",
							{ yaw = rand(0, 360) }
						)
					end
				elseif r < 0.55 then
					for _ = 1, 9 do
						deco(
							"Petal",
							"Block",
							x + rand(-3, 3),
							1.1,
							z + rand(-3, 3),
							0.5,
							0.05,
							0.35,
							pick(PINKS),
							"SmoothPlastic",
							{ yaw = rand(0, 360) }
						)
					end
				elseif r < 0.73 then
					for s = 0, 2 do
						local dia = rand(2, 3)
						deco(
							"StepStone",
							"CylY",
							x + (s - 1) * 3.2 + rand(-0.5, 0.5),
							1.12,
							z + rand(-1, 1),
							dia,
							0.25,
							dia,
							{ 138, 136, 130 },
							"Slate"
						)
					end
				elseif r < 0.81 then
					deco("Stump", "CylY", x, 2.0, z, 1.8, 2.0, 1.8, { 150, 104, 64 }, "Wood")
					deco("StumpTop", "CylY", x, 3.03, z, 1.5, 0.06, 1.5, { 196, 156, 104 }, "Wood")
				elseif r < 0.90 then
					local lean = rand(-12, 12)
					deco(
						"Kunai",
						"Block",
						x,
						1.7,
						z,
						0.25,
						1.8,
						0.08,
						{ 150, 156, 164 },
						"Metal",
						{ yaw = rand(0, 360), rx = lean }
					)
					deco(
						"KunaiGrip",
						"Block",
						x,
						3.0,
						z,
						0.2,
						0.9,
						0.2,
						{ 50, 36, 30 },
						"Fabric",
						{ yaw = rand(0, 360), rx = lean }
					)
				else
					stoneLantern(x, z)
				end
			end
		end
	end

	return items
end

-- half extent of a part on world X and Z, from its orientation Ry(yaw) * Rx(rx)
local function halfExtent(it)
	local ya, xa = math.rad(it.yaw), math.rad(it.rx)
	local c, s, cx, sx = math.cos(ya), math.sin(ya), math.cos(xa), math.sin(xa)
	local ex = (math.abs(c) * it.sx + math.abs(s * sx) * it.sy + math.abs(s * cx) * it.sz) / 2
	local ez = (math.abs(s) * it.sx + math.abs(c * sx) * it.sy + math.abs(c * cx) * it.sz) / 2
	return ex, ez
end

-- Self-check: only the low wall and low walk-through decor inside the arena + spawn strip; everything outside the
-- walls ("far") is free, everything else stays inside the village ground.
function NinjaArena.check(cfg, items)
	local walkX, walkZ = cfg.HalfX - cfg.Margin, cfg.HalfZ - cfg.Margin
	local keepX, keepZ = walkX + SPAWN_CLEAR, walkZ + SPAWN_CLEAR
	local outX, outZ = cfg.HalfX + cfg.BandDepth, cfg.HalfZ + cfg.BandDepth
	for _, it in items do
		local ex, ez = halfExtent(it)
		local nearX, nearZ = math.abs(it.x) - ex, math.abs(it.z) - ez
		if it.deco then
			assert(
				not it.cc and it.y + it.sy / 2 <= 4.5 and math.abs(it.x) + ex < walkX and math.abs(it.z) + ez < walkZ,
				it.n .. " bad yard decor"
			)
			if not string.find(it.n, "Paving") then
				assert(math.max(nearX, 0) ^ 2 + math.max(nearZ, 0) ^ 2 > 100, it.n .. " on player spawn")
			end
		elseif not string.find(it.n, "Fence") then
			assert(nearX >= keepX - 0.01 or nearZ >= keepZ - 0.01, it.n .. " inside arena / spawn strip")
		end
		if not it.far then
			assert(
				math.abs(it.x) + ex <= outX + 2 and math.abs(it.z) + ez <= outZ + 2,
				it.n .. " outside the outer wall"
			)
		end
	end
	assert(#items > 800, "village too sparse")
end

-- Builds the whole map into a Folder named "Map" under `parent` and returns it plus the number of props. `map` is a
-- row of Config.Maps (HalfX, HalfZ, Margin, BandDepth, Seed).
function NinjaArena.build(map, parent)
	local folder = Instance.new("Folder")
	folder.Name = "Map"

	local function slab(name, halfX, halfZ, top, color, mat)
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.Material, p.Color = name, true, mat, color
		p.Size, p.CFrame = Vector3.new(halfX * 2, 2, halfZ * 2), CFrame.new(0, top - LIFT - 1, 0)
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Parent = folder
	end
	-- tops at -0.5 / -0.25 / 0 once lowered: nothing coplanar (MISTAKE.md 24: all solid), the arena floor at y = 0
	slab("Outside", OUTSIDE_HALF, OUTSIDE_HALF, 0.5, Color3.fromRGB(88, 126, 66), Enum.Material.Grass)
	slab(
		"VillageGround",
		map.HalfX + map.BandDepth,
		map.HalfZ + map.BandDepth,
		BASE,
		Color3.fromRGB(142, 138, 130),
		Enum.Material.Cobblestone
	)
	slab(
		"ArenaFloor",
		map.HalfX - map.Margin,
		map.HalfZ - map.Margin,
		1,
		Color3.fromRGB(206, 176, 120),
		Enum.Material.Sand
	)

	-- invisible walls on the walkable edge; the low stone wall is the visible boundary
	local wx, wz, th, h = map.HalfX - map.Margin, map.HalfZ - map.Margin, 4, BARRIER_HEIGHT
	local function wall(name, sx, sz, px, pz)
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
	local items = NinjaArena.layout(map, function()
		return random:NextNumber()
	end)
	local props = Instance.new("Folder")
	props.Name = "Props"
	for _, it in items do
		local p = Instance.new(if it.s == "Wedge" then "WedgePart" else "Part")
		p.Name, p.Anchored, p.CanCollide = it.n, true, it.cc
		p.Color, p.Material = Color3.fromRGB(it.c[1], it.c[2], it.c[3]), Enum.Material[it.m]
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		local cf = CFrame.new(it.x, it.y - LIFT, it.z)
			* CFrame.Angles(0, math.rad(it.yaw), 0)
			* CFrame.Angles(math.rad(it.rx), 0, 0)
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
		if it.deco then -- ignored by raycasts so it never blocks attacks or AI
			p.CanQuery, p.CanTouch, p.CastShadow = false, false, false
		end
		p.Parent = props
	end
	props.Parent = folder
	folder.Parent = parent
	return folder, #items
end

return NinjaArena
