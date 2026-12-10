-- StudDemo (Claude 2026-12-08): every Stud UI screen wired up and working, as a starting point for a new game.
-- LocalScript in StarterPlayerScripts; KitUI + KitSkins in ReplicatedStorage.Shared.
-- Money / spins / claims here are LOCAL demo state: in a real game ask the server (RemoteFunction) and show its answer.
-- Robux offers only show a toast here: put MarketplaceService:PromptProductPurchase(player, PRODUCT_ID) in buyOffer.
local RS = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local K = require(RS:WaitForChild("Shared"):WaitForChild("KitUI"))

-- images: PREVIEW = Studio-only local files (assets copied into <Studio>\content\textures\KitPreview_TEMP).
-- After uploading, set PREVIEW = nil and fill ID with the rbxassetid:// of each file.
local PREVIEW: string? = "rbxasset://textures/KitPreview_TEMP/"
local ID: { [string]: string } = {
	-- textures: stud_square, rays, rays_light, sparkle, glow, ring, wedge_6, wedge_8, pointer, wheel_overlay
	-- icons: basket, gift, calendar, check, wheel, stopwatch, potion, sneaker, cash, key, chest, torch, orb, gear, bill, trophy
}
local TEX = { stud_round = true, pat_wood = true, pat_pixel = true, pat_frost = true, pat_lava = true, pat_space = true, pat_ocean = true, pat_jungle = true, pat_royal = true, pat_spooky = true, stud_square = true, rays = true, rays_light = true, sparkle = true, glow = true, ring = true, wedge_6 = true, wedge_8 = true, pointer = true, wheel_overlay = true, wheel_rim = true, wheel_pointer = true, wheel_hub = true, wheel_stand = true, spinner_arrow = true }
local function I(n: string): string
	if PREVIEW then
		-- Claude 2026-12-08: theme patterns get a "_r2" file name in the preview folder so Studio does not show a cached old copy
		local bust = if string.sub(n, 1, 4) == "pat_" or n == "stud_round" then "_r2" else ""
		return PREVIEW .. (if TEX[n] then n .. bust else "v6_" .. n) .. ".png"
	end
	return ID[n] or ""
end

-- machine parts (assets/machines/<name>.png, copied to the preview folder as m_<name>.png)
local function MP(n: string): string
	if PREVIEW then
		return PREVIEW .. "m_" .. n .. ".png"
	end
	return ID["m_" .. n] or ""
end
local rgb = Color3.fromRGB
local C = {
	red = rgb(255, 30, 60), orange = rgb(255, 130, 0), yellow = rgb(255, 200, 0), green = rgb(50, 215, 10),
	blue = rgb(0, 140, 255), cyan = rgb(0, 190, 255), violet = rgb(130, 50, 255), pink = rgb(255, 30, 120),
}
-- Claude 2026-12-08: pick one of the 99 styles (KitSkins.style). _G.StudStyle lets a test switch it; 1 = Stud.
local STYLE = (_G :: any).StudStyle or 1
local styleChanges, styleC, styleName = K.style(STYLE, C)
C = styleC
local pattern = styleChanges.texture.pattern
styleChanges.texture = {
		image = I(pattern), tile = styleChanges.texture.tile, transparency = styleChanges.texture.transparency, rays = I("rays"), raysLight = I("rays_light"), sparkle = I("sparkle"), glow = I("glow"),
		ring = I("ring"), wedge6 = I("wedge_6"), wedge8 = I("wedge_8"), pointer = I("pointer"), wheelOverlay = I("wheel_overlay"), wheelRim = I("wheel_rim"), wheelPointer = I("wheel_pointer"), wheelHub = I("wheel_hub"), wheelStand = I("wheel_stand"), spinnerArrow = I("spinner_arrow"),
		machines = { -- Claude 2026-12-08: the three prize machines
			bot = { body = MP("bot_body"), lever = MP("bot_lever"), pointer = MP("bot_pointer"), blink = MP("bot_blink") },
			big = { lever = MP("bot_lever"), pointer = MP("bot_pointer"), burst = MP("burst") }, -- the big wheel uses the bot's lever + beak
			gear = { frame = MP("gear_frame"), ring = MP("gear_ring"), crank = MP("gear_crank"), flag = MP("gear_flag") },
			gacha = { body = MP("gacha_body"), knob = MP("gacha_knob"), capsule = MP("gacha_capsule"), open = MP("gacha_open") },
		},
	}
