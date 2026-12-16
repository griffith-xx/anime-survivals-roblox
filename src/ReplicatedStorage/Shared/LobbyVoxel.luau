--!nonstrict
-- The lobby map, after the owner's reference image (2026-12-16; replaces LobbyShrine): a blocky Japanese shrine courtyard.
-- A round paved plaza with a glowing cyan ring (the spawn), a stone path north over the party pads to a big red torii with
-- a purple portal, two stalls on the west (green roof: weapons, yellow roof: a pink heart), a leaderboard on the east,
-- sakura on raised grass beds, red and white fences, stone lanterns, and a cream tile-roofed wall all round, with a loose
-- ring of sakura and voxel hills behind it.
-- Closed: an invisible barrier on the walkable edge. Open middle: nothing solid on the plaza, the spawn or the way from the
-- spawn to the pads. The stalls, board and portal are stand-ins: no game code is behind them yet.
-- layout() is plain maths so a Lune spec can run it (tests/LobbyVoxel.spec); build() needs Roblox. Made by LobbyService when
-- a lobby server starts. X is east, Y up, Z south; the player faces north (-Z) from the spawn, the pads are at negative Z.
-- layout() keeps the design's numbers, with the grass top at y = 1. The game's floor is y = 0 (the pads sit there), so
-- build() lowers everything by LIFT.

local LobbyVoxel = {}

LobbyVoxel.Config = {
	HalfX = 64, -- walkable yard 128 x 144; the invisible barrier stands on this line
	HalfZ = 72,
	Wall = 5, -- the wall's thickness, outside the yard
	Seed = 3,
	OutsideHalf = 320,
	BarrierHeight = 80,
	Plaza = { x = 0, z = 18, r = 27 }, -- the spawn is the middle of it
	ToriiZ = -58,
}

local GY = 1.0 -- top of the grass
local SPAWN_TOP = 1.82 -- top of the glowing disc the spawn stands on
local LIFT = 1 -- the game's floor is y = 0

local GRASS = { 104, 190, 66 }
local LEAF = { 70, 150, 52 }
local PAVE_A, PAVE_B, GROUT = { 190, 191, 196 }, { 172, 173, 180 }, { 140, 141, 148 }
local STONE_L, STONE_D = { 176, 178, 184 }, { 128, 130, 140 }
local RED, BLACK, WHITE = { 200, 38, 34 }, { 40, 36, 44 }, { 250, 250, 252 }
local WOOD_L, WOOD_M, WOOD_D = { 214, 160, 100 }, { 178, 128, 78 }, { 96, 60, 38 }
local CREAM = { 240, 230, 205 }
local LANT = { 255, 205, 120 }
local PINKS = { { 255, 170, 200 }, { 250, 192, 216 }, { 240, 150, 186 } }
local TRUNK = { 112, 74, 52 }
local DIRT = { 150, 106, 70 }
local FLOWERS = { { 255, 120, 170 }, { 255, 222, 70 }, { 255, 255, 255 }, { 255, 150, 60 }, { 190, 130, 255 } }

-- Flat ground slabs, drawn by build() and by the preview (top, half sizes, colour).
function LobbyVoxel.grounds()
	local cfg = LobbyVoxel.Config
	return {
		{ n = "Outside", hx = cfg.OutsideHalf, hz = cfg.OutsideHalf, top = 0.5, c = { 92, 164, 70 }, m = "Grass" },
		{
			n = "Yard",
			hx = cfg.HalfX + cfg.Wall,
			hz = cfg.HalfZ + cfg.Wall,
			top = GY,
			c = GRASS,
			m = "Plastic",
			studs = true,
		},
	}
end

