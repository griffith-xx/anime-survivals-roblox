--!strict
-- KitSkins (Claude 2026-12-08): the looks for KitUI. K.use("<name>") picks one; K.use("<name>", { ...changes })
-- changes any field; a new skin only needs the fields it changes (the rest come from Base).
-- Make every new game look its own: change the colours, the fonts, the panel / button / title / close styles and
-- the motion. Never reuse another game's icons or sounds: make new ones (Codex $imagegen, see the skill).
--
-- Fields
--   color   ink (outlines) · panel / panelTop (window) · card (rows) · text / textDim / title / textStroke ·
--           accent (main buttons, ribbon) · good · bad · money · premium (Robux) · disabled · tabOn / tabOff ·
--           dim / dimTransparency (behind a window) · track (empty bar) · buttonText · buttonEdge (pill edge)
--   font    title · body · button                     (Font.new("rbxasset://fonts/families/<Name>.json", weight))
--   panel   style "gradient" | "flat" | "glass" | "paper" · corner px · stroke px · transparency · shadow px|false
--   card    corner · stroke · transparency
--   button  style "chunky" | "flat" | "pill" | "outline" · corner (UDim) · stroke · lip px (chunky) · shine/shade
--           (gradient strength) · hover / press (scale)
--   title   place "edge" (on the top edge) | "inside" (top-left) | "ribbon" (an accent band)
--   close   style "round" | "square" | "text" · place "corner" (half outside) | "inside"
--   text    stroke per role (title/head/body/small/price, 0 = none) · strokeTransparency · gradient (0..1 | false)
--   motion  open "pop" | "drop" | "slide" | "fade" · time s
--   sound   Click · Hover · Open · Toast · Error · Banner      (rbxassetid ids; "" = silent)
--   icon    Money ... (rbxassetid ids of this game's own pictures)
--   hud     moneyPanel (bool) · moneyColor · tileCols · tileSize (part of screen height) · tileCorner px · tileStroke ·
--           tileGapY (row step, x tileSize) · captionInside (bool) · floatSize
--   texture image (tiled pattern, e.g. studs; "" = none) · tile px · transparency · rays (sunburst behind K.float)
--   toast   style "pill" | "strip"
--   (card.texture / button.texture = lay the pattern on cards / buttons; button style "block" = flat block + light inner line;
--    title place "bar" = full-width coloured header (title.barScreen = its height as part of the SCREEN, or barHeight = part of
--    the window), close place "bar"; close.edge colour; motion.blur px)
local rgb = Color3.fromRGB
local function F(name: string, w: Enum.FontWeight?): Font
	return Font.new("rbxasset://fonts/families/" .. name .. ".json", w or Enum.FontWeight.Bold)
end

local Skins = {}

Skins.Base = {
	color = {
		ink = rgb(20, 20, 28),
		panel = rgb(245, 245, 250),
		panelTop = rgb(255, 255, 255),
		card = rgb(230, 232, 240),
		text = rgb(30, 32, 44),
		textDim = rgb(110, 114, 130),
		title = rgb(30, 32, 44),
		textStroke = rgb(255, 255, 255),
		accent = rgb(60, 130, 255),
		good = rgb(40, 190, 90),
		bad = rgb(235, 70, 70),
		money = rgb(240, 170, 20),
		premium = rgb(130, 80, 240),
		disabled = rgb(170, 174, 186),
		tabOn = rgb(60, 130, 255),
		tabOff = rgb(200, 205, 220),
		dim = rgb(0, 0, 0),
		dimTransparency = 0.5,
		track = rgb(210, 214, 226),
		buttonText = rgb(255, 255, 255),
		buttonEdge = rgb(255, 255, 255),
	},
	font = {
		title = F("BuilderSans", Enum.FontWeight.ExtraBold),
		body = F("BuilderSans", Enum.FontWeight.Bold),
		button = F("BuilderSans", Enum.FontWeight.ExtraBold),
	},
	panel = { style = "flat", corner = 14, stroke = 2, strokeTransparency = 0, transparency = 0, shadow = 6 },
	card = { corner = 10, stroke = 0, strokeTransparency = 0, transparency = 0 },
	button = {
		style = "flat",
		corner = UDim.new(0.25, 0),
		stroke = 0,
		lip = 0,
		shine = 0.15,
		shade = 0.1,
		hover = 1.05,
		press = 0.94,
	},
	title = { place = "inside" },
	close = { style = "square", place = "inside" },
	text = {
		stroke = { title = 0, head = 0, body = 0, small = 0, price = 0 },
		strokeTransparency = 0,
		gradient = false,
	},
	motion = { open = "fade", time = 0.2 },
	sound = {
		Click = "",
		Hover = "", -- the mouse enters a button or a HUD tile
		Open = "",
		Toast = "",
		Error = "",
		Banner = "",
		Burst = "",
		Coin = "",
		Reward = "",
		Tick = "",
	},
	icon = { Money = "" },
	hud = { moneyPanel = true, tileCols = 1, tileSize = 0.085, tileCorner = 12, tileShine = false },
	-- effect sprites (white PNGs from scripts/make_textures.py; "" = plain shapes): sparkle, glow, ring, raysLight,
	-- wheel slices wedge6 / wedge8
	texture = {
		image = "",
		tile = 28,
		transparency = 0,
		rays = "",
		sparkle = "",
		glow = "",
		ring = "",
		raysLight = "",
		wedge6 = "",
		wedge8 = "",
		pointer = "",
		wheelOverlay = "",
		wheelRim = "",
		wheelPointer = "",
		wheelHub = "",
		wheelStand = "",
		spinnerArrow = "",
		machines = {},
	},
	toast = { style = "pill" },
}

-- CANDY: cream panels, pink and mint, round pill buttons with a white edge, the window drops in and bounces
Skins.Candy = {
	color = {
		ink = rgb(120, 60, 90),
		panel = rgb(255, 244, 236),
		panelTop = rgb(255, 252, 248),
		card = rgb(255, 228, 236),
		text = rgb(110, 50, 80),
		textDim = rgb(170, 120, 140),
		title = rgb(255, 255, 255),
		textStroke = rgb(210, 70, 130),
		accent = rgb(255, 110, 170),
		good = rgb(70, 205, 160),
		bad = rgb(255, 95, 95),
		money = rgb(255, 180, 40),
		premium = rgb(160, 110, 255),
		disabled = rgb(205, 190, 200),
		tabOn = rgb(255, 110, 170),
		tabOff = rgb(255, 200, 220),
		dim = rgb(80, 20, 50),
		dimTransparency = 0.55,
		track = rgb(250, 215, 225),
		buttonText = rgb(255, 255, 255),
		buttonEdge = rgb(255, 255, 255),
	},
	font = {
		title = F("LuckiestGuy", Enum.FontWeight.Regular),
		body = F("Nunito", Enum.FontWeight.ExtraBold),
		button = F("LuckiestGuy", Enum.FontWeight.Regular),
	},
	panel = { style = "gradient", corner = 26, stroke = 4, transparency = 0, shadow = 8 },
	card = { corner = 18, stroke = 2, transparency = 0 },
	button = {
		style = "pill",
		corner = UDim.new(0.5, 0),
		stroke = 3,
		shine = 0.25,
		shade = 0.12,
		hover = 1.07,
		press = 0.92,
	},
	title = { place = "ribbon" },
	close = { style = "round", place = "corner" },
	text = { stroke = { title = 3, head = 0, body = 0, small = 0, price = 2 }, gradient = false },
	motion = { open = "drop", time = 0.22 },
	hud = { moneyPanel = true, tileCols = 1, tileSize = 0.09, tileCorner = 22 },
}

-- NEON: dark see-through glass with a glowing cyan edge, outline buttons, a sharp title top-left, fades in
Skins.Neon = {
	color = {
		ink = rgb(0, 230, 255),
		panel = rgb(10, 14, 30),
		panelTop = rgb(20, 26, 50),
		card = rgb(16, 22, 44),
		text = rgb(225, 245, 255),
		textDim = rgb(120, 150, 190),
		title = rgb(0, 235, 255),
		textStroke = rgb(0, 60, 90),
		accent = rgb(0, 220, 255),
		good = rgb(60, 255, 150),
		bad = rgb(255, 60, 120),
		money = rgb(255, 230, 60),
		premium = rgb(200, 90, 255),
		disabled = rgb(70, 80, 110),
		tabOn = rgb(0, 220, 255),
		tabOff = rgb(60, 70, 110),
		dim = rgb(0, 0, 10),
		dimTransparency = 0.35,
		track = rgb(25, 32, 60),
		buttonText = rgb(235, 250, 255),
		buttonEdge = rgb(0, 230, 255),
	},
	font = {
		title = F("Michroma", Enum.FontWeight.Regular),
		body = F("TitilliumWeb", Enum.FontWeight.Bold),
		button = F("TitilliumWeb", Enum.FontWeight.Bold),
	},
	panel = { style = "glass", corner = 6, stroke = 2, strokeTransparency = 0.15, transparency = 0.18, shadow = false },
	card = { corner = 4, stroke = 1, strokeTransparency = 0.6, transparency = 0.25 },
	button = { style = "outline", corner = UDim.new(0, 4), stroke = 2, hover = 1.04, press = 0.96 },
	title = { place = "inside" },
	close = { style = "text", place = "inside" },
	text = {
		stroke = { title = 1, head = 0, body = 0, small = 0, price = 0 },
		strokeTransparency = 0.3,
		gradient = false,
	},
	motion = { open = "fade", time = 0.18 },
	hud = { moneyPanel = true, tileCols = 1, tileSize = 0.075, tileCorner = 4 },
}

-- PAPER: warm parchment, brown ink, a stitched inner edge, flat inked buttons, slides up from below
Skins.Paper = {
	color = {
		ink = rgb(90, 60, 35),
		panel = rgb(240, 226, 196),
		panelTop = rgb(248, 236, 210),
		card = rgb(226, 208, 172),
		text = rgb(80, 52, 30),
		textDim = rgb(140, 110, 80),
		title = rgb(80, 52, 30),
		textStroke = rgb(250, 240, 220),
		accent = rgb(200, 100, 50),
		good = rgb(95, 150, 60),
		bad = rgb(190, 60, 45),
		money = rgb(205, 145, 30),
		premium = rgb(120, 80, 170),
		disabled = rgb(180, 165, 140),
		tabOn = rgb(200, 100, 50),
		tabOff = rgb(205, 180, 140),
		dim = rgb(40, 25, 10),
		dimTransparency = 0.5,
		track = rgb(215, 195, 160),
		buttonText = rgb(255, 248, 235),
		buttonEdge = rgb(90, 60, 35),
	},
	font = {
		title = F("Fondamento", Enum.FontWeight.Bold),
		body = F("Merriweather", Enum.FontWeight.Bold),
		button = F("Merriweather", Enum.FontWeight.Heavy),
	},
	panel = { style = "paper", corner = 10, stroke = 3, transparency = 0, shadow = 5 },
	card = { corner = 6, stroke = 2, strokeTransparency = 0.5, transparency = 0 },
	button = { style = "flat", corner = UDim.new(0, 6), stroke = 2, hover = 1.04, press = 0.95 },
	title = { place = "edge" },
	close = { style = "square", place = "corner" },
	text = { stroke = { title = 2, head = 0, body = 0, small = 0, price = 0 }, gradient = false },
	motion = { open = "slide", time = 0.22 },
	hud = { moneyPanel = true, tileCols = 1, tileSize = 0.085, tileCorner = 8 },
}

-- TOY: bright blue plastic, chunky yellow-lipped buttons, heavy rounded type, pops in
Skins.Toy = {
	color = {
		ink = rgb(15, 30, 80),
		panel = rgb(40, 110, 230),
		panelTop = rgb(80, 160, 255),
		card = rgb(25, 80, 190),
		text = rgb(255, 255, 255),
		textDim = rgb(190, 215, 255),
		title = rgb(255, 230, 60),
		textStroke = rgb(15, 30, 80),
		accent = rgb(255, 200, 30),
		good = rgb(80, 220, 60),
		bad = rgb(255, 70, 60),
		money = rgb(255, 225, 50),
		premium = rgb(190, 90, 255),
		disabled = rgb(120, 140, 180),
		tabOn = rgb(255, 200, 30),
		tabOff = rgb(90, 140, 230),
		dim = rgb(5, 15, 50),
		dimTransparency = 0.45,
		track = rgb(20, 60, 150),
		buttonText = rgb(255, 255, 255),
		buttonEdge = rgb(255, 255, 255),
	},
	font = {
		title = F("DenkOne", Enum.FontWeight.Regular),
		body = F("Nunito", Enum.FontWeight.Heavy),
		button = F("DenkOne", Enum.FontWeight.Regular),
	},
	panel = { style = "gradient", corner = 20, stroke = 5, transparency = 0.05, shadow = false },
	card = { corner = 14, stroke = 3, transparency = 0.1 },
	button = {
		style = "chunky",
		corner = UDim.new(0.3, 0),
		stroke = 3,
		lip = 6,
		shine = 0.3,
		shade = 0.15,
		hover = 1.05,
		press = 0.97,
	},
	title = { place = "edge" },
	close = { style = "round", place = "corner" },
	text = { stroke = { title = 4, head = 2.5, body = 2, small = 1.5, price = 2.5 }, gradient = 0.25 },
	motion = { open = "pop", time = 0.2 },
	hud = { moneyPanel = false, tileCols = 2, tileSize = 0.08, tileCorner = 16 },
}

-- STUD: toy-brick blocks. Slate window with a coloured studded header bar (each window picks its colour), square red
-- close, white text with a heavy black edge, studded coloured cells and tiles, world blur behind windows.
-- Needs the kit's own textures uploaded (scripts/make_textures.py -> stud_square.png, rays.png): put the ids below.
Skins.Stud = {
	color = {
		ink = rgb(22, 24, 32),
		panel = rgb(62, 68, 82),
		panelTop = rgb(62, 68, 82),
		card = rgb(0, 140, 255),
		text = rgb(255, 255, 255),
		textDim = rgb(190, 198, 214),
		title = rgb(255, 255, 255),
		textStroke = rgb(18, 18, 24),
		accent = rgb(255, 20, 60),
		good = rgb(50, 225, 20),
		bad = rgb(255, 25, 50),
		money = rgb(255, 225, 0),
		premium = rgb(60, 200, 90),
		disabled = rgb(118, 122, 132),
		tabOn = rgb(255, 205, 0),
		tabOff = rgb(96, 104, 122),
		dim = rgb(0, 0, 0),
		dimTransparency = 0.75,
		track = rgb(36, 40, 50),
		buttonText = rgb(255, 255, 255),
		buttonEdge = rgb(22, 24, 32),
		knob = rgb(40, 170, 255),
		badge = rgb(80, 230, 90),
		inputBack = rgb(34, 38, 48),
	},
	font = {
		title = F("FredokaOne", Enum.FontWeight.Regular),
		body = F("BuilderSans", Enum.FontWeight.Heavy),
		button = F("FredokaOne", Enum.FontWeight.Regular),
	},
	panel = { style = "flat", corner = 6, stroke = 4, transparency = 0, shadow = false },
	card = {
		corner = 6,
		stroke = 3,
		transparency = 0,
		texture = true,
		bevel = { lip = 5, rim = 0.4 }, -- Claude 2026-12-08 frame v2: thick toy-tile edge
		vivid = { top = { 1.25, 1.22 }, bottom = { 1.3, 1.0 } },
	}, -- Claude 2026-12-08: owner said colours were "จืด"; HSV push, no white wash
	button = {
		style = "block",
		corner = UDim.new(0, 5),
		stroke = 3,
		texture = false,
		shine = 0.12,
		shade = 0.12,
		hover = 1.05,
		press = 0.94,
	},
	title = { place = "bar", barScreen = 0.1 }, -- bar = 10% of the screen height on every window
	close = { style = "square", place = "bar", edge = rgb(255, 255, 255), edgePx = 3 },
	text = {
		stroke = { title = 3, head = 2.5, body = 2, small = 1.5, price = 2.5 },
		strokeTransparency = 0,
		gradient = false,
	},
	motion = { open = "pop", time = 0.16, blur = 16 },
	hud = {
		moneyPanel = false,
		moneyColor = rgb(235, 255, 225),
		tileCols = 2,
		tileSize = 0.12,
		tileCorner = 6,
		tileStroke = 3,
		tileGapY = 1.12,
		captionInside = true,
		floatSize = 0.15,
		tileShine = 5,
	},
	-- put the uploaded ids here (assets/textures: stud_square, rays, sparkle, glow, ring, rays_light, wedge_6, wedge_8)
	texture = {
		image = "",
		tile = 22,
		transparency = 0.4,
		rays = "",
		sparkle = "",
		glow = "",
		ring = "",
		raysLight = "",
		wedge6 = "",
		wedge8 = "",
		pointer = "",
		wheelOverlay = "",
		wheelRim = "",
		wheelPointer = "",
		wheelHub = "",
		wheelStand = "",
		spinnerArrow = "",
		machines = {},
	},
	toast = { style = "strip" },
}
-- 99 STYLES (Claude 2026-12-08, owner: "ทำให้ครบ 99 อัน โครงเดิม แต่สไตล์เปลี่ยน"): the Stud skin + 11 families
-- (surface pattern, fonts, corners, outline, ink) x 9 colourways (3 window colours x 3 colour moods).
-- Skins.style(n, C) -> changes for K.use("Stud", changes), the demo palette C moved to the mood, a display name.
-- Style 1 = the approved Stud look exactly. pattern = a texture name (scripts/make_patterns.py), the game maps it to
-- an image id. Families keep the kit's layout and code; only the look data changes.
local function mix(a: Color3, b: Color3, t: number): Color3
	return a:Lerp(b, t)
end
local MOOD = { -- palette change + the card colour push (card.vivid) that goes with it, so moods really differ
	vivid = {
		f = function(c: Color3)
			return c
		end,
		v = { top = { 1.25, 1.22 }, bottom = { 1.3, 1.0 } },
	},
	deep = {
		f = function(c: Color3)
			local h, s, v = c:ToHSV()
			return Color3.fromHSV(h, math.min(1, s * 1.08), v * 0.7)
		end,
		v = { top = { 1.12, 0.98 }, bottom = { 1.15, 0.72 } },
	},
	pastel = {
		f = function(c: Color3)
			local h, s, v = c:ToHSV()
			return Color3.fromHSV(h, s * 0.5, math.min(1, v * 0.85 + 0.2))
		end,
		v = { top = { 0.78, 1.12 }, bottom = { 0.88, 1.0 } },
	},
	neon = {
		f = function(c: Color3)
			local h = c:ToHSV()
			return Color3.fromHSV(h, 1, 1)
		end,
		v = { top = { 1.4, 1.3 }, bottom = { 1.4, 1.05 } },
	},
	warm = {
		f = function(c: Color3)
			return mix(c, rgb(255, 110, 0), 0.3)
		end,
		v = { top = { 1.2, 1.15 }, bottom = { 1.25, 0.95 } },
	},
	cool = {
		f = function(c: Color3)
			return mix(c, rgb(0, 140, 255), 0.3)
		end,
		v = { top = { 1.2, 1.15 }, bottom = { 1.25, 0.95 } },
	},
	dusk = {
		f = function(c: Color3)
			return mix(c, rgb(130, 30, 190), 0.32)
		end,
		v = { top = { 1.15, 1.05 }, bottom = { 1.2, 0.85 } },
	},
}
local R, B, H = Enum.FontWeight.Regular, Enum.FontWeight.Bold, Enum.FontWeight.Heavy
-- THE 10 THEMES (Claude 2026-12-08, owner: "ทำมาแค่ 10 อันก่อน ... เอาไปทำแมพที่แตกต่างกันได้หมด"): one theme per kind of map.
-- Same kit, same layout; a theme only changes look data. Fields:
--   name, map (what game it suits), pattern (texture name, scripts/make_patterns.py) + tile + pt (pattern transparency),
--   title / body = { font family, weight }, corner, stroke, lip (bevel depth), ink (outlines), panel (window back),
--   text (window text) , palette = the 8 named colours the game uses for cards, tiles, prizes and window bars
--   (keep each key near its hue: red stays a red, so the icons' "opposite colour" pairs still pop), vivid = card push,
--   or mood = a MOOD name to make the palette from the base one; bar = one colour for every window's title bar (optional);
--   text / textDim / textStroke / track / premium / panelTop optional; close = close button colour; rim = card rim colour;
--   strokes = { title, head, body, small, price } text outline widths.
Skins.themes = {
	{ name = "Stud", map = "Simulator / Tycoon", pattern = "stud_square", tile = 22, pt = 0.4 }, -- 1 = the approved Stud skin, untouched
	-- 2 CANDY: sweet shop - bubblegum-pink bars on a light lilac window, plum ink, big jelly-round tiles, glossy gumdrop polka studs
	{
		name = "Candy",
		map = "Obby / Pet sim / Cute",
		pattern = "stud_round",
		tile = 40,
		pt = 0.38,
		title = { "LuckiestGuy", R },
		body = { "Nunito", H },
		corner = 18,
		stroke = 3,
		lip = 7,
		ink = rgb(105, 28, 88),
		textStroke = rgb(100, 22, 82),
		panel = rgb(198, 160, 242),
		panelTop = rgb(214, 182, 250),
		track = rgb(128, 72, 172),
		textDim = rgb(250, 235, 255),
		bar = rgb(255, 100, 185),
		premium = rgb(60, 210, 165),
		close = rgb(140, 70, 220), -- checker: red close vanished on pink
		vivid = { top = { 0.9, 1.12 }, bottom = { 1.08, 1.0 } },
		palette = {
			red = rgb(240, 45, 85),
			orange = rgb(255, 150, 55),
			yellow = rgb(255, 212, 50),
			green = rgb(50, 215, 120),
			blue = rgb(75, 145, 255),
			cyan = rgb(40, 205, 228),
			violet = rgb(160, 95, 255),
			pink = rgb(255, 95, 190),
		},
	},
	-- 3 WOOD: farm signboard - grass-green bars on a warm oak window, dark-brown ink, chunky planks (deep lip), earthy sunny colours
	{
		name = "Wood",
		map = "Farm / Village / RPG",
		pattern = "pat_wood",
		tile = 96,
		pt = 0.22,
		title = { "DenkOne", R },
		body = { "Ubuntu", B },
		corner = 5,
		stroke = 4,
		lip = 8,
		ink = rgb(52, 28, 10),
		textStroke = rgb(48, 24, 8),
		panel = rgb(160, 106, 58),
		track = rgb(86, 50, 24),
		textDim = rgb(255, 236, 200),
		bar = rgb(196, 52, 36),
		premium = rgb(70, 190, 95),
		close = rgb(60, 32, 12),
		rim = rgb(255, 222, 160), -- barn-red sign
		vivid = { top = { 0.95, 1.0 }, bottom = { 1.1, 0.72 } },
		palette = {
			red = rgb(215, 52, 38),
			orange = rgb(240, 128, 28),
			yellow = rgb(252, 200, 40),
			green = rgb(92, 180, 38),
			blue = rgb(50, 132, 215),
			cyan = rgb(38, 178, 196),
			violet = rgb(128, 78, 190),
			pink = rgb(236, 98, 130),
		},
	},
	-- 4 PIXEL: arcade cabinet - hot-magenta bars on a near-black window, pure black ink, 0 corners, flat 3 px lip, scanline pixels, pure neon colours
	{
		name = "Pixel",
		map = "Retro / Arcade / Minigames",
		pattern = "pat_pixel",
		tile = 64,
		pt = 0.3,
		title = { "PressStart2P", R },
		body = { "Inconsolata", H },
		corner = 0,
		stroke = 4,
		lip = 3,
		ink = rgb(0, 0, 0),
		textStroke = rgb(0, 0, 0),
		panel = rgb(24, 18, 44),
		track = rgb(8, 6, 18),
		textDim = rgb(170, 160, 220),
		bar = rgb(245, 20, 200),
		premium = rgb(0, 235, 255),
		close = rgb(0, 220, 255),
		vivid = { top = { 1.3, 1.25 }, bottom = { 1.3, 0.82 } },
		palette = {
			red = rgb(255, 20, 60),
			orange = rgb(255, 120, 0),
			yellow = rgb(255, 232, 0),
			green = rgb(40, 240, 40),
			blue = rgb(30, 90, 255),
			cyan = rgb(0, 232, 255),
			violet = rgb(150, 40, 255),
			pink = rgb(255, 30, 170),
		},
	},
	-- 5 FROST: ice palace - glacier-blue bars on a pale frosted window (the only near-white one), navy ink, snowflake pattern, cool bright colours
	{
		name = "Frost",
		map = "Winter / Ice / Christmas",
		pattern = "pat_frost",
		tile = 80,
		pt = 0.15,
		title = { "Montserrat", H },
		body = { "Montserrat", B },
		corner = 12,
		stroke = 3,
		lip = 5,
		ink = rgb(18, 48, 108),
		textStroke = rgb(14, 40, 96),
		panel = rgb(205, 230, 250),
		panelTop = rgb(228, 243, 255),
		track = rgb(70, 130, 200),
		textDim = rgb(225, 240, 255),
		bar = rgb(38, 150, 245),
		premium = rgb(40, 210, 140),
		vivid = { top = { 0.9, 1.16 }, bottom = { 1.15, 0.98 } },
		palette = {
			red = rgb(238, 40, 72),
			orange = rgb(255, 140, 48),
			yellow = rgb(255, 214, 46),
			green = rgb(36, 206, 136),
			blue = rgb(40, 110, 238),
			cyan = rgb(60, 218, 245),
			violet = rgb(140, 100, 255),
			pink = rgb(255, 105, 190),
		},
	},
	-- 6 LAVA: volcano forge - molten-orange bars on a charcoal-red window, black-brown ink, heavy 5 px outline, near-square corners, glowing cracks, hot deep colours
	{
		name = "Lava",
		map = "Volcano / Fighting / Boss",
		pattern = "pat_lava",
		tile = 80,
		pt = 0.15,
		title = { "Oswald", B },
		body = { "Oswald", B },
		corner = 2,
		stroke = 5,
		lip = 7,
		ink = rgb(22, 4, 0),
		textStroke = rgb(30, 6, 0),
		panel = rgb(38, 26, 24),
		track = rgb(18, 10, 8),
		textDim = rgb(255, 190, 150),
		bar = rgb(255, 92, 0),
		premium = rgb(255, 200, 20),
		close = rgb(40, 12, 6),
		rim = rgb(255, 140, 20), -- checker: Sarpanch H filled in 0/D
		vivid = { top = { 1.2, 1.25 }, bottom = { 1.35, 0.6 } },
		palette = {
			red = rgb(232, 18, 28),
			orange = rgb(255, 108, 0),
			yellow = rgb(255, 202, 20),
			green = rgb(92, 222, 28),
			blue = rgb(30, 100, 236),
			cyan = rgb(0, 198, 228),
			violet = rgb(150, 30, 222),
			pink = rgb(255, 40, 112),
		},
	},
	-- 7 SPACE: starship console: electric cyan bar on a near-black navy hull, hard 3 px corners, thin lip, circuit + star pattern, neon palette that glows on dark
	{
		name = "Space",
		map = "Sci-fi / Space / Tech",
		pattern = "pat_space",
		tile = 56,
		pt = 0.05,
		title = { "Zekton", R },
		body = { "TitilliumWeb", B },
		corner = 3,
		stroke = 3,
		lip = 4,
		ink = rgb(4, 8, 26),
		panel = rgb(18, 34, 92),
		bar = rgb(0, 214, 255),
		text = rgb(255, 255, 255),
		textDim = rgb(150, 205, 255),
		textStroke = rgb(2, 4, 16),
		track = rgb(6, 12, 32),
		premium = rgb(0, 245, 170),
		vivid = { top = { 1.3, 1.25 }, bottom = { 1.35, 0.78 } },
		palette = {
			red = rgb(255, 36, 96),
			orange = rgb(255, 128, 16),
			yellow = rgb(255, 232, 20),
			green = rgb(24, 240, 110),
			blue = rgb(36, 96, 255),
			cyan = rgb(0, 232, 255),
			violet = rgb(150, 56, 255),
			pink = rgb(255, 48, 208),
		},
	},
	-- 8 OCEAN: sunny lagoon: coral bar on a mid sea-teal window, big round 18 px corners, thick 7 px lip, scallop waves + bubbles, tropical palette
	{
		name = "Ocean",
		map = "Beach / Fishing / Island",
		pattern = "pat_ocean",
		tile = 64,
		pt = 0.22,
		title = { "Bangers", R },
		body = { "ComicNeueAngular", B },
		corner = 18,
		stroke = 3,
		lip = 7,
		ink = rgb(6, 44, 92),
		panel = rgb(8, 104, 138),
		bar = rgb(255, 110, 86),
		close = rgb(8, 62, 120),
		text = rgb(255, 255, 255),
		textDim = rgb(200, 240, 255),
		textStroke = rgb(4, 34, 74),
		track = rgb(4, 66, 96),
		premium = rgb(255, 196, 40),
		vivid = { top = { 1.15, 1.25 }, bottom = { 1.2, 1.0 } },
		palette = {
			red = rgb(255, 72, 84),
			orange = rgb(255, 150, 30),
			yellow = rgb(255, 224, 40),
			green = rgb(60, 220, 80),
			blue = rgb(24, 112, 250),
			cyan = rgb(0, 222, 210),
			violet = rgb(160, 92, 255),
			pink = rgb(255, 84, 168),
		},
	},
	-- 9 ROYAL: jewel castle: sapphire bar, deep wine-velvet window, GOLD text everywhere, heavy serif titles, 4 px outline, crown + gem lattice, jewel palette
	{
		name = "Royal",
		map = "Fantasy / Medieval / Kingdom",
		pattern = "pat_royal",
		tile = 64,
		pt = 0.28,
		title = { "Merriweather", H },
		body = { "SourceSansPro", B },
		corner = 4,
		stroke = 4,
		lip = 6,
		ink = rgb(48, 10, 20),
		panel = rgb(104, 22, 54),
		bar = rgb(214, 160, 24),
		rim = rgb(255, 205, 70), -- checker: needed gold
		text = rgb(255, 222, 120),
		textDim = rgb(232, 192, 140),
		textStroke = rgb(40, 8, 16),
		track = rgb(50, 10, 26),
		premium = rgb(255, 190, 40),
		vivid = { top = { 1.15, 1.12 }, bottom = { 1.25, 0.72 } },
		palette = {
			red = rgb(225, 22, 64),
			orange = rgb(255, 140, 20),
			yellow = rgb(255, 204, 36),
			green = rgb(16, 196, 108),
			blue = rgb(34, 92, 236),
			cyan = rgb(0, 196, 220),
			violet = rgb(148, 52, 230),
			pink = rgb(240, 64, 150),
		},
	},
	-- 10 SPOOKY: haunted night: toxic slime-lime bar on a near-black purple window, drippy titles, cobweb + bat pattern, candy-night palette with dark card bottoms
	{
		name = "Spooky",
		map = "Horror / Halloween / Night",
		pattern = "pat_spooky",
		tile = 72,
		pt = 0.15,
		title = { "Creepster", R },
		body = { "Oswald", B },
		corner = 8,
		stroke = 4,
		lip = 5,
		ink = rgb(10, 4, 14),
		panel = rgb(44, 18, 58),
		bar = rgb(140, 235, 30),
		rim = rgb(150, 240, 40),
		strokes = { title = 1.5, head = 1.5 }, -- slime lime (Wood is barn red now)
		text = rgb(255, 255, 255),
		textDim = rgb(206, 184, 236),
		textStroke = rgb(8, 2, 10),
		track = rgb(20, 8, 28),
		premium = rgb(150, 40, 240),
		vivid = { top = { 1.25, 1.15 }, bottom = { 1.3, 0.62 } },
		palette = {
			red = rgb(232, 20, 44),
			orange = rgb(255, 118, 0),
			yellow = rgb(255, 206, 24),
			green = rgb(110, 230, 20),
			blue = rgb(56, 76, 240),
			cyan = rgb(30, 226, 200),
			violet = rgb(150, 40, 240),
			pink = rgb(240, 40, 170),
		},
	},
}
Skins.styleCount = #Skins.themes
-- Skins.style(n, C) -> changes for K.use("Stud", changes), the palette for the game's named colours, a display name
function Skins.style(n: number, C: { [string]: Color3 }): (any, { [string]: Color3 }, string)
	n = math.clamp(math.floor(n), 1, Skins.styleCount)
	local f = Skins.themes[n]
	local label = string.format("%02d  %s - %s", n, string.upper(f.name), f.map)
	if n == 1 then
		return { texture = { pattern = f.pattern, tile = f.tile, transparency = f.pt }, hud = {} }, C, label
	end
	local M = MOOD[f.mood or "vivid"]
	local P = {}
	for k, c in C do
		P[k] = (f.palette and f.palette[k]) or M.f(c)
	end
	local panel = f.panel
	local changes = {
		color = {
			ink = f.ink,
			panel = panel,
			panelTop = f.panelTop or panel,
			card = P.blue,
			textStroke = f.textStroke or mix(f.ink, rgb(0, 0, 0), 0.4),
			text = f.text or rgb(255, 255, 255),
			title = f.text or rgb(255, 255, 255),
			textDim = f.textDim or mix(f.text or rgb(255, 255, 255), panel, 0.3),
			accent = P.red,
			good = P.green,
			bad = P.red,
			money = P.yellow,
			premium = f.premium or M.f(rgb(60, 200, 90)),
			track = f.track or mix(panel, rgb(0, 0, 0), 0.42),
			buttonEdge = f.ink,
			knob = P.cyan,
			badge = P.green,
			inputBack = mix(panel, rgb(0, 0, 0), 0.45),
			tabOn = P.yellow,
			tabOff = mix(panel, rgb(255, 255, 255), 0.18),
		},
		font = { title = F(f.title[1], f.title[2]), body = F(f.body[1], f.body[2]), button = F(f.title[1], f.title[2]) },
		panel = { corner = f.corner, stroke = f.stroke + 1 },
		card = {
			corner = f.corner,
			stroke = f.stroke,
			bevel = { lip = f.lip, rim = 0.4, rimColor = f.rim },
			vivid = f.vivid or M.v,
		},
		button = { corner = UDim.new(0, math.max(0, f.corner - 1)), stroke = f.stroke },
		hud = { tileCorner = f.corner, tileStroke = f.stroke },
		texture = { pattern = f.pattern, tile = f.tile, transparency = f.pt },
		title = { barColor = f.bar }, -- nil = each window keeps its own colour
		close = { color = f.close }, -- close button colour when red would vanish on the bar
		text = { stroke = f.strokes }, -- per-theme text outline widths (merged over the skin's)
	}
	return changes, P, label
end
return Skins
