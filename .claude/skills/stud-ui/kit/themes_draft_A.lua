-- Claude 2026-12-08 themes 2-6 redo (agent A, owner: the 10 themes looked the same - all yellow bars, same colours).
-- Paste into Skins.themes after entry 1. Needs rgb = Color3.fromRGB and R / B / H (font weights) in scope.
-- Each theme differs on bar colour, window value (light / mid / dark), ink, corner, stroke, lip, pattern, fonts and
-- palette mood. Palette keys stay in their hue family so the icons' opposite-colour pairs still pop.
-- Patterns (stud_round, pat_wood, pat_pixel, pat_frost, pat_lava) are remade by scripts/make_patterns_A.py.
	-- 2 CANDY: sweet shop - bubblegum-pink bars on a light lilac window, plum ink, big jelly-round tiles, glossy gumdrop polka studs
	{ name = "Candy", map = "Obby / Pet sim / Cute", pattern = "stud_round", tile = 40, pt = 0.38, title = { "LuckiestGuy", R }, body = { "Nunito", H },
		corner = 18, stroke = 3, lip = 7, ink = rgb(105, 28, 88), textStroke = rgb(100, 22, 82),
		panel = rgb(198, 160, 242), panelTop = rgb(214, 182, 250), track = rgb(128, 72, 172), textDim = rgb(250, 235, 255),
		bar = rgb(255, 100, 185), premium = rgb(60, 210, 165),
		vivid = { top = { 0.9, 1.12 }, bottom = { 1.08, 1.0 } },
		palette = {
			red = rgb(240, 45, 85), orange = rgb(255, 150, 55), yellow = rgb(255, 212, 50), green = rgb(65, 215, 140),
			blue = rgb(75, 145, 255), cyan = rgb(40, 205, 228), violet = rgb(160, 95, 255), pink = rgb(255, 95, 190),
		} },
	-- 3 WOOD: farm signboard - grass-green bars on a warm oak window, dark-brown ink, chunky planks (deep lip), earthy sunny colours
	{ name = "Wood", map = "Farm / Village / RPG", pattern = "pat_wood", tile = 96, pt = 0.22, title = { "DenkOne", R }, body = { "Ubuntu", B },
		corner = 5, stroke = 4, lip = 8, ink = rgb(52, 28, 10), textStroke = rgb(48, 24, 8),
		panel = rgb(152, 100, 56), track = rgb(86, 50, 24), textDim = rgb(255, 236, 200),
		bar = rgb(100, 182, 40), premium = rgb(70, 190, 95),
		vivid = { top = { 1.05, 1.1 }, bottom = { 1.15, 0.84 } },
		palette = {
			red = rgb(215, 52, 38), orange = rgb(240, 128, 28), yellow = rgb(252, 200, 40), green = rgb(92, 180, 38),
			blue = rgb(50, 132, 215), cyan = rgb(38, 178, 196), violet = rgb(128, 78, 190), pink = rgb(236, 98, 130),
		} },
	-- 4 PIXEL: arcade cabinet - hot-magenta bars on a near-black window, pure black ink, 0 corners, flat 3 px lip, scanline pixels, pure neon colours
	{ name = "Pixel", map = "Retro / Arcade / Minigames", pattern = "pat_pixel", tile = 64, pt = 0.3, title = { "PressStart2P", R }, body = { "BuilderMono", B },
		corner = 0, stroke = 4, lip = 3, ink = rgb(0, 0, 0), textStroke = rgb(0, 0, 0),
		panel = rgb(24, 18, 44), track = rgb(8, 6, 18), textDim = rgb(170, 160, 220),
		bar = rgb(245, 20, 200), premium = rgb(0, 235, 255),
		vivid = { top = { 1.3, 1.25 }, bottom = { 1.3, 0.82 } },
		palette = {
			red = rgb(255, 20, 60), orange = rgb(255, 120, 0), yellow = rgb(255, 232, 0), green = rgb(40, 240, 40),
			blue = rgb(30, 90, 255), cyan = rgb(0, 232, 255), violet = rgb(150, 40, 255), pink = rgb(255, 30, 170),
		} },
	-- 5 FROST: ice palace - glacier-blue bars on a pale frosted window (the only near-white one), navy ink, snowflake pattern, cool bright colours
	{ name = "Frost", map = "Winter / Ice / Christmas", pattern = "pat_frost", tile = 80, pt = 0.15, title = { "Montserrat", H }, body = { "Montserrat", B },
		corner = 12, stroke = 3, lip = 5, ink = rgb(18, 48, 108), textStroke = rgb(14, 40, 96),
		panel = rgb(205, 230, 250), panelTop = rgb(228, 243, 255), track = rgb(58, 104, 172), textDim = rgb(225, 240, 255),
		bar = rgb(38, 150, 245), premium = rgb(40, 210, 140),
		vivid = { top = { 0.9, 1.16 }, bottom = { 1.15, 0.98 } },
		palette = {
			red = rgb(238, 40, 72), orange = rgb(255, 140, 48), yellow = rgb(255, 214, 46), green = rgb(36, 206, 136),
			blue = rgb(40, 110, 238), cyan = rgb(60, 218, 245), violet = rgb(140, 100, 255), pink = rgb(255, 105, 190),
		} },
	-- 6 LAVA: volcano forge - molten-orange bars on a charcoal-red window, black-brown ink, heavy 5 px outline, near-square corners, glowing cracks, hot deep colours
	{ name = "Lava", map = "Volcano / Fighting / Boss", pattern = "pat_lava", tile = 80, pt = 0.3, title = { "Sarpanch", H }, body = { "Oswald", B },
		corner = 2, stroke = 5, lip = 7, ink = rgb(22, 4, 0), textStroke = rgb(30, 6, 0),
		panel = rgb(56, 22, 18), track = rgb(24, 7, 4), textDim = rgb(255, 190, 150),
		bar = rgb(255, 92, 0), premium = rgb(255, 200, 20),
		vivid = { top = { 1.2, 1.25 }, bottom = { 1.3, 0.8 } },
		palette = {
			red = rgb(232, 18, 28), orange = rgb(255, 108, 0), yellow = rgb(255, 202, 20), green = rgb(92, 222, 28),
			blue = rgb(30, 100, 236), cyan = rgb(0, 198, 228), violet = rgb(150, 30, 222), pink = rgb(255, 40, 112),
		} },