-- `pads` are the party pads as { x, z }, `padHalf` their half size, `random()` gives 0 up to (not including) 1.
-- Returns a flat list of parts: {n, s = Block|CylY|Ball, x,y,z (centre), sx,sy,sz, yaw, rx, c = {r,g,b}, m, cc, deco, far, studs}
-- Orientation of a part is Ry(yaw) * Rx(rx); a CylY stands on its Y axis (rx = 90 lays it along Z, a vertical disc).
-- cc = collides. deco = ignored by raycasts and casts no shadow. far = outside the wall, exempt from the bounds check.
function LobbyVoxel.layout(pads, padHalf, random)
	local cfg = LobbyVoxel.Config
	local function rand(a, b)
		return a + random() * (b - a)
	end
	local function pick(t)
		return t[math.floor(random() * #t) + 1]
	end
	local items, keep = {}, {}
	local hx, hz, WALL = cfg.HalfX, cfg.HalfZ, cfg.Wall
	local P = cfg.Plaza
	local SOFT = { cc = false, deco = true }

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
			m = m or "SmoothPlastic",
			cc = o.cc ~= false,
			deco = o.deco,
			far = o.far,
			studs = o.studs,
		})
	end
	-- a prop with its own frame: lx / lz are measured from its centre and turned by yaw; its front is local +Z
	local function frame(cx, cz, yaw)
		local a = math.rad(yaw)
		local ca, sa = math.cos(a), math.sin(a)
		return function(n, s, lx, y, lz, sx, sy, sz, c, m, o)
			o = o or {}
			add(n, s, cx + lx * ca + lz * sa, y, cz - lx * sa + lz * ca, sx, sy, sz, c, m, {
				yaw = yaw + (o.yaw or 0),
				rx = o.rx,
				cc = o.cc,
				deco = o.deco,
				far = o.far,
				studs = o.studs,
			})
		end
	end
	-- ground the scatter (flowers, grass, stones) must leave alone
	local function reserve(x1, z1, x2, z2)
		table.insert(keep, { x1, z1, x2, z2 })
	end
	local function free(x, z, margin)
		for _, r in keep do
			if x > r[1] - margin and x < r[3] + margin and z > r[2] - margin and z < r[4] + margin then
				return false
			end
		end
		return true
	end

	-- paving: a grout slab with checker tiles on it, about 4 studs each; tile tops at 1.3
	local function pave(x1, z1, x2, z2)
		reserve(x1, z1, x2, z2)
		local nx, nz = math.max(1, math.floor((x2 - x1) / 4 + 0.5)), math.max(1, math.floor((z2 - z1) / 4 + 0.5))
		local w, d = (x2 - x1) / nx, (z2 - z1) / nz
		add("PathBase", "Block", (x1 + x2) / 2, 1.075, (z1 + z2) / 2, x2 - x1, 0.15, z2 - z1, GROUT, "Slate")
		for i = 0, nx - 1 do
			for j = 0, nz - 1 do
				local c = if (i + j) % 2 == 0 then PAVE_A else PAVE_B
				add("PathTile", "Block", x1 + w * (i + 0.5), 1.225, z1 + d * (j + 0.5), w - 0.25, 0.15, d - 0.25, c)
			end
		end
	end
	local padX = 0
	for _, p in pads do
		padX = math.max(padX, math.abs(p[1]) + padHalf + 5)
	end
	local padZ1, padZ2 = pads[1][2] - padHalf - 3, pads[1][2] + padHalf + 3
	pave(-6, padZ2, 6, P.z - P.r + 1) -- north path, plaza to pads
	pave(-padX, padZ1, padX, padZ2) -- the pad terrace
	pave(-6, cfg.ToriiZ - 3, 6, padZ1) -- pads to torii
	pave(-41, -4, -31, 40) -- west apron, in front of the stalls
	pave(31, -4, 41, 40) -- east apron
	pave(-31, 12, -24, 24) -- plaza to west apron
	pave(24, 12, 31, 24) -- plaza to east apron
	pave(-6, P.z + P.r - 1, 6, hz) -- south path

	-- the plaza: round, the middle of it flat and open. Radial slabs alternate two greys; tops 1.5 .. 1.82
	reserve(P.x - P.r, P.z - P.r, P.x + P.r, P.z + P.r)
	local function disc(n, d, top, c, m)
		add(n, "CylY", P.x, (top + GY) / 2, P.z, d, top - GY, d, c, m)
	end
	disc("PlazaRim", P.r * 2, 1.5, STONE_L)
	for i = 0, 23 do
		local a = math.rad(i * 15)
		local top = if i % 2 == 0 then 1.6 else 1.64
		local c = if i % 2 == 0 then { 180, 182, 190 } else { 156, 158, 168 }
		add(
			"PlazaSeg",
			"Block",
			P.x + math.sin(a) * 19.75,
			(top + 1.5) / 2,
			P.z + math.cos(a) * 19.75,
			4.6,
			top - 1.5,
			9.5,
			c,
			"SmoothPlastic",
			{ yaw = i * 15 }
		)
	end
	disc("PlazaMid", 30, 1.7, { 205, 206, 212 })
	disc("PlazaDark", 24, 1.74, { 120, 124, 136 })
	disc("PlazaGlow", 22.4, 1.78, { 70, 220, 255 }, "Neon")
	disc("PlazaCore", 20.8, SPAWN_TOP, { 132, 136, 148 })

	-- the chevrons that lead to the pads (LobbyService draws the pads themselves)
	for _, arrow in { { 4, { 80, 220, 255 } }, { 8, { 255, 214, 70 } } } do
		local zApex = P.z - P.r - 1 - arrow[1]
		for _, sg in { -1, 1 } do
			add(
				"Chevron",
				"Block",
				sg * 2.0,
				1.375,
				zApex + 1.7,
				6.5,
				0.15,
				1.1,
				arrow[2],
				"Neon",
				{ yaw = -sg * 40, cc = false, deco = true }
			)
		end
	end

	-- big red torii with the portal, voxel-stepped like the reference
	local function torii(cx, cz)
		local y0 = GY
		for _, sg in { -1, 1 } do
			add("ToriiFoot", "Block", cx + sg * 12, y0 + 1, cz, 8, 2, 8, BLACK)
			add("ToriiPillar", "Block", cx + sg * 12, y0 + 14, cz, 5, 24, 5, RED)
			add("ToriiTip", "Block", cx + sg * 20.5, y0 + 30.1, cz, 5, 1.4, 7, BLACK, "SmoothPlastic", { cc = false })
			add("ToriiTip", "Block", cx + sg * 22, y0 + 31.4, cz, 2.8, 1.2, 7, BLACK, "SmoothPlastic", { cc = false })
		end
		add("ToriiShimaki", "Block", cx, y0 + 27.1, cz, 40, 2.2, 5.8, RED, "SmoothPlastic", { cc = false })
		add("ToriiKasagi", "Block", cx, y0 + 29.3, cz, 46, 2.2, 7, BLACK, "SmoothPlastic", { cc = false })
		add("ToriiNuki", "Block", cx, y0 + 19.1, cz, 34, 2.2, 3.4, RED, "SmoothPlastic", { cc = false })
		add("ToriiStrut", "Block", cx, y0 + 23.1, cz, 3.6, 5.8, 3.4, RED, "SmoothPlastic", { cc = false })
		add("ToriiPlaque", "Block", cx, y0 + 23.1, cz + 1.85, 2.4, 3, 0.3, { 214, 172, 70 }, "SmoothPlastic", SOFT)
		-- portal: flat neon discs standing in the opening (stand-in for a particle swirl)
		for k, ring in
			{
				{ 15.4, { 170, 100, 255 }, "Neon" },
				{ 12.4, { 118, 56, 206 }, "Neon" },
				{ 9, { 170, 110, 255 }, "Neon" },
				{ 5.6, { 54, 22, 112 }, "SmoothPlastic" },
			}
		do
			add(
				"Portal",
				"CylY",
				cx,
				y0 + 10.3,
				cz + (k - 1) * 0.3,
				ring[1],
				0.4,
				ring[1],
				ring[2],
				ring[3],
				{ rx = 90, cc = false, deco = true }
			)
		end
	end
	torii(0, cfg.ToriiZ)
	reserve(-16, cfg.ToriiZ - 5, 16, cfg.ToriiZ + 5)

	-- stone lantern, about 8.6 studs tall (the glowing block is the light)
	local function lantern(x, z)
		reserve(x - 2.5, z - 2.5, x + 2.5, z + 2.5)
		local y = GY
		local function stack(name, h, w, c, m)
			add(name, "Block", x, y + h / 2, z, w, h, w, c, m)
			y += h
		end
		stack("LanternBase", 1, 3.8, STONE_D)
		stack("LanternStem", 2.4, 1.8, STONE_L)
		stack("LanternTable", 0.6, 3.4, STONE_D)
		stack("LanternLight", 2, 2, LANT, "Neon")
		stack("LanternRoof", 0.8, 4.6, STONE_D)
		stack("LanternRoof2", 0.8, 2.8, STONE_D)
		stack("LanternFinial", 1, 1.2, STONE_L)
	end
	for _, at in { { 29, 8 }, { 29, 28 }, { 9.5, -13 }, { 33, -21 }, { 11, -46 }, { 9.5, 56 } } do
		lantern(at[1], at[2])
		lantern(-at[1], at[2])
	end

	-- red posts, two white rails; a run centred on (cx, cz), `len` long, along X (yaw 0) or Z (yaw 90)
	local function fence(cx, cz, len, yaw)
		local L = frame(cx, cz, yaw)
		local ex, ez = (if yaw == 0 then len / 2 + 1 else 1), (if yaw == 0 then 1 else len / 2 + 1)
		reserve(cx - ex, cz - ez, cx + ex, cz + ez)
		local n = math.max(1, math.floor(len / 4 + 0.5))
		for i = 0, n do
			L("FencePost", "Block", -len / 2 + len * i / n, GY + 1.8, 0, 1, 3.6, 1, RED)
		end
		for _, y in { GY + 1.5, GY + 2.6 } do
			L("FenceRail", "Block", 0, y, 0, len, 0.6, 0.5, WHITE)
		end
	end
	fence(-7.5, -45, 14, 90)
	fence(7.5, -45, 14, 90)
	fence(-48, 46, 28, 0)
	fence(48, 46, 28, 0)

	-- a stall: plinth, wooden back and sides, open front with a counter, stepped hip roof; front is local +Z
	local function stall(cx, cz, yaw, roofA, roofB, kind)
		reserve(cx - 11, cz - 11, cx + 11, cz + 11)
		local L = frame(cx, cz, yaw)
		local yF = GY + 1
		L("StallPlinth", "Block", 0, GY + 0.5, 0, 18, 1, 13, STONE_D)
		L("StallBack", "Block", 0, yF + 4.2, -5.6, 17, 8.4, 0.8, WOOD_M, "Wood")
		for _, sg in { -1, 1 } do
			L("StallSide", "Block", sg * 8, yF + 4.2, 0, 0.8, 8.4, 10, WOOD_M, "Wood")
			for _, fz in { -5.5, 5.5 } do
				L("StallPost", "Block", sg * 8, yF + 4.5, fz, 1.4, 9, 1.4, WOOD_D, "Wood")
			end
			L("StallLamp", "Block", sg * 8, yF + 6.6, 6.5, 1, 1.2, 1, LANT, "Neon", SOFT)
		end
		L("StallBeam", "Block", 0, yF + 9.5, 0, 18, 1, 13, WOOD_D, "Wood", { cc = false })
		L("StallCounter", "Block", 0, yF + 1.5, 4.3, 14, 3, 2.4, WOOD_L, "Wood")
		L("StallCounterTop", "Block", 0, yF + 3.25, 4.3, 14.6, 0.5, 3.2, { 232, 184, 118 }, "Wood")
		for i, s in { { 21, 16, roofA }, { 18, 13, roofB }, { 14, 9, roofA }, { 10, 5, roofB } } do
			L("StallRoof", "Block", 0, yF + 10.5 + (i - 1), 0, s[1], 1, s[2], s[3], "SmoothPlastic", { cc = false })
		end
		if kind == "weapons" then
			L("StallSign", "Block", 0, yF + 7.9, 6.7, 6, 1.6, 0.5, WOOD_D, "Wood", SOFT)
			for _, x in { -5, -2.6, -0.2, 2.2 } do
				L("Blade", "Block", x, yF + 5.6, -5.05, 0.55, 3.6, 0.25, { 205, 210, 222 }, "Metal", SOFT)
				L("Guard", "Block", x, yF + 3.6, -5.05, 1.8, 0.4, 0.45, { 214, 172, 70 }, "SmoothPlastic", SOFT)
				L("Handle", "Block", x, yF + 2.85, -5.05, 0.45, 1.3, 0.35, WOOD_D, "Wood", SOFT)
			end
			L(
				"Whip",
				"CylY",
				5.5,
				yF + 4.6,
				-5.0,
				3.6,
				0.5,
				3.6,
				{ 150, 100, 50 },
				"Wood",
				{ rx = 90, cc = false, deco = true }
			)
			L(
				"WhipHole",
				"CylY",
				5.5,
				yF + 4.6,
				-4.95,
				1.8,
				0.5,
				1.8,
				WOOD_M,
				"Wood",
				{ rx = 90, cc = false, deco = true }
			)
			L("CounterBlade", "Block", -2, yF + 3.65, 4.2, 5.5, 0.25, 0.6, { 205, 210, 222 }, "Metal", SOFT)
			L("CounterHilt", "Block", -5.4, yF + 3.65, 4.2, 1.4, 0.35, 0.5, WOOD_D, "Wood", SOFT)
			L("CounterGuard", "Block", -4.6, yF + 3.65, 4.2, 0.4, 0.4, 1.6, { 214, 172, 70 }, "SmoothPlastic", SOFT)
		else
			L("Pedestal", "Block", 0, yF + 4, 4.3, 4, 1, 3, STONE_L, "SmoothPlastic", SOFT)
			L("Book", "Block", 0, yF + 4.7, 4.3, 3.4, 0.4, 2.6, CREAM, "SmoothPlastic", SOFT)
			local heart = { ".XX.XX.", "XXXXXXX", "XXXXXXX", ".XXXXX.", "..XXX..", "...X..." }
			for r, row in heart do
				for col = 1, 7 do
					if string.sub(row, col, col) == "X" then
						local c = if r == 1 and col == 2 then { 255, 214, 236 } else { 255, 90, 170 }
						L(
							"Heart",
							"Block",
							(col - 4) * 0.65,
							yF + 5.4 + (6 - r) * 0.65,
							4.3,
							0.65,
							0.65,
							0.5,
							c,
							"Neon",
							SOFT
						)
					end
				end
			end
		end
	end
	stall(-48, 30, 90, { 80, 185, 90 }, { 58, 150, 72 }, "weapons")
	stall(-48, 4, 90, { 244, 200, 50 }, { 222, 170, 36 }, "crest")

	-- leaderboard: dark frame, stone base, six neon bars
	local function board(cx, cz, yaw)
		reserve(cx - 8, cz - 8, cx + 8, cz + 8)
		local L = frame(cx, cz, yaw)
		L("BoardBase", "Block", 0, GY + 0.7, 0, 10, 1.4, 4, STONE_D)
		L("BoardFrame", "Block", 0, GY + 8.9, 0, 11, 15, 2.2, { 70, 72, 84 })
		L("BoardCap", "Block", 0, GY + 16.9, 0, 9, 1.2, 2.6, STONE_L)
		L("BoardPanel", "Block", 0, GY + 8.9, 1.15, 9.2, 13, 0.4, { 30, 32, 44 }, "SmoothPlastic", SOFT)
		local bars = {
			{ 255, 70, 70 },
			{ 255, 160, 40 },
			{ 255, 220, 60 },
			{ 90, 220, 110 },
			{ 70, 200, 255 },
			{ 170, 100, 255 },
		}
		for i, c in bars do
			local y = GY + 14.4 - (i - 1) * 2
			L("BoardBar", "Block", 0.6, y, 1.45, 6.4, 1.3, 0.3, c, "Neon", SOFT)
			L("BoardRank", "Block", -3.3, y, 1.45, 1, 1, 0.3, WHITE, "SmoothPlastic", SOFT)
		end
	end
	board(48, 4, -90)

	-- voxel sakura: stepped trunk, a fat cluster of pink cubes with studded tops
	local function tree(x, z, y0, H, yaw, far)
		local L = frame(x, z, yaw)
		local solid = not far
		local o = { cc = solid, far = far, deco = far }
		L("Trunk", "Block", 0, y0 + H * 0.2, 0, 3.4, H * 0.4, 3.4, TRUNK, "Wood", o)
		L(
			"Trunk",
			"Block",
			0.5,
			y0 + H * 0.5,
			0,
			2.4,
			H * 0.25,
			2.4,
			TRUNK,
			"Wood",
			{ cc = false, far = far, deco = far }
		)
		local a = H * 0.26
		local lumps = {
			{ 0, 0.70, 0, 0.58 },
			{ a, 0.60, a, 0.38 },
			{ -a, 0.66, a, 0.36 },
			{ a, 0.68, -a, 0.34 },
			{ -a, 0.62, -a, 0.40 },
			{ H * 0.04, 0.98, 0, 0.34 },
		}
		for _, l in lumps do
			local d = H * l[4]
			L(
				"Blossom",
				"Block",
				l[1],
				y0 + H * l[2],
				l[3],
				d,
				d * 0.85,
				d,
				pick(PINKS),
				"Plastic",
				{ cc = false, far = far, deco = far, studs = true, yaw = rand(0, 90) }
			)
		end
	end

	-- raised grass bed: dirt block with a studded green cap that overhangs a little
	local function bed(x1, z1, x2, z2, h)
		reserve(x1, z1, x2, z2)
		local cx, cz, w, d = (x1 + x2) / 2, (z1 + z2) / 2, x2 - x1, z2 - z1
		add("BedDirt", "Block", cx, GY + h / 2, cz, w, h, d, DIRT, "SmoothPlastic")
		add("BedGrass", "Block", cx, GY + h, cz, w + 0.4, 0.8, d + 0.4, GRASS, "Plastic", { studs = true })
	end
	local beds = {
		{ -60, -64, -38, -42, 2.4, { { -50, -54, 20 }, { -42, -48, 16 } } },
		{ 38, -66, 60, -44, 2.4, { { 46, -56, 21 }, { 52, -50, 16 } } },
		{ -62, 46, -40, 64, 2.4, { { -52, 56, 19 } } },
		{ 40, 48, 60, 66, 2.4, { { 50, 58, 19 }, { 53, 53, 15 } } },
	}
	local bedTrees = {}
	for _, b in beds do
		bed(b[1], b[2], b[3], b[4], b[5])
		for _, t in b[6] do
			tree(t[1], t[2], GY + b[5] + 0.4, t[3], rand(0, 360))
		end
		table.insert(bedTrees, b)
	end
	for _, t in
		{ { -22, -47, 15 }, { 22, -47, 15 }, { -52, -24, 17 }, { 50, -26, 17 }, { -26, 60, 16 }, { 26, 60, 16 } }
	do
		reserve(t[1] - 3, t[2] - 3, t[1] + 3, t[2] + 3)
		tree(t[1], t[2], GY, t[3], rand(0, 360))
		for _ = 1, 7 do -- fallen petals
			add(
				"Petal",
				"Block",
				t[1] + rand(-6, 6),
				GY + 0.04,
				t[2] + rand(-6, 6),
				0.7,
				0.08,
				0.5,
				pick(PINKS),
				"SmoothPlastic",
				{ yaw = rand(0, 90), cc = false, deco = true }
			)
		end
	end

	-- low walk-through decor: flower patches, grass tufts, stones
	local function patch(x, y, z)
		for _ = 1, math.floor(rand(3, 5)) do
			local fx, fz, h = x + rand(-1.4, 1.4), z + rand(-1.4, 1.4), rand(1.0, 1.8)
			add("Stem", "Block", fx, y + h / 2, fz, 0.3, h, 0.3, LEAF, "SmoothPlastic", SOFT)
			add(
				"Bloom",
				"Block",
				fx,
				y + h + 0.4,
				fz,
				1.0,
				0.8,
				1.0,
				pick(FLOWERS),
				"SmoothPlastic",
				{ yaw = rand(0, 90), cc = false, deco = true }
			)
			add("BloomEye", "Block", fx, y + h + 0.85, fz, 0.5, 0.2, 0.5, { 255, 214, 64 }, "SmoothPlastic", SOFT)
		end
	end
	local function tuft(x, y, z)
		for i = 1, 3 do
			local h = rand(0.9, 1.6)
			add(
				"Grass",
				"Block",
				x + rand(-0.6, 0.6),
				y + h / 2,
				z + rand(-0.6, 0.6),
				0.35,
				h,
				0.35,
				if i % 2 == 0 then LEAF else { 88, 168, 58 },
				"SmoothPlastic",
				SOFT
			)
		end
	end
	local function rock(x, y, z)
		local w = rand(1.2, 2.0)
		add(
			"Stone",
			"Block",
			x,
			y + w * 0.3,
			z,
			w,
			w * 0.6,
			w * 0.8,
			{ 150, 152, 158 },
			"SmoothPlastic",
			{ yaw = rand(0, 90), cc = false, deco = true }
		)
	end
	local function scatter(count, fn)
		local placed, tries = 0, 0
		while placed < count and tries < count * 30 do
			tries += 1
			local x, z = rand(-hx + 3, hx - 3), rand(-hz + 3, hz - 3)
			if free(x, z, 1.5) then
				fn(x, GY, z)
				placed += 1
			end
		end
	end
	scatter(60, patch)
	scatter(45, tuft)
	scatter(14, rock)
	for _, b in bedTrees do -- the beds are flowery too
		for _ = 1, 5 do
			patch(rand(b[1] + 2, b[3] - 2), GY + b[5] + 0.4, rand(b[2] + 2, b[4] - 2))
		end
	end

	-- the wall: dark stone foot, cream plaster between red posts, stepped dark tile roof. A run along local X.
	local function wallRun(cx, cz, len, yaw, rise)
		local L = frame(cx, cz, yaw)
		local o = { cc = false, deco = true }
		L("WallFoot", "Block", 0, 1.9, 0, len, 3, WALL + 0.4, { 88, 92, 104 }, "SmoothPlastic", o)
		L("WallPlaster", "Block", 0, 6.4, 0, len, 6, WALL - 0.6, CREAM, "SmoothPlastic", o)
		for i = 0, math.floor((len - 1.2) / 8) do
			L("WallPost", "Block", -len / 2 + 0.6 + i * 8, 6.4, 0, 1.2, 6.4, WALL, RED, "SmoothPlastic", o)
		end
		L("WallBeam", "Block", 0, 10, 0, len, 1.2, WALL + 0.4, RED, "SmoothPlastic", o)
		L("WallRoof", "Block", 0, 11.2 + rise, 0, len, 1.2, WALL + 2, { 58, 62, 80 }, "SmoothPlastic", o)
		L("WallRoof", "Block", 0, 12.4 + rise, 0, len, 1.2, WALL, { 76, 80, 100 }, "SmoothPlastic", o)
		L("WallRidge", "Block", 0, 13.6 + rise, 0, len, 1.2, WALL - 2.2, { 58, 62, 80 }, "SmoothPlastic", o)
	end
	local ax, az = hx + WALL, hz + WALL
	wallRun(0, -(hz + WALL / 2), ax * 2, 0, 0)
	wallRun(0, hz + WALL / 2, ax * 2, 0, 0)
	wallRun(-(hx + WALL / 2), 0, hz * 2, 90, 0.04)
	wallRun(hx + WALL / 2, 0, hz * 2, 90, 0.04)

	-- backdrop 1: a loose ring of tall sakura just outside the wall
	local FAR = { far = true, cc = false, deco = true }
	for x = -ax - 6, ax + 6, 30 do
		for _, sg in { -1, 1 } do
			tree(x + rand(-6, 6), sg * (az + rand(10, 18)), 0.5, rand(18, 24), rand(0, 360), true)
		end
	end
	for z = -az + 14, az - 14, 30 do
		for _, sg in { -1, 1 } do
			tree(sg * (ax + rand(10, 18)), z + rand(-6, 6), 0.5, rand(18, 24), rand(0, 360), true)
		end
	end

	-- backdrop 2: voxel hills, three stepped layers under a green cap
	for i = 0, 17 do
		local a = math.rad(i * 20 + rand(-6, 6))
		local w, d, h = rand(34, 62), rand(30, 54), rand(14, 30)
		local x, z = math.sin(a) * rand(165, 195), math.cos(a) * rand(175, 205)
		local FARSOFT = { yaw = i * 17, far = true, cc = false, deco = true }
		for k = 0, 2 do
			local s = 1 - k * 0.24
			add("HillDirt", "Block", x, 0.5 + (k + 0.5) * h / 3, z, w * s, h / 3, d * s, DIRT, "SmoothPlastic", FARSOFT)
			add(
				"HillGrass",
				"Block",
				x,
				0.5 + (k + 1) * h / 3,
				z,
				w * s + 0.6,
				0.8,
				d * s + 0.6,
				{ 112, 196, 70 },
				"SmoothPlastic",
				FARSOFT
			)
		end
	end

	-- sky: white cube clouds
	for _ = 1, 12 do
		local a, r, y = rand(0, 6.28), rand(130, 260), rand(80, 120)
		local cx, cz = math.sin(a) * r, math.cos(a) * r
		for _ = 1, math.floor(rand(4, 7)) do
			local w = rand(10, 22)
			add(
				"Cloud",
				"Block",
				cx + rand(-14, 14),
				y + rand(-2, 2),
				cz + rand(-8, 8),
				w,
				w * 0.45,
				w * 0.8,
				WHITE,
				"SmoothPlastic",
				FAR
			)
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