styleChanges.icon = { Money = I("cash") }
styleChanges.hud.tileTop = 0.3
K.use("Stud", styleChanges)

-- demo state
local money = 12100
local spins = 5
local dailyToday = 2 -- day 1 already claimed
local dailyGot: { [number]: boolean } = { [1] = true }
local usedCodes: { [string]: boolean } = {}
local startClock = os.clock()

local hud = K.screen("StudHUD", 5)
local setMoney, moneyBox = K.money(hud, { short = true, icon = I("cash") })
setMoney(money)
local function addMoney(n: number)
	money += n
	setMoney(money)
end
local wins = K.screen("StudWindows", 20)

-- Claude 2026-12-09 (owner: no flying coins): money won from the wheel / shop / rewards goes straight into the
-- counter at the bottom left, no coin burst, no popup.
local function payOut(amount: number, from: any, icon: string?, text: string?)
	addMoney(amount)
	_ = from; _ = icon; _ = text
end

----------------------------------------------------------------------
-- SHOP
----------------------------------------------------------------------
-- Claude 2026-12-08 shop v2 (owner: "หน้า shop ก็ไม่เด่น"): ink-outline icons (sticker), each card the OPPOSITE colour of
-- its icon (blue shoe on orange, purple on yellow/green, gold on blue/red/violet), 4 x 2 cards that fit without
-- scrolling, a few tags only (too many badges = "slop รก"), the Trophy can be bought once and then shows OWNED.
local shopItems = {
	{ name = "Speed Shoes", icon = I("sneaker"), sticker = I("sneaker_ink"), price = 500, color = C.orange },
	{ name = "Lucky Potion", icon = I("potion"), sticker = I("potion_ink"), price = 1200, color = C.yellow, tag = "HOT" },
	{ name = "Golden Key", icon = I("key"), sticker = I("key_ink"), price = 2500, color = C.blue },
	{ name = "Magic Orb", icon = I("orb"), sticker = I("orb_ink"), price = 5000, color = C.green, tag = "-50%", tagColor = C.pink },
	{ name = "Fire Torch", icon = I("torch"), sticker = I("torch_ink"), price = 800, color = C.cyan },
	{ name = "Mystery Gift", icon = I("gift"), sticker = I("gift_ink"), price = 3000, color = C.violet, tag = "NEW", tagColor = C.green },
	{ name = "Big Trophy", icon = I("trophy"), sticker = I("trophy_ink"), price = 10000, color = C.red, once = true },
	{ name = "Treasure", icon = I("chest"), sticker = I("chest_ink"), price = 25000, color = C.blue },
}
local shop = K.shop(wins, "Shop", {
	title = "Shop", strip = "- TODAY'S DEALS -", icon = I("basket"), color = C.yellow, items = shopItems,
	cols = 4, rows = 2, height = 0.8, aspect = 1.42, burst = MP("burst"), priceIcon = I("cash_ink"),
	onBuy = function(_, it)
		if money < it.price then
			K.toast("Not enough cash!", "bad")
			return false
		end
		addMoney(-it.price)
		K.toast("Bought " .. it.name .. "!", "good")
		return true
	end,
})

----------------------------------------------------------------------
-- DAILY REWARDS
----------------------------------------------------------------------
local dailyItems = {
	{ icon = I("cash"), text = "5K Cash", color = C.blue, cash = 5000 },
	{ icon = I("potion"), text = "x2 Luck", color = C.orange },
	{ icon = I("key"), text = "Key", color = C.violet },
	{ icon = I("gift"), text = "Gift", color = C.green },
	{ icon = I("sneaker"), text = "x2 Speed", color = C.yellow },
	{ icon = I("orb"), text = "Lucky Orb", color = C.cyan },
	{ icon = I("chest"), text = "Mega Chest", color = "rainbow", cash = 100000 },
}
local daily: any
local setDailyDot: any
local function refreshDaily()
	for i = 1, #dailyItems do
		daily.mark(i, if dailyGot[i] then "got" elseif i == dailyToday then "today" else "later")
		daily.top(i, "Day " .. i)
	end
	if setDailyDot then
		setDailyDot(not dailyGot[dailyToday])
	end
end
daily = K.rewards(wins, "Daily", {
	title = "Daily Rewards", sub = "Come back every day for better prizes!", icon = I("calendar"), color = C.red,
	items = dailyItems, bigLast = true,
	onPick = function(i, tag)
		if dailyGot[i] then
			return
		end
		if i ~= dailyToday then
			K.shake(tag)
			K.toast("Come back tomorrow!", "bad")
			return
		end
		dailyGot[i] = true
		local it = dailyItems[i]
		if it.cash then
			payOut(it.cash, daily.Cells[i], it.icon, "+" .. it.text)
		else
			K.reward({ icon = it.icon, text = it.text .. "!" })
		end
		refreshDaily()
		-- the next day counts down on its own cell, like a real daily timer
		local nextDay = i + 1
		if dailyItems[nextDay] then
			task.spawn(function()
				local left = 24 * 3600 - 1
				while not dailyGot[nextDay] and daily.Cells[nextDay].Parent do
					daily.top(nextDay, string.format("%02d:%02d:%02d", left // 3600, left % 3600 // 60, left % 60))
					left -= 1
					task.wait(1)
				end
			end)
		end
	end,
})

----------------------------------------------------------------------
-- PLAYTIME REWARDS (short times so the demo unlocks them while you watch)
----------------------------------------------------------------------
local playItems = {
	{ icon = I("bill"), text = "1K Cash", color = C.green, cash = 1000, at = 10 },
	{ icon = I("potion"), text = "x2 Luck", color = C.orange, at = 25 },
	{ icon = I("cash"), text = "5K Cash", color = C.blue, cash = 5000, at = 45 },
	{ icon = I("wheel"), text = "+3 Spins", color = C.yellow, spins = 3, at = 70 },
	{ icon = I("chest"), text = "Chest", color = C.violet, at = 100 },
	{ icon = I("trophy"), text = "25K Cash", color = C.red, cash = 25000, at = 140 },
}
local playGot: { [number]: boolean } = {}
local play: any
local setPlayDot: any
local wheel: any
play = K.rewards(wins, "Playtime", {
	title = "Playtime Rewards", sub = "Stay in the game to unlock prizes!", icon = I("stopwatch"), color = C.green,
	items = playItems, claimText = false,
	words = { got = "CLAIMED", today = "CLAIM!", later = "WAIT..." },
	onPick = function(i, tag)
		local it = playItems[i]
		if playGot[i] then
			return
		end
		if os.clock() - startClock < it.at then
			K.shake(tag)
			return
		end
		playGot[i] = true
		play.mark(i, "got")
		if it.cash then
			payOut(it.cash, play.Cells[i], it.icon, "+" .. it.text)
		elseif it.spins then
			spins += it.spins
			if wheel then
				wheel.SetSpins(spins)
			end
			K.reward({ icon = it.icon, text = it.text })
		else
			K.reward({ icon = it.icon, text = it.text .. "!" })
		end
	end,
})
task.spawn(function()
	while play.Cells[1].Parent do
		local t = os.clock() - startClock
		local ready = false
		for i, it in playItems do
			if not playGot[i] then
				local left = math.max(0, math.ceil(it.at - t))
				if left > 0 then
					play.top(i, string.format("%02d:%02d", left // 60, left % 60))
					play.mark(i, "later")
				else
					play.top(i, "Ready!")
					if play.Tags[i].Text ~= "CLAIM!" then
						play.mark(i, "today")
					end
					ready = true
				end
			else
				play.top(i, "Done")
			end
		end
		if setPlayDot then
			setPlayDot(ready)
		end
		task.wait(1)
	end
end)

----------------------------------------------------------------------
-- CODES
----------------------------------------------------------------------
local CODES = {
	STUD = { cash = 10000, msg = "+10K Cash!" },
	RELEASE = { spins = 5, msg = "+5 Spins!" },
	FREE = { msg = "x2 Speed for 10 min!" },
}
local codes = K.codes(wins, "Codes", {
	title = "Codes", sub = "Follow us for new codes!", icon = I("check"), color = C.blue,
	onRedeem = function(code)
		local key = string.upper(code)
		local c = CODES[key]
		if not c then
			return false, "Invalid code"
		end
		if usedCodes[key] then
			return false, "Code already used!"
		end
		usedCodes[key] = true
		if c.cash then
			task.delay(0.3, function()
				payOut(c.cash, nil, I("cash"), "+" .. K.short(c.cash) .. " Cash")
			end)
		end
		if c.spins then
			spins += c.spins
			if wheel then
				wheel.SetSpins(spins)
			end
		end
		return true, c.msg
	end,
})

----------------------------------------------------------------------
-- LUCKY WHEEL
----------------------------------------------------------------------
-- Claude 2026-12-08 (owner: "icon ข้างในกลืน ไม่เด่น", look at the clip): sticker = the icon with a thick dark ink
-- outline (scripts/make_stickers.py --white 0 --ink 0.035 --color 1.45), and every prize sits on the OPPOSITE colour
-- (green cash on red, purple potion on yellow, gold on blue/violet); warm and cool slices take turns.
local prizes = {
	{ text = "500", icon = I("cash"), sticker = I("cash_ink"), color = C.red, cash = 500, weight = 3 },
	{ text = "Key", icon = I("key"), sticker = I("key_ink"), color = C.blue, weight = 1.5 },
	{ text = "x2 Luck", icon = I("potion"), sticker = I("potion_ink"), color = C.yellow, weight = 2 },
	{ text = "JACKPOT", icon = I("trophy"), sticker = I("trophy_ink"), color = C.violet, cash = 50000, weight = 0.3 },
	{ text = "1K", icon = I("bill"), sticker = I("bill_ink"), color = C.orange, cash = 1000, weight = 2 },
	{ text = "5K", icon = I("chest"), sticker = I("chest_ink"), color = C.green, cash = 5000, weight = 1 },
}
local gearPrizes = {
	{ text = "Gift", icon = I("gift"), sticker = I("gift_ink"), color = C.green, weight = 2 },
	{ text = "x2 Speed", icon = I("sneaker"), sticker = I("sneaker_ink"), color = C.orange, weight = 2 },
	{ text = "Orb", icon = I("orb"), sticker = I("orb_ink"), color = C.yellow, weight = 1.5 },
	{ text = "2K", icon = I("cash"), sticker = I("cash_ink"), color = C.red, cash = 2000, weight = 2 },
	{ text = "Torch", icon = I("torch"), sticker = I("torch_ink"), color = C.violet, weight = 1 },
	{ text = "10K", icon = I("chest"), sticker = I("chest_ink"), color = C.blue, cash = 10000, weight = 0.5 },
}
-- Claude 2026-12-08: three prize machines share the spins (the owner wanted all three concepts built)
local machines = {}
local function machine(style: string, name: string, title: string, icon: string, extra: any?)
	extra = extra or {}
	machines[name] = K.machine(wins, name, {
		style = style, title = title, icon = icon, color = extra.color or C.violet, board = extra.board,
		prizes = extra.prizes or prizes, spinsLeft = spins,
		progress = { value = 2, max = 5, text = "MEGA CHEST", icon = I("chest"), onFull = function()
			payOut(25000, nil, I("chest"), "MEGA CHEST +25K")
		end },
		onResult = function(_, p)
			spins -= 1
			for _, m in machines do
				m.SetSpins(spins)
			end
			if p.cash then
				payOut(p.cash, nil, p.icon, "+" .. K.short(p.cash) .. " Cash")
			else
				K.reward({ icon = p.icon, text = p.text .. "!" })
			end
		end,
	})
	return machines[name]
end
machine("big", "Wheel", "LUCKY SPIN", I("wheel")) -- owner 2026-12-08: big wheel + lever only (the robot "bot" style is kept in the kit)
-- owner 2026-12-08: "เปลี่ยน Gearspin ด้วย ทำให้เหมือนกัน" -> the same big wheel, orange bar, purple board (green SPIN must not sit on green), its own prizes
machine("big", "GearSpin", "GEAR SPIN", I("gear"), { color = C.orange, board = Color3.fromRGB(125, 60, 235), prizes = gearPrizes })
machine("gacha", "Capsules", "CAPSULES", I("orb"))
wheel = { SetSpins = function(k: number)
	for _, m in machines do
		m.SetSpins(k)
	end
end }

-- treasure chest slot: 1, 3 or 5 prizes. Weights are equal so a preview shows every kind; a real game makes 5 rare
-- and lets the server roll.
local chest = require(RS.Shared:WaitForChild("ChestBox"))(K, wins, {
	icon = I("chest"), rays = I("rays_light"), coin = I("cash"), -- rays.png is dark; the light one takes the tier colour
	tiers = {
		{ count = 1, weight = 1, name = "NICE!", color = C.cyan },
		{ count = 3, weight = 1, name = "RARE x3!", color = C.yellow },
		{ count = 5, weight = 1, name = "LEGENDARY x5!", color = C.pink },
	},
	prizes = {
		{ icon = I("cash"), color = C.red, cash = 500 }, { icon = I("key"), color = C.blue, cash = 1000 },
		{ icon = I("potion"), color = C.yellow, cash = 750 }, { icon = I("orb"), color = C.green, cash = 1500 },
		{ icon = I("trophy"), color = C.violet, cash = 5000 }, { icon = I("sneaker"), color = C.orange, cash = 500 },
		{ icon = I("torch"), color = C.cyan, cash = 600 }, { icon = I("gift"), color = C.violet, cash = 2000 },
	},
	onDone = function(total)
		payOut(total, nil, nil, nil)
	end,
})

----------------------------------------------------------------------
-- SETTINGS
----------------------------------------------------------------------
local settings = K.settings(wins, "Settings", {
	title = "Settings", icon = I("gear"), color = C.blue,
	items = {
		{ kind = "toggle", name = "Music", color = C.violet, value = true, onChange = function(on) K.toast("Music " .. (if on then "on" else "off"), "info") end },
		{ kind = "toggle", name = "Sound FX", color = C.orange, value = true },
		{ kind = "toggle", name = "Shadows", color = C.green, value = Lighting.GlobalShadows, onChange = function(on) Lighting.GlobalShadows = on end },
		{ kind = "slider", name = "Music Volume", color = C.blue, value = 0.6 },
		{ kind = "slider", name = "Sound Volume", color = C.pink, value = 0.8 },
	},
})

----------------------------------------------------------------------
-- ROBUX OFFERS (floating icons on the right)
----------------------------------------------------------------------
local function buyOffer(name: string)
	-- real game: game:GetService("MarketplaceService"):PromptProductPurchase(game.Players.LocalPlayer, PRODUCT_ID[name])
	K.toast("Demo: the Robux purchase for " .. name .. " opens here", "info")
end
local offers = {}
-- Claude 2026-12-08 offer v2 (owner: "3หน้านี้โคตรกาก"): each offer has its own colours - a bright board OPPOSITE the
-- icon (green cash on red, rainbow wheel on blue, blue shoe on yellow), the ink icon, a big headline, one ribbon.
local function offer(key: string, title: string, icon: string, lines: { string }, price: number, look: any?)
	local L = look or {}
	offers[key] = K.offer(wins, "Offer" .. key, {
		title = title, icon = icon, lines = lines, price = price,
		sticker = L.sticker, headline = L.headline, badge = L.badge, badgeColor = L.badgeColor,
		color = L.color, board = L.board, kind = "money",
		onBuy = function()
			buyOffer(title)
			offers[key].Close()
		end,
	})
end
offer("Cash", "100K Cash", I("cash"), { "Buy anything in the shop!" }, 49,
	{ sticker = I("cash_ink"), headline = "+100,000 CASH", badge = "BEST VALUE", badgeColor = C.yellow, color = C.orange, board = C.red })
offer("Spins", "x5 Spins", I("wheel"), { "Spin the Lucky Wheel - win the JACKPOT!" }, 25,
	{ sticker = I("wheel_ink"), headline = "x5 SPINS", badge = "POPULAR", badgeColor = C.pink, color = C.violet, board = C.blue })
offer("Speed", "x2 Speed", I("sneaker"), { "Run twice as fast in every world!" }, 99,
	{ sticker = I("sneaker_ink"), headline = "x2 SPEED", badge = "FOREVER", badgeColor = C.red, color = C.blue, board = C.yellow })

----------------------------------------------------------------------
-- HUD: tiles on the left, floats on the right, money bottom-left
----------------------------------------------------------------------
local tiles = {}
local function tile(name: string, slot: number, icon: string, color: any, open: any, span: number?)
	local b, dot = K.tile(hud, name, { slot = slot, icon = icon, caption = name, color = color, span = span, onClick = function()
		open.Toggle()
	end })
	table.insert(tiles, b)
	return dot
end
tile("Shop", 1, I("basket_ink"), C.yellow, shop)
setPlayDot = tile("Rewards", 2, I("gift_ink"), C.green, play)
setDailyDot = tile("Daily", 3, I("calendar_ink"), C.violet, daily)
tile("Codes", 4, I("check_ink"), C.orange, codes)
tile("Lucky Wheel", 5, I("wheel_ink"), "rainbow", machines.Wheel, 2)
tile("Settings", 7, I("gear_ink"), C.red, settings) -- Claude 2026-12-08: grey gear on red, not on blue
tile("Gear Spin", 8, I("gear_ink"), C.orange, machines.GearSpin)
tile("Capsules", 9, I("orb_ink"), C.yellow, machines.Capsules) -- purple orb on yellow, not on pink
tile("Chest", 10, I("chest_ink"), C.violet, chest)
local floats = {
	-- Claude 2026-12-08 float v2: ink icon + a glow in the offer's own colour (the same colour as its popup board)
	K.float(hud, "Cash", { index = 1, icon = I("cash"), sticker = I("cash_ink"), color = C.red, caption = "100K Cash", badge = "49", onClick = function() offers.Cash.Open() end }),
	K.float(hud, "Spins", { index = 2, icon = I("wheel"), sticker = I("wheel_ink"), color = C.blue, caption = "x5 Spins", badge = "25", onClick = function() offers.Spins.Open() end }),
	K.float(hud, "Speed", { index = 3, icon = I("sneaker"), sticker = I("sneaker_ink"), color = C.yellow, caption = "x2 Speed", badge = "99", onClick = function() offers.Speed.Open() end }),
}
refreshDaily()
-- entrance: tiles and floats pop in one by one, then a welcome banner
K.popIn(tiles, 0.06)
K.popIn(floats, 0.08)
-- Claude 2026-12-08: handles for tests and the 99-style preview (_G.StudQuiet skips the banner)
;(_G :: any).StudDemo = { chest = chest, shop = shop, machines = machines, offers = offers, daily = daily, codes = codes, settings = settings, play = play, style = STYLE, name = styleName }
task.delay(0.6, function()
	if (_G :: any).StudQuiet then return end
	K.banner("WELCOME!", "Try every button: Shop, Rewards, Daily, Codes (STUD), Lucky Wheel", 3)
end)