-- Self-check: everything outside the wall is "far"; nothing solid and above 2.2 studs on the spawn disc, on the route from
-- the spawn to the pads (and the torii) or on a pad; nothing but the wall past the yard.
function LobbyVoxel.check(pads, padHalf, items)
	local cfg = LobbyVoxel.Config
	local hx, hz, WALL, P = cfg.HalfX, cfg.HalfZ, cfg.Wall, cfg.Plaza
	local clear = { { P.x - 13, P.z - 13, P.x + 13, P.z + 13 }, { -6, cfg.ToriiZ, 6, P.z } }
	for _, p in pads do
		table.insert(clear, { p[1] - padHalf - 1, p[2] - padHalf - 1, p[1] + padHalf + 1, p[2] + padHalf + 1 })
	end
	for _, it in items do
		local ex, ez = halfExtent(it)
		if not it.far then
			assert(
				math.abs(it.x) + ex <= hx + WALL + 1.1 and math.abs(it.z) + ez <= hz + WALL + 1.1,
				("%s at %.1f,%.1f outside the wall"):format(it.n, it.x, it.z)
			)
			if string.sub(it.n, 1, 4) ~= "Wall" then
				assert(
					math.abs(it.x) + ex <= hx and math.abs(it.z) + ez <= hz,
					("%s at %.1f,%.1f past the walkable edge"):format(it.n, it.x, it.z)
				)
			end
		end
		if it.cc and it.y + it.sy / 2 > 2.2 and not it.far then
			for _, r in clear do
				assert(
					it.x + ex <= r[1] or it.x - ex >= r[3] or it.z + ez <= r[2] or it.z - ez >= r[4],
					("%s at %.1f,%.1f blocks the open middle"):format(it.n, it.x, it.z)
				)
			end
		end
		if it.deco then
			assert(not it.cc, it.n .. " deco must walk through")
		end
	end
	assert(#items > 800, "lobby too sparse")
end

-- Builds the lobby into a Folder named "LobbyMap" under `parent` and returns it. `pads` are Config.Lobby.Pads and `padHalf`
-- Config.Lobby.PadHalf: LobbyService draws the pads themselves, the terrace and the path here are made to fit them.
function LobbyVoxel.build(pads: { Vector3 }, padHalf: number, parent: Instance): Folder
	local cfg = LobbyVoxel.Config
	local P = cfg.Plaza

	-- The grey plate (and Studio's default Baseplate) would fight the floor at y = 0.
	for _, name in { "Ground", "Baseplate" } do
		local old = parent:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	-- The place's spawn plate: on the middle of the plaza, facing the pads, not seen.
	local plate = parent:FindFirstChildWhichIsA("SpawnLocation")
	if plate then
		plate.CFrame = CFrame.new(P.x, SPAWN_TOP - LIFT + plate.Size.Y / 2, P.z)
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
		p.Size, p.CFrame = Vector3.new(g.hx * 2, 2, g.hz * 2), CFrame.new(0, g.top - LIFT - 1, 0)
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
		local cf = CFrame.new(it.x, it.y - LIFT, it.z)
			* CFrame.Angles(0, math.rad(it.yaw), 0)
			* CFrame.Angles(math.rad(it.rx), 0, 0)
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
