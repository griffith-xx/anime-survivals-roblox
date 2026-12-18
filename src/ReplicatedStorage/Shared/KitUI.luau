--!strict
-- KitUI (Claude 2026-12-08): a small UI kit for a NEW Roblox game. Every look comes from a SKIN (colours, fonts,
-- corners, borders, panel / button / title / close styles, motion, sounds, icons), so two games built with it do
-- not look alike: pick a preset in KitSkins, change any field, or write a new skin.
-- Put it in ReplicatedStorage.Shared.KitUI (ModuleScript) with KitSkins next to it. Client only.
--
--   local K = require(Shared.KitUI); K.use("Candy")          -- or K.use(mySkinTable) / K.use("Candy", { color = {...} })
--   local gui = K.screen("ShopUI", 10)
--   local win = K.window(gui, "Shop", "SHOP", 0.7, 1.3, { sub = "new items in 2:00" })
--   local list = K.list(win.Body)
--   K.row(list, { icon = id, name = "Egg", detail = "3 left", detailKind = "good",
--                 action = { text = "$50", kind = "money", onClick = fn } })
--   win.Open()
--
-- API: use · screen · make · label · text · panel · card · button · setKind · window · list · row · tabs · bar ·
--      offer · rewards · shop · codes · settings · wheel · slider · toggle · input · money · tile · float · pill ·
--      toast · banner · fmt · short · play · icon · studs · block · rainbow · vivid · ROBUX
-- FX:  fxLayer · centerOf · bob · spin · pulse · punch · shake · popIn · shine · burst · fly · confetti · flash · reward
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")

local Skins = require(script.Parent:WaitForChild("KitSkins")) :: any

local K = {}
K.ROBUX = utf8.char(0xE002) -- the Robux sign in Roblox fonts

local S: any = nil -- the skin in use

local function merge(base: any, over: any): any
	local out = {}
	for k, v in base do
		out[k] = v
	end
	if type(over) == "table" then
		for k, v in over do
			out[k] = if type(v) == "table" and type(out[k]) == "table" then merge(out[k], v) else v
		end
	end
	return out
end

-- K.use("Candy") / K.use("Candy", { color = { accent = Color3... } }) / K.use(fullSkinTable)
function K.use(skin: any, changes: any?)
	local base = if type(skin) == "string" then Skins[skin] else skin
	assert(type(base) == "table", "KitUI.use: unknown skin " .. tostring(skin))
	S = merge(merge(Skins.Base, base), changes or {})
	return S
end
function K.skin(): any
	return S
end
-- Claude 2026-12-08: the 99 ready styles (KitSkins.style); returns changes for K.use("Stud", ...), palette, name
K.style = Skins.style
K.styleCount = Skins.styleCount
K.themes = Skins.themes

local function tw(
	o: Instance,
	t: number,
	goal: { [string]: any },
	style: Enum.EasingStyle?,
	dir: Enum.EasingDirection?
): Tween
	local x =
		TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
	x:Play()
	return x
end
K.tween = tw

function K.make(class: string, props: { [string]: any }?, children: { Instance }?): any
	local inst = Instance.new(class)
	local parent = nil
	for k, v in props or {} do
		if k == "Parent" then
			parent = v
		else
			(inst :: any)[k] = v
		end
	end
	for _, c in children or {} do
		c.Parent = inst
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end
local make = K.make

local function corner(p: Instance, c: any)
	if c == nil then
		return
	end
	make("UICorner", {
		CornerRadius = if typeof(c) == "UDim" then c elseif c >= 1 then UDim.new(0, c) else UDim.new(c, 0),
		Parent = p,
	})
end
local function stroke(p: Instance, px: number, color: Color3, transp: number?, border: boolean?): UIStroke?
	if not px or px <= 0 then
		return nil
	end
	return make("UIStroke", {
		Thickness = px,
		Color = color,
		Transparency = transp or 0,
		LineJoinMode = Enum.LineJoinMode.Round,
		ApplyStrokeMode = if border then Enum.ApplyStrokeMode.Border else Enum.ApplyStrokeMode.Contextual,
		Parent = p,
	})
end
local function grad(p: Instance, a: Color3, b: Color3, rot: number?)
	make("UIGradient", { Color = ColorSequence.new(a, b), Rotation = rot or 90, Parent = p })
end
local function lighten(c: Color3, k: number): Color3
	return c:Lerp(Color3.new(1, 1, 1), k)
end
local function darken(c: Color3, k: number): Color3
	return c:Lerp(Color3.new(0, 0, 0), k)
end

-- a tiled pattern (S.texture.image, e.g. studs) laid over a coloured surface; does nothing if the skin has none
function K.studs(f: GuiObject, transparency: number?): ImageLabel?
	local T = S.texture
	if not T or not T.image or T.image == "" then
		return nil
	end
	local old = f:FindFirstChild("Studs")
	if old then
		old:Destroy()
	end
	local img = make("ImageLabel", {
		Name = "Studs",
		BackgroundTransparency = 1,
		Image = T.image,
		ScaleType = Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(T.tile, T.tile),
		ImageTransparency = transparency or T.transparency or 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = f.ZIndex,
		Parent = f,
	}) :: ImageLabel
	local c = f:FindFirstChildOfClass("UICorner")
	if c then
		c:Clone().Parent = img
	end
	return img
end
local function rainbow(p: Instance, rot: number?)
	make("UIGradient", {
		Name = "Rainbow",
		Rotation = rot or 35,
		Parent = p,
		Color = ColorSequence.new({
			-- Claude 2026-12-08: purer hues, the owner found the UI "จืด"
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 30, 40)),
			ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 140, 0)),
			ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 230, 0)),
			ColorSequenceKeypoint.new(0.6, Color3.fromRGB(40, 220, 40)),
			ColorSequenceKeypoint.new(0.8, Color3.fromRGB(20, 140, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(170, 40, 255)),
		}),
	})
end
K.rainbow = rainbow
-- push a colour toward a purer, brighter hue (HSV saturation x ks, value x kv)
local function vivid(c: Color3, ks: number, kv: number): Color3
	local h, s, v = c:ToHSV()
	return Color3.fromHSV(h, math.min(1, s * ks), math.clamp(v * kv, 0, 1))
end
K.vivid = vivid
-- a coloured block (tile, cell, header): colour or "rainbow", ink edge, studs on top
local function block(f: GuiObject, color: any, cornerPx: any, strokePx: number?)
	f.BorderSizePixel = 0
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.BackgroundTransparency = 0
	corner(f, cornerPx)
	local sp = strokePx or S.card.stroke
	local B = S.card.bevel
	local face: GuiObject = f
	if B and sp > 0 then
		-- Claude 2026-12-08 frame v2 (owner: "กรอบมันไม่สวยเลย"): a thick toy tile. f itself is the dark side of the
		-- tile, a "Face" child sits on top and leaves B.lip px of side showing at the bottom, a soft white rim lights
		-- the face's top edge. The ink outline stays on f, so code that recolours f's UIStroke still works.
		local base = if color == "rainbow" then Color3.fromRGB(90, 60, 160) else color
		grad(f, darken(vivid(base, 1.2, 1), 0.38), darken(vivid(base, 1.2, 1), 0.55))
		face = make("Frame", {
			Name = "Face",
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 1, -(B.lip or 5)),
			ZIndex = math.max(1, f.ZIndex - 1),
			Parent = f,
		}) :: Frame
		corner(face, cornerPx)
		local rim = make("Frame", {
			Name = "Rim",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, -5, 1, -5),
			ZIndex = face.ZIndex,
			Parent = face,
		})
		corner(rim, cornerPx)
		local rs = stroke(rim, 2, B.rimColor or Color3.new(1, 1, 1), B.rim or 0.4, true) -- rimColor: theme tint (Claude 2026-12-08)
		if rs then
			make("UIGradient", {
				Rotation = 90,
				Parent = rs,
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0),
					NumberSequenceKeypoint.new(0.45, 0.6),
					NumberSequenceKeypoint.new(1, 1),
				}),
			})
		end
	end
	if color == "rainbow" then
		rainbow(face)
	elseif S.card.vivid then
		-- Claude 2026-12-08: saturated gradient (no white wash) so blocks look as bright as the clip
		local V = S.card.vivid
		grad(face, vivid(color, V.top[1], V.top[2]), vivid(color, V.bottom[1], V.bottom[2]))
	else
		grad(face, lighten(color, 0.18), darken(color, 0.12))
	end
	stroke(f, sp, S.color.ink, 0, true)
	K.studs(face)
end
K.block = block

----------------------------------------------------------------------
-- sounds
----------------------------------------------------------------------
local sounds: { [string]: Sound } = {}
-- The Sound of a skin sound, made the first time it is asked for. "" = silent = nil.
local function soundOf(name: string): Sound?
	local id = S and S.sound and S.sound[name]
	if not id or id == "" then
		return nil
	end
	local s = sounds[name]
	if not s then
		s = make("Sound", { Name = "Kit_" .. name, SoundId = id, Parent = SoundService })
		sounds[name] = s
	end
	return s
end
function K.play(name: string, pitch: number?, volume: number?)
	local snd = soundOf(name)
	if not snd then
		return
	end
	snd.PlaybackSpeed = pitch or 1
	snd.Volume = volume or 0.5
	SoundService:PlayLocalSound(snd)
end
-- Loads every sound of the skin now, so the first hover or click does not wait for its download.
function K.preloadSounds()
	local list = {}
	for name in S.sound do
		local s = soundOf(name)
		if s then
			table.insert(list, s)
		end
	end
	task.spawn(function()
		ContentProvider:PreloadAsync(list)
	end)
end

----------------------------------------------------------------------
-- effects (Claude 2026-12-08): pop-ins, shine sweeps, bob, spin, pulse, punch, shake, bursts, fly-to, confetti,
-- the "you got it!" reward popup. Sprites come from S.texture.sparkle / glow / ring / raysLight (white PNGs from
-- scripts/make_textures.py, tinted here); "" = plain shapes instead, so it works before anything is uploaded.
----------------------------------------------------------------------
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
-- one top ScreenGui for things that fly over every screen
function K.fxLayer(): ScreenGui
	local pl = Players.LocalPlayer
	local pg = pl:WaitForChild("PlayerGui")
	local g = pg:FindFirstChild("KitFX") :: ScreenGui?
	if g then
		return g
	end
	return make("ScreenGui", {
		Name = "KitFX",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 60,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = pg,
	})
end
-- screen point of a GuiObject's centre, in KitFX coordinates
function K.centerOf(o: GuiObject): Vector2
	local p = o.AbsolutePosition + o.AbsoluteSize / 2
	local sg = o:FindFirstAncestorOfClass("ScreenGui")
	if sg and not sg.IgnoreGuiInset then
		p += GuiService:GetGuiInset()
	end
	return p
end
local function at(x: any): Vector2
	return if typeof(x) == "Vector2" then x else K.centerOf(x)
end
local function sprite(kind: string, size: number, color: Color3, parent: Instance): GuiObject
	local id = S.texture and S.texture[kind]
	if id and id ~= "" then
		return make("ImageLabel", {
			BackgroundTransparency = 1,
			Image = id,
			ImageColor3 = color,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(size, size),
			ZIndex = 60,
			Parent = parent,
		})
	end
	local f = make("Frame", {
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(size * 0.38, size * 0.38),
		Rotation = 45,
		ZIndex = 60,
		Parent = parent,
	}) :: Frame
	if kind == "ring" then
		f.BackgroundTransparency = 1
		f.Rotation = 0
		f.Size = UDim2.fromOffset(size, size)
		corner(f, UDim.new(0.5, 0))
		stroke(f, 4, color, 0)
	elseif kind == "glow" then
		corner(f, UDim.new(0.5, 0))
		f.BackgroundTransparency = 0.55
		f.Size = UDim2.fromOffset(size, size)
	end
	return f
end
local function fadeOut(o: GuiObject, t: number, delay: number?)
	task.delay(delay or 0, function()
		if not o.Parent then
			return
		end
		local d = math.max(0.05, t - (delay or 0))
		local goal: any = if o:IsA("ImageLabel") then { ImageTransparency = 1 } else { BackgroundTransparency = 1 }
		local x = tw(o, d, goal)
		for _, st in o:GetChildren() do
			if st:IsA("UIStroke") then
				tw(st, d, { Transparency = 1 })
			end
		end
		x.Completed:Once(function()
			o:Destroy()
		end)
	end)
end
local function scaleOf(o: GuiObject): UIScale
	return (o:FindFirstChildOfClass("UIScale") or make("UIScale", { Parent = o })) :: UIScale
end
-- one RenderStepped loop for every looping effect (bob, spin, pulse)
local loops: { any } = {}
local loopConn: RBXScriptConnection? = nil
local function addLoop(e: any)
	table.insert(loops, e)
	if loopConn then
		return
	end
	loopConn = RunService.RenderStepped:Connect(function(dt)
		local t = os.clock()
		for j = #loops, 1, -1 do
			local x = loops[j]
			if not x.o.Parent or x.stop then
				table.remove(loops, j)
			elseif x.kind == "bob" then
				x.o.Position = x.base + UDim2.fromOffset(0, math.sin(t * x.w + x.ph) * x.px)
			elseif x.kind == "spin" then
				x.o.Rotation = (x.o.Rotation + dt * x.speed) % 360
			elseif x.kind == "pulse" then
				x.sc.Scale = 1 + (math.sin(t * x.w) * 0.5 + 0.5) * x.amt
			end
		end
	end)
end
-- float up and down by px (period seconds)
function K.bob(o: GuiObject, px: number?, period: number?)
	addLoop({
		kind = "bob",
		o = o,
		base = o.Position,
		px = px or 4,
		w = 2 * math.pi / (period or 2),
		ph = math.random() * 6,
	})
end
-- turn forever (degrees per second)
function K.spin(o: GuiObject, speed: number?)
	addLoop({ kind = "spin", o = o, speed = speed or 25 })
end
-- breathe bigger by amt; returns stop()
function K.pulse(o: GuiObject, amt: number?, period: number?): () -> ()
	local e = { kind = "pulse", o = o, sc = scaleOf(o), amt = amt or 0.06, w = 2 * math.pi / (period or 1) }
	addLoop(e)
	return function()
		e.stop = true
		tw(e.sc, 0.15, { Scale = 1 })
	end
end
-- a quick squash-and-back (on click, on money in)
function K.punch(o: GuiObject, amount: number?)
	local sc = scaleOf(o)
	sc.Scale = amount or 1.15
	tw(sc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
end
-- shake sideways (wrong code, not enough money)
function K.shake(o: GuiObject, px: number?)
	if o:GetAttribute("KitShaking") then
		return
	end
	o:SetAttribute("KitShaking", true)
	local base = o.Position
	local a = px or 10
	task.spawn(function()
		for i = 1, 7 do
			o.Position = base + UDim2.fromOffset(a * (1 - (i - 1) / 7) * (if i % 2 == 0 then -1 else 1), 0)
			task.wait(0.03)
		end
		o.Position = base
		o:SetAttribute("KitShaking", nil)
	end)
	K.play("Error")
end
-- pop a list of objects in one after another (cells when a window opens)
function K.popIn(list: { GuiObject }, gap: number?, from: number?)
	for i, o in list do
		local sc = scaleOf(o)
		sc.Scale = from or 0
		task.delay((i - 1) * (gap or 0.045), function()
			tw(sc, 0.32, { Scale = 1 }, Enum.EasingStyle.Back)
		end)
	end
end
-- a light band that sweeps across o every `every` seconds (tiles, claim buttons)
function K.shine(o: GuiObject, every: number?, delay: number?): Frame
	local f = make("Frame", {
		Name = "Shine",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = o.ZIndex,
		Parent = o,
	}) :: Frame
	local c = o:FindFirstChildOfClass("UICorner")
	if c then
		c:Clone().Parent = f
	end
	local g = make("UIGradient", {
		Rotation = 20,
		Offset = Vector2.new(-1.3, 0),
		Parent = f,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.38, 1),
			NumberSequenceKeypoint.new(0.48, 0.55),
			NumberSequenceKeypoint.new(0.52, 0.55),
			NumberSequenceKeypoint.new(0.62, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}) :: UIGradient
	task.spawn(function()
		task.wait(delay or math.random() * 2)
		while f.Parent do
			g.Offset = Vector2.new(-1.3, 0)
			tw(g, 0.75, { Offset = Vector2.new(1.3, 0) }, Enum.EasingStyle.Sine)
			task.wait(every or 4)
		end
	end)
	return f
end
-- sparkles + a shock ring out of a point / GuiObject: { color, colors, count, size, spread, ring = false }
function K.burst(where: any, o: any?)
	local p = o or {}
	local g = K.fxLayer()
	local c0 = at(where)
	local base = p.size or 34
	local spread = p.spread or 130
	local cols = p.colors or { S.color.money, Color3.new(1, 1, 1), S.color.good, S.color.accent }
	if p.ring ~= false then
		local r = sprite("ring", base * 1.2, p.color or Color3.new(1, 1, 1), g)
		r.Position = UDim2.fromOffset(c0.X, c0.Y)
		tw(r, 0.45, { Size = UDim2.fromOffset(spread * 2.2, spread * 2.2) }, Enum.EasingStyle.Quart)
		fadeOut(r, 0.45, 0.1)
		local gl = sprite("glow", spread * 1.4, p.color or S.color.money, g)
		gl.Position = UDim2.fromOffset(c0.X, c0.Y)
		fadeOut(gl, 0.35)
	end
	local n = p.count or 12
	for i = 1, n do
		local s = sprite("sparkle", base * (0.6 + math.random() * 0.9), cols[(i - 1) % #cols + 1], g)
		s.Position = UDim2.fromOffset(c0.X, c0.Y)
		local a = i / n * math.pi * 2 + math.random() * 0.5
		local d = spread * (0.55 + math.random() * 0.6)
		local t = 0.45 + math.random() * 0.3
		tw(s, t, {
			Position = UDim2.fromOffset(c0.X + math.cos(a) * d, c0.Y + math.sin(a) * d),
			Rotation = math.random(-180, 180),
		}, Enum.EasingStyle.Quart)
		fadeOut(s, t, t * 0.4)
	end
	K.play("Burst")
end
-- icons pop out of `from` and fly in a curve into `to` (money counter, a tile); { count, size, onEach(i), onDone() }
function K.fly(image: string, from: any, to: any, o: any?)
	local p = o or {}
	local g = K.fxLayer()
	local a = at(from)
	local n = p.count or 8
	local size = p.size or 54
	local items = {}
	for i = 1, n do
		local ic = make("ImageLabel", {
			BackgroundTransparency = 1,
			Image = image,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(size, size),
			Position = UDim2.fromOffset(a.X, a.Y),
			ZIndex = 61,
			Parent = g,
		}) :: ImageLabel
		local sc = make("UIScale", { Scale = 0, Parent = ic })
		local ang = math.random() * math.pi * 2
		local s = a + Vector2.new(math.cos(ang), math.sin(ang)) * (40 + math.random() * 80)
		tw(sc, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
		tw(ic, 0.25, { Position = UDim2.fromOffset(s.X, s.Y) })
		items[i] = { ic = ic, s = s, start = 0.32 + (i - 1) * 0.05, dur = 0.5 + math.random() * 0.15 }
	end
	local t0 = os.clock()
	local left = n
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local now = os.clock() - t0
		local b = if typeof(to) == "Vector2" then to elseif to.Parent then K.centerOf(to) else a
		for i, it in items do
			if not it.done and now >= it.start then
				local k = math.clamp((now - it.start) / it.dur, 0, 1)
				local e = k * k
				local mid = (it.s + b) / 2 + Vector2.new(0, -math.max(80, (it.s - b).Magnitude * 0.3))
				local q = it.s * ((1 - e) ^ 2) + mid * (2 * (1 - e) * e) + b * (e * e)
				it.ic.Position = UDim2.fromOffset(q.X, q.Y)
				if k >= 1 then
					it.done = true
					it.ic:Destroy()
					left -= 1
					if typeof(to) ~= "Vector2" and to.Parent then
						K.punch(to, 1.12)
					end
					K.play("Coin", 1 + (n - left) * 0.04)
					if p.onEach then
						p.onEach(i)
					end
				end
			end
		end
		if left <= 0 then
			conn:Disconnect()
			if p.onDone then
				p.onDone()
			end
		end
	end)
end
-- paper bits rain from the top (big wins)
function K.confetti(n: number?)
	local g = K.fxLayer()
	local W = workspace.CurrentCamera.ViewportSize
	local cols = {
		Color3.fromRGB(255, 40, 70),
		Color3.fromRGB(255, 200, 0),
		Color3.fromRGB(40, 220, 40),
		Color3.fromRGB(20, 150, 255),
		Color3.fromRGB(170, 60, 255),
		Color3.fromRGB(255, 140, 0),
	}
	for _ = 1, n or 60 do
		local x = math.random() * W.X
		local f = make("Frame", {
			BackgroundColor3 = cols[math.random(#cols)],
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(math.random(8, 14), math.random(14, 22)),
			Position = UDim2.fromOffset(x, -30 - math.random() * 160),
			Rotation = math.random(0, 360),
			ZIndex = 59,
			Parent = g,
		}) :: Frame
		local t = 1.6 + math.random() * 1.3
		tw(f, t, {
			Position = UDim2.fromOffset(x + math.random(-140, 140), W.Y + 40),
			Rotation = f.Rotation + math.random(-540, 540),
		}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(t, function()
			f:Destroy()
		end)
	end
end
-- a white flash over the whole screen
function K.flash(color: Color3?, from: number?)
	local f = make("Frame", {
		BackgroundColor3 = color or Color3.new(1, 1, 1),
		BackgroundTransparency = from or 0.35,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 58,
		Parent = K.fxLayer(),
	}) :: Frame
	fadeOut(f, 0.35)
end
-- "YOU GOT IT!": the prize pops up big with turning light rays, sparkles and confetti; a tap (or `auto` s) sends
-- it flying into flyTo. { icon, text, sub, flyTo, flyIcon, count, auto, confetti = false, onEach(i), onDone() }
function K.reward(o: any)
	local g = K.fxLayer()
	local dim = make("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 55,
		Parent = g,
	}) :: TextButton
	tw(dim, 0.2, { BackgroundTransparency = 0.4 })
	local box = make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.44),
		Size = UDim2.fromScale(0.34, 0.34),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		ZIndex = 56,
		Parent = g,
	}) :: Frame
	local sc = make("UIScale", { Scale = 0, Parent = box }) :: UIScale
	local rays = S.texture and S.texture.raysLight
	if rays and rays ~= "" then
		local r = make("ImageLabel", {
			BackgroundTransparency = 1,
			Image = rays,
			ImageColor3 = S.color.money,
			ImageTransparency = 0.15,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(2.3, 2.3),
			ZIndex = 56,
			Parent = box,
		})
		K.spin(r, 30)
	end
	local glow = sprite("glow", 10, S.color.money, box)
	glow.Position = UDim2.fromScale(0.5, 0.5)
	glow.Size = UDim2.fromScale(1.7, 1.7)
	glow.ZIndex = 56
	local ic = K.icon(box, o.icon, UDim2.fromScale(1, 1))
	ic.ZIndex = 57
	K.bob(ic, 6, 1.6)
	local t = K.label(box, o.text or "", UDim2.fromScale(2.6, 0.3), "title", S.color.money)
	t.AnchorPoint = Vector2.new(0.5, 0)
	t.Position = UDim2.fromScale(0.5, 1.04)
	t.ZIndex = 58
	local s = K.label(box, o.sub or "Tap to collect!", UDim2.fromScale(2, 0.15), "head")
	s.AnchorPoint = Vector2.new(0.5, 0)
	s.Position = UDim2.fromScale(0.5, 1.36)
	s.ZIndex = 58
	K.pulse(s, 0.08, 0.9)
	tw(sc, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
	K.play("Reward")
	task.delay(0.12, function()
		K.burst(box, { spread = 240, count = 16, size = 44 })
		if o.confetti ~= false then
			K.confetti(55)
		end
	end)
	local done = false
	local function collect()
		if done then
			return
		end
		done = true
		local from = K.centerOf(ic)
		tw(sc, 0.22, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		tw(dim, 0.25, { BackgroundTransparency = 1 })
		task.delay(0.26, function()
			dim:Destroy()
			box:Destroy()
		end)
		if o.flyTo then
			K.fly(o.flyIcon or o.icon, from, o.flyTo, { count = o.count or 8, onEach = o.onEach, onDone = o.onDone })
		elseif o.onDone then
			o.onDone()
		end
	end
	local born = os.clock()
	dim.Activated:Connect(function()
		if os.clock() - born > 0.6 then -- the click that opened it must not also close it
			collect()
		end
	end)
	task.delay(o.auto or 2.6, collect)
	return collect
end

----------------------------------------------------------------------
-- text
----------------------------------------------------------------------
-- roles: "title", "head" (big in a panel), "body", "small" (dim), "price"
local function roleFont(role: string): Font
	return if role == "title" or role == "head" then S.font.title else S.font.body
end
function K.text(t: TextLabel | TextButton | TextBox, role: string?, color: Color3?)
	local r = role or "body"
	t.FontFace = roleFont(r)
	t.TextScaled = true
	t.RichText = true
	t.BackgroundTransparency = 1
	t.TextColor3 = color
		or (
			if r == "small"
				then S.color.textDim
				elseif r == "price" then S.color.money
				elseif r == "title" then S.color.title
				else S.color.text
		)
	local old = t:FindFirstChild("KitStroke")
	if old then
		old:Destroy()
	end
	local px = S.text.stroke[r] or S.text.stroke.body
	local st = stroke(t, px, S.color.textStroke, S.text.strokeTransparency)
	if st then
		st.Name = "KitStroke"
	end
	local oldG = t:FindFirstChild("KitTextGradient")
	if oldG then
		oldG:Destroy()
	end
	if S.text.gradient and (r == "title" or r == "head") then
		local g = make("UIGradient", {
			Name = "KitTextGradient",
			Rotation = 90,
			Color = ColorSequence.new(
				Color3.new(1, 1, 1),
				Color3.new(1, 1, 1):Lerp(Color3.fromRGB(150, 150, 150), S.text.gradient)
			),
			Parent = t,
		})
		_ = g
	end
	if not t:FindFirstChildOfClass("UITextSizeConstraint") then
		make(
			"UITextSizeConstraint",
			{ MaxTextSize = if r == "title" then 72 elseif r == "small" then 22 else 40, MinTextSize = 8, Parent = t }
		)
	end
end
function K.label(parent: Instance?, text: string, size: UDim2, role: string?, color: Color3?): TextLabel
	local l = make("TextLabel", { Text = text, Size = size, BackgroundTransparency = 1, Parent = parent }) :: TextLabel
	K.text(l, role, color)
	return l
end

----------------------------------------------------------------------
-- surfaces
----------------------------------------------------------------------
-- a window / HUD panel in the skin's panel style: "gradient", "flat", "glass", "paper"
function K.panel(f: GuiObject, cornerPx: number?)
	local P = S.panel
	f.BorderSizePixel = 0
	corner(f, cornerPx or P.corner)
	if P.style == "gradient" then
		f.BackgroundColor3 = Color3.new(1, 1, 1)
		f.BackgroundTransparency = P.transparency
		grad(f, S.color.panelTop, S.color.panel)
	elseif P.style == "glass" then
		f.BackgroundColor3 = S.color.panel
		f.BackgroundTransparency = P.transparency
		grad(f, Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 200), 90)
	else -- flat, paper
		f.BackgroundColor3 = S.color.panel
		f.BackgroundTransparency = P.transparency
	end
	stroke(f, P.stroke, if P.style == "glass" then S.color.accent else S.color.ink, P.strokeTransparency, true)
	if P.style == "paper" then
		local inner = make("Frame", {
			Name = "PaperEdge",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, -14, 1, -14),
			ZIndex = f.ZIndex,
			Parent = f,
		})
		corner(inner, math.max(0, (cornerPx or P.corner) - 5))
		stroke(inner, 1.5, S.color.ink, 0.45, true)
	end
end
-- a row / card inside a panel
function K.card(f: GuiObject, cornerPx: number?)
	f.BorderSizePixel = 0
	f.BackgroundColor3 = S.color.card
	f.BackgroundTransparency = S.card.transparency
	corner(f, cornerPx or S.card.corner)
	stroke(f, S.card.stroke, S.color.ink, S.card.strokeTransparency, true)
	if S.card.texture then
		f.BackgroundColor3 = Color3.new(1, 1, 1)
		grad(f, lighten(S.color.card, 0.15), darken(S.color.card, 0.1))
		K.studs(f)
	end
end

----------------------------------------------------------------------
-- buttons: TextButton (see-through) > [Lip] > Face > Label. Set btn.Text like a normal button.
----------------------------------------------------------------------
local KIND = {
	main = "accent",
	money = "good",
	premium = "premium",
	off = "disabled",
	danger = "bad",
	tabOn = "tabOn",
	tabOff = "tabOff",
	plain = "card",
}
local function kindColor(kind: string): Color3
	return S.color[KIND[kind] or kind] or S.color.accent
end
local function paintFace(b: GuiButton)
	local face = b:FindFirstChild("Face") :: Frame?
	if not face then
		return
	end
	local kind = (b:GetAttribute("Kind") :: string?) or "main"
	local c = kindColor(kind)
	local B = S.button
	local g = face:FindFirstChild("KitFaceGradient") :: UIGradient?
	local lbl = face:FindFirstChild("Label") :: TextLabel?
	if B.style == "outline" then
		face.BackgroundColor3 = c
		face.BackgroundTransparency = 0.82
		local st = face:FindFirstChild("KitFaceStroke") :: UIStroke?
		if st then
			st.Color = c
		end
		if lbl then
			lbl.TextColor3 = lighten(c, 0.35)
		end
	else
		face.BackgroundColor3 = Color3.new(1, 1, 1)
		face.BackgroundTransparency = 0
		if g then
			g.Color = if B.style == "flat"
				then ColorSequence.new(c, c)
				else ColorSequence.new(lighten(c, B.shine), darken(c, B.shade))
		end
		if lbl then
			lbl.TextColor3 = if kind == "off" then S.color.textDim else S.color.buttonText
		end
	end
	local lip = b:FindFirstChild("Lip") :: Frame?
	if lip then
		lip.BackgroundColor3 = darken(c, 0.45)
	end
end
function K.setKind(b: GuiButton, kind: string)
	b:SetAttribute("Kind", kind)
	paintFace(b)
end
-- kind: "main" | "money" | "premium" | "off" | "danger" | "tabOn" | "tabOff" | "plain"
function K.button(parent: Instance?, name: string, text: string, size: UDim2, kind: string?): TextButton
	local B = S.button
	local b = make("TextButton", {
		Name = name,
		Text = text,
		TextTransparency = 1,
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Size = size,
		Parent = parent,
	}) :: TextButton
	b:SetAttribute("Kind", kind or "main")
	local lipPx = if B.style == "chunky" then B.lip else 0
	if lipPx > 0 then
		local lip = make(
			"Frame",
			{ Name = "Lip", BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = b.ZIndex, Parent = b }
		)
		corner(lip, B.corner)
		stroke(lip, B.stroke, S.color.ink, 0, true)
	end
	local face = make("Frame", {
		Name = "Face",
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 1, -lipPx),
		ZIndex = b.ZIndex + 1,
		Parent = b,
	}) :: Frame
	corner(face, B.corner)
	make("UIGradient", { Name = "KitFaceGradient", Rotation = 90, Parent = face })
	local fs = stroke(
		face,
		if B.style == "outline" then math.max(2, B.stroke) else (if lipPx > 0 then 0 else B.stroke),
		if B.style == "pill" then S.color.buttonEdge else S.color.ink,
		0,
		true
	)
	if fs then
		fs.Name = "KitFaceStroke"
	end
	if B.texture then
		K.studs(face)
	end
	if B.style == "block" then -- a thin light line inside the dark edge
		local edge = make("Frame", {
			Name = "Edge",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, -2 * B.stroke, 1, -2 * B.stroke),
			ZIndex = face.ZIndex + 1,
			Parent = face,
		})
		corner(edge, B.corner)
		stroke(edge, 1.5, Color3.new(1, 1, 1), 0.45, true)
	end
	if B.style == "pill" or B.style == "chunky" then
		local gloss = make("Frame", {
			Name = "Gloss",
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.78,
			BorderSizePixel = 0,
			Position = UDim2.fromScale(0.06, 0.08),
			Size = UDim2.fromScale(0.88, 0.34),
			ZIndex = face.ZIndex + 1,
			Parent = face,
		})
		corner(gloss, B.corner)
	end
	local lbl = make("TextLabel", {
		Name = "Label",
		Text = text,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.86, 0.7),
		ZIndex = face.ZIndex + 2,
		Parent = face,
	}) :: TextLabel
	K.text(lbl, "body")
	lbl.FontFace = S.font.button
	b:GetPropertyChangedSignal("Text"):Connect(function()
		lbl.Text = b.Text
	end)
	paintFace(b)
	local scale = make("UIScale", { Name = "Feel", Parent = b }) :: UIScale
	local down = false
	local function rest()
		face.Position = UDim2.fromOffset(0, 0)
		tw(scale, 0.12, { Scale = 1 })
	end
	b.MouseEnter:Connect(function()
		if b:GetAttribute("Kind") ~= "off" then
			tw(scale, 0.12, { Scale = B.hover })
			K.play("Hover", nil, 0.3)
		end
	end)
	b.MouseLeave:Connect(function()
		down = false
		rest()
	end)
	b.MouseButton1Down:Connect(function()
		down = true
		if lipPx > 0 then
			face.Position = UDim2.fromOffset(0, lipPx)
		end
		tw(scale, 0.06, { Scale = B.press })
	end)
	b.MouseButton1Up:Connect(function()
		if down then
			down = false
			rest()
		end
	end)
	b.Activated:Connect(function()
		K.play("Click")
	end)
	return b
end

----------------------------------------------------------------------
-- windows: one open at a time, dim behind (click = close), close button, skin motion
----------------------------------------------------------------------
local openWin: any = nil
-- S.motion.blur px: blur the world while a window is open (one BlurEffect "KitBlur" in Lighting, made on the client)
local function blurTo(px: number)
	local Lighting = game:GetService("Lighting")
	local b = Lighting:FindFirstChild("KitBlur") :: BlurEffect?
	if not b then
		if px <= 0 then
			return
		end
		b = make("BlurEffect", { Name = "KitBlur", Size = 0, Parent = Lighting })
	end
	tw(b :: BlurEffect, S.motion.time, { Size = px })
end
-- The square X button of a window, in the skin's close style. The caller places and sizes it.
function K.closeButton(parent: Instance): TextButton
	local C = S.close
	local close = make("TextButton", {
		Name = "Close",
		Text = "",
		AutoButtonColor = false,
		ZIndex = 22,
		Parent = parent,
		BorderSizePixel = 0,
	}) :: TextButton
	make("UIAspectRatioConstraint", { AspectRatio = 1, Parent = close })
	if C.style == "text" then
		close.BackgroundTransparency = 1
	else
		close.BackgroundColor3 = Color3.new(1, 1, 1)
		local cc = C.color or S.color.bad -- Claude 2026-12-08: themes give a close colour that shows on their bar
		grad(close, lighten(cc, 0.2), darken(cc, 0.15))
		corner(close, if C.style == "round" then UDim.new(0.5, 0) else UDim.new(0.18, 0))
		stroke(close, C.edgePx or S.panel.stroke, C.edge or S.color.ink, 0, true)
	end
	local x = make("TextLabel", {
		Name = "X",
		Text = "X",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.62, 0.62),
		ZIndex = 23,
		Parent = close,
	}) :: TextLabel
	K.text(x, "head", if C.style == "text" then S.color.bad else S.color.buttonText)
	return close
end

-- height = part of the screen height, aspect = width / height; opts.sub = a line under the title
function K.window(gui: ScreenGui, name: string, title: string, height: number, aspect: number, opts: any?)
	local o = opts or {}
	local T = S.title
	local dim = make("TextButton", {
		Name = name .. "Dim",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = S.color.dim,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 2400, 1, 2400),
		Visible = false,
		ZIndex = 1,
		Parent = gui,
	}) :: TextButton
	local holder = make("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromScale(height * aspect, height),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 5,
		Parent = gui,
	}) :: Frame
	make("UIAspectRatioConstraint", { AspectRatio = aspect, DominantAxis = Enum.DominantAxis.Height, Parent = holder })
	local scale = make("UIScale", { Name = "Motion", Parent = holder }) :: UIScale
	if S.panel.shadow then
		local sh = make("Frame", {
			Name = "Shadow",
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.6,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(0, S.panel.shadow),
			Size = UDim2.fromScale(1, 1),
			ZIndex = 5,
			Parent = holder,
		})
		corner(sh, S.panel.corner)
	end
	local panel = make("Frame", { Name = "Panel", Size = UDim2.fromScale(1, 1), ZIndex = 6, Parent = holder }) :: Frame
	K.panel(panel)
	-- title: "edge" (sits on the top edge), "inside" (top-left inside), "ribbon" (a coloured band over the top)
	-- "bar": a full-width coloured header (opts.color or accent, studs), icon + title on the left, close on the right
	local isBar = T.place == "bar"
	local top = if T.place == "edge" then -0.075 elseif T.place == "ribbon" then -0.06 elseif isBar then 0 else 0.02
	local th = if T.place == "inside"
		then 0.1
		elseif isBar then (if T.barScreen then math.min(0.3, T.barScreen / height) else (T.barHeight or 0.15))
		else 0.13
	local titleBack: Frame? = nil
	if isBar then
		local bar =
			make("Frame", { Name = "Bar", Size = UDim2.fromScale(1, th), ZIndex = 19, Parent = holder }) :: Frame
		local bc = T.barColor or o.color or S.color.accent -- Claude 2026-12-08: a theme can give every window bar its own colour
		block(bar, bc, S.panel.corner, 0)
		make("Frame", { -- behind the bar: squares off its bottom corners
			Name = "BarFill",
			BorderSizePixel = 0,
			Position = UDim2.fromScale(0, th / 2),
			Size = UDim2.fromScale(1, th / 2),
			BackgroundColor3 = if bc == "rainbow" then S.color.accent else darken(bc, 0.1),
			ZIndex = 18,
			Parent = holder,
		})
		local line = make("Frame", {
			Name = "Line",
			BorderSizePixel = 0,
			BackgroundColor3 = S.color.ink,
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 0, 1, 0),
			Size = UDim2.new(1, 0, 0, math.max(2, S.panel.stroke - 1)),
			ZIndex = 20,
			Parent = bar,
		})
		_ = line
		titleBack = bar
	end
	if T.place == "ribbon" then
		titleBack = make("Frame", {
			Name = "Ribbon",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, top),
			Size = UDim2.fromScale(0.62, th),
			BorderSizePixel = 0,
			ZIndex = 20,
			Parent = holder,
		})
		local rb = titleBack :: Frame
		corner(rb, S.panel.corner)
		rb.BackgroundColor3 = Color3.new(1, 1, 1)
		grad(rb, lighten(S.color.accent, 0.15), darken(S.color.accent, 0.15))
		stroke(rb, S.panel.stroke, S.color.ink, 0, true)
	end
	local tl = make("TextLabel", {
		Name = "Title",
		Text = title,
		ZIndex = 21,
		Parent = holder,
		AnchorPoint = if T.place == "inside" then Vector2.new(0, 0) else Vector2.new(0.5, 0),
		Position = if T.place == "inside" then UDim2.fromScale(0.05, top) else UDim2.fromScale(0.5, top + 0.012),
		Size = if T.place == "inside" then UDim2.fromScale(0.7, th) else UDim2.fromScale(0.56, th - 0.024),
	}) :: TextLabel
	K.text(tl, "title", if T.place == "ribbon" or isBar then S.color.buttonText else nil)
	if T.place == "inside" then
		tl.TextXAlignment = Enum.TextXAlignment.Left
	end
	if isBar then
		local x0 = 0.03
		if o.icon then
			local ic = K.icon(holder, o.icon, UDim2.fromScale(th * 1.05, th * 1.05))
			ic.SizeConstraint = Enum.SizeConstraint.RelativeYY
			ic.AnchorPoint = Vector2.new(0, 0.5)
			ic.Position = UDim2.fromScale(0.015, th / 2)
			ic.ZIndex = 22
			x0 = 0.015 + th * 1.1 / aspect
		end
		tl.AnchorPoint = Vector2.new(0, 0.5)
		tl.Position = UDim2.fromScale(x0, th / 2)
		tl.Size = UDim2.fromScale(0.86 - x0, th * 0.62)
		tl.TextXAlignment = Enum.TextXAlignment.Left
	end
	local bodyTop = if T.place == "inside" then 0.14 elseif isBar then th + 0.035 else 0.09
	if o.sub then
		local subH = if isBar then math.min(0.14, 0.042 / height) else 0.055 -- bar windows: same text size on short and tall windows
		local sub = K.label(
			holder,
			o.sub,
			UDim2.fromScale(if isBar then 0.92 else 0.8, subH),
			if isBar then "head" else "small"
		)
		sub.Name = "Sub"
		sub.AnchorPoint = Vector2.new(if T.place == "inside" then 0 else 0.5, 0)
		sub.Position = if T.place == "inside"
			then UDim2.fromScale(0.05, bodyTop - 0.01)
			else UDim2.fromScale(0.5, bodyTop)
		sub.ZIndex = 21
		if T.place == "inside" then
			sub.TextXAlignment = Enum.TextXAlignment.Left
		end
		bodyTop += subH + 0.01
	end
	-- close button
	local C = S.close
	local cs = 0.1
	local close = K.closeButton(holder)
	close.AnchorPoint = Vector2.new(0.5, 0.5)
	close.Position = if C.place == "corner" then UDim2.fromScale(0.985, 0.0) else UDim2.fromScale(0.93, 0.07)
	close.Size = UDim2.fromScale(cs, cs)
	if C.place == "bar" then
		close.AnchorPoint = Vector2.new(1, 0.5)
		close.Position = UDim2.new(1, -6, th / 2, 0)
		close.SizeConstraint = Enum.SizeConstraint.RelativeYY
		close.Size = UDim2.fromScale(th * 0.74, th * 0.74)
	end
	local body = make("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.04, bodyTop),
		Size = UDim2.fromScale(0.92, 0.96 - bodyTop),
		ZIndex = 10,
		Parent = holder,
	}) :: Frame

	local win: any =
		{ Panel = holder, Body = body, Title = tl, CloseButton = close, HeadIcon = holder:FindFirstChild("Icon") }
	local closed = Instance.new("BindableEvent")
	win.OnClose = closed.Event
	local isOpen = false
	local M = S.motion
	function win.IsOpen(): boolean
		return isOpen
	end
	function win.Open()
		if isOpen then
			return
		end
		if openWin and openWin ~= win then
			openWin.Close()
		end
		openWin = win
		isOpen = true
		dim.Visible = true
		holder.Visible = true
		tw(dim, M.time, { BackgroundTransparency = S.color.dimTransparency })
		if M.blur then
			blurTo(M.blur)
		end
		local home = UDim2.fromScale(0.5, 0.52)
		if M.open == "drop" then
			holder.Position = UDim2.fromScale(0.5, -0.4)
			scale.Scale = 1
			tw(holder, M.time * 1.6, { Position = home }, Enum.EasingStyle.Back)
		elseif M.open == "slide" then
			holder.Position = UDim2.fromScale(0.5, 0.75)
			scale.Scale = 1
			tw(holder, M.time * 1.2, { Position = home }, Enum.EasingStyle.Quint)
		elseif M.open == "fade" then
			holder.Position = home
			scale.Scale = 0.94
			tw(scale, M.time, { Scale = 1 }, Enum.EasingStyle.Sine)
		else -- pop
			holder.Position = home
			scale.Scale = 0.55
			tw(scale, M.time * 1.3, { Scale = 1 }, Enum.EasingStyle.Back)
		end
		-- Claude 2026-12-08: the close button spins in, the header icon hops, the window's cells pop in one by one
		close.Rotation = -120
		tw(close, M.time * 2.2, { Rotation = 0 }, Enum.EasingStyle.Back)
		if win.HeadIcon then
			task.delay(M.time, function()
				K.punch(win.HeadIcon, 1.3)
			end)
		end
		if win.Stagger then
			K.popIn(win.Stagger, 0.04, 0.2)
		end
		K.play("Open")
	end
	function win.Close()
		if not isOpen then
			return
		end
		isOpen = false
		if openWin == win then
			openWin = nil
		end
		tw(dim, M.time * 0.8, { BackgroundTransparency = 1 })
		if M.blur and not openWin then
			blurTo(0)
		end
		local t = if M.open == "drop"
			then tw(
				holder,
				M.time,
				{ Position = UDim2.fromScale(0.5, 1.4) },
				Enum.EasingStyle.Back,
				Enum.EasingDirection.In
			)
			elseif M.open == "slide" then tw(
				holder,
				M.time,
				{ Position = UDim2.fromScale(0.5, 0.8) },
				Enum.EasingStyle.Quint,
				Enum.EasingDirection.In
			)
			else tw(scale, M.time * 0.8, { Scale = 0.6 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		t.Completed:Once(function()
			if not isOpen then
				holder.Visible = false
				dim.Visible = false
			end
		end)
		closed:Fire()
	end
	function win.Toggle()
		if isOpen then
			win.Close()
		else
			win.Open()
		end
	end
	close.Activated:Connect(function()
		K.play("Click")
		win.Close()
	end)
	dim.Activated:Connect(win.Close)
	return win
end

----------------------------------------------------------------------
-- lists, rows, tabs, bars
----------------------------------------------------------------------
-- a scrolling list filling `parent` (from y = top to the bottom, scale)
function K.list(parent: Instance, top: number?, gap: number?): ScrollingFrame
	local sf = make("ScrollingFrame", {
		Name = "List",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(0, top or 0),
		Size = UDim2.fromScale(1, 1 - (top or 0)),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = S.color.accent,
		ZIndex = 11,
		Parent = parent,
	}) :: ScrollingFrame
	make("UIListLayout", {
		Padding = UDim.new(0, gap or 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Parent = sf,
	})
	make(
		"UIPadding",
		{ PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingRight = UDim.new(0, 10), Parent = sf }
	)
	return sf
end
-- one row: { icon, name, detail, detailKind = "good"|"bad"|"info"|"money", action = { text, kind, onClick }, height }
function K.row(list: Instance, r: any): (Frame, TextButton?)
	local row = make(
		"Frame",
		{ Name = r.id or r.name or "Row", Size = UDim2.new(1, -4, 0, r.height or 74), ZIndex = 12, Parent = list }
	) :: Frame
	K.card(row)
	local x = 0.03
	if r.icon then
		-- Width as a part of the row, so a tall or narrow row cannot push the icon under the name (the image keeps its
		-- shape, ScaleType Fit).
		local ic = K.icon(row, r.icon, UDim2.fromScale(0.13, 0.82))
		ic.AnchorPoint = Vector2.new(0, 0.5)
		ic.Position = UDim2.fromScale(0.02, 0.5)
		ic.ZIndex = 13
		x = 0.16
	end
	local nameL = K.label(row, r.name or "", UDim2.fromScale(0.5, 0.44), "head")
	nameL.Name = "Name"
	nameL.Position = UDim2.fromScale(x, 0.1)
	nameL.TextXAlignment = Enum.TextXAlignment.Left
	nameL.ZIndex = 13
	if r.detail then
		local c = if r.detailKind == "good"
			then S.color.good
			elseif r.detailKind == "bad" then S.color.bad
			elseif r.detailKind == "money" then S.color.money
			else S.color.textDim
		local d = K.label(row, r.detail, UDim2.fromScale(0.5, 0.32), "small", c)
		d.Name = "Detail"
		d.Position = UDim2.fromScale(x, 0.58)
		d.TextXAlignment = Enum.TextXAlignment.Left
		d.ZIndex = 13
	end
	local btn: TextButton? = nil
	if r.action then
		local a = r.action
		btn = K.button(row, "Action", a.text, UDim2.fromScale(0.27, 0.72), a.kind or "money")
		local b = btn :: TextButton
		b.AnchorPoint = Vector2.new(1, 0.5)
		b.Position = UDim2.fromScale(0.97, 0.5)
		b.ZIndex = 14
		for _, d in b:GetDescendants() do
			if d:IsA("GuiObject") then
				d.ZIndex += 14
			end
		end
		if a.onClick then
			b.Activated:Connect(function()
				if b:GetAttribute("Kind") ~= "off" then
					a.onClick(b)
				end
			end)
		end
	end
	return row, btn
end
-- a row of tabs; onPick(index, name). Returns select(index)
function K.tabs(parent: Instance, names: { string }, onPick: (number, string) -> (), height: number?): (number) -> ()
	local bar = make("Frame", {
		Name = "Tabs",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, height or 0.1),
		ZIndex = 12,
		Parent = parent,
	}) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0.015, 0),
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Parent = bar,
	})
	local btns = {}
	local function select(i: number)
		for j, b in btns do
			K.setKind(b, if j == i then "tabOn" else "tabOff")
		end
		onPick(i, names[i])
	end
	for i, n in names do
		local b = K.button(bar, "Tab" .. i, n, UDim2.fromScale(math.min(0.24, 0.95 / #names), 1), "tabOff")
		b.LayoutOrder = i
		b.Activated:Connect(function()
			select(i)
		end)
		btns[i] = b
	end
	return select
end
-- a progress bar; returns set(fraction, text?)
function K.bar(parent: Instance, size: UDim2, kind: string?): (number, string?) -> ()
	local track = make("Frame", {
		Name = "Bar",
		Size = size,
		BackgroundColor3 = S.color.track,
		BorderSizePixel = 0,
		ZIndex = 12,
		Parent = parent,
	}) :: Frame
	corner(track, UDim.new(0.5, 0))
	stroke(track, S.card.stroke, S.color.ink, 0, true)
	local fill = make("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 13,
		Parent = track,
	}) :: Frame
	corner(fill, UDim.new(0.5, 0))
	local c = kindColor(kind or "money")
	grad(fill, lighten(c, 0.3), c)
	local t = K.label(track, "", UDim2.fromScale(0.9, 0.8), "body")
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, 0.5)
	t.ZIndex = 14
	return function(f: number, text: string?)
		tw(fill, 0.25, { Size = UDim2.fromScale(math.clamp(f, 0, 1), 1) })
		t.Text = text or ""
	end
end

----------------------------------------------------------------------
-- ready screens
----------------------------------------------------------------------
-- an offer popup: { title, icon, lines = { "..." }, price, premium = true, buyText, onBuy }
-- Claude 2026-12-08 offer v2 (owner: "3หน้านี้โคตรกาก" - red bar + empty dark panel + small icon + tiny text + flat
-- button): a bright stud board fills the whole body, a BIG ink-outlined icon on a pale burst + slow light rays, a bold
-- outlined headline, ONE value ribbon, a big chunky price button with a shine. New options (all optional):
--   color (header bar colour), board (body colour: pick the OPPOSITE of the icon - green cash on red, blue shoe on
--   yellow, rainbow wheel on blue), sticker (ink icon, scripts/make_stickers.py --white 0 --ink 0.035), headline
--   (default lines[1]; the other lines join into one sub line), badge ("BEST VALUE"; nil = none), badgeColor,
--   kind (button kind, default "premium"), burst (image; default S.texture.burst or machines.big.burst), barIcon.
-- win.Buy = the price button, win.Hero = the icon.
function K.offer(gui: ScreenGui, name: string, o: any)
	local win = K.window(
		gui,
		name,
		o.title or "OFFER",
		o.height or 0.64,
		o.aspect or 1.02,
		{ sub = o.sub, icon = o.barIcon, color = o.color }
	)
	local b = win.Body :: Frame
	local bodyT, bodyH = b.Position.Y.Scale, b.Size.Y.Scale
	-- the board: a studded toy tile over the whole body, no dark panel left showing (like the machines' board)
	local board = make("Frame", {
		Name = "Board",
		Position = UDim2.fromScale(0.012, bodyT - 0.012),
		Size = UDim2.fromScale(0.976, bodyH + 0.03),
		ClipsDescendants = true,
		ZIndex = 7,
		Parent = win.Panel,
	}) :: Frame
	block(board, o.board or S.color.card, S.card.corner, 0)
	local heroY = 0.275 -- centre of the hero icon (part of the body height)
	local hy = (bodyT + heroY * bodyH - board.Position.Y.Scale) / board.Size.Y.Scale -- the same point on the board
	local T = S.texture or {}
	if T.raysLight and T.raysLight ~= "" then -- slow white light rays, clipped by the board
		local r = make("ImageLabel", {
			Name = "Rays",
			BackgroundTransparency = 1,
			Image = T.raysLight,
			ImageTransparency = 0.45,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, hy),
			Size = UDim2.fromScale(1.45, 1.45),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			ZIndex = 8,
			Parent = board,
		})
		K.spin(r, 10)
	end
	local burstId = o.burst or T.burst or (T.machines and T.machines.big and T.machines.big.burst)
	if burstId and burstId ~= "" then -- the pale light burst right behind the icon
		local bu = make("ImageLabel", {
			Name = "Burst",
			BackgroundTransparency = 1,
			Image = burstId,
			ImageTransparency = 0.05,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, hy),
			Size = UDim2.fromScale(0.78, 0.78),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			ZIndex = 9,
			Parent = board,
		})
		K.pulse(bu, 0.05, 2.6)
	end
	-- the hero: a big ink icon that bobs and rocks a little
	local hero = make("Frame", {
		Name = "Hero",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, heroY),
		Size = UDim2.fromScale(0.55, 0.55),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		ZIndex = 11,
		Parent = b,
	}) :: Frame
	-- (a grey shadow pill under the icon was tried: it read as a stray grey bar on the bright board, removed)
	local ic = K.icon(hero, o.sticker or o.icon or "", UDim2.fromScale(1, 1))
	ic.AnchorPoint = Vector2.new(0.5, 0.5)
	ic.Position = UDim2.fromScale(0.5, 0.46)
	ic.ZIndex = 12
	K.bob(ic, 5, 2.2)
	task.spawn(function() -- a slow rock
		local ph = math.random() * 6
		while ic.Parent do
			ic.Rotation = math.sin(os.clock() * 1.3 + ph) * 4
			task.wait()
		end
	end)
	-- headline + one sub line
	local lines = o.lines or {}
	local head = o.headline or lines[1] or ""
	local rest = {}
	for i, line in lines do
		if o.headline or i > 1 then
			table.insert(rest, line)
		end
	end
	local hl = K.label(b, head, UDim2.fromScale(0.96, 0.165), "title", Color3.new(1, 1, 1))
	hl.Name = "Headline"
	hl.AnchorPoint = Vector2.new(0.5, 0)
	hl.Position = UDim2.fromScale(0.5, 0.525)
	hl.ZIndex = 13
	local hs = hl:FindFirstChild("KitStroke") :: UIStroke?
	if hs then
		hs.Thickness = 4.5
	end
	local hc = hl:FindFirstChildOfClass("UITextSizeConstraint")
	if hc then
		hc.MaxTextSize = 100
	end
	make(
		"UIGradient",
		{ Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(255, 236, 150)), Parent = hl }
	)
	if #rest > 0 then
		local sl = K.label(b, table.concat(rest, "  "), UDim2.fromScale(0.9, 0.068), "head", Color3.new(1, 1, 1))
		sl.Name = "Sub"
		sl.AnchorPoint = Vector2.new(0.5, 0)
		sl.Position = UDim2.fromScale(0.5, 0.695)
		sl.ZIndex = 13
		local ss = sl:FindFirstChild("KitStroke") :: UIStroke?
		if ss then
			ss.Thickness = 3
		end
	end
	-- one value ribbon, tilted on the board's top-left corner
	local badge: Frame? = nil
	if o.badge then
		local bg = make("Frame", {
			Name = "Badge",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.19, 0.075),
			Size = UDim2.fromScale(0.36, 0.11),
			Rotation = -8,
			ZIndex = 14,
			Parent = b,
		}) :: Frame
		block(bg, o.badgeColor or S.color.bad, S.card.corner, 3)
		local bl = K.label(bg, o.badge, UDim2.fromScale(0.88, 0.62), "head", Color3.new(1, 1, 1))
		bl.AnchorPoint = Vector2.new(0.5, 0.5)
		bl.Position = UDim2.fromScale(0.5, 0.44)
		bl.ZIndex = 16
		local face = bg:FindFirstChild("Face") :: GuiObject?
		if face then
			K.shine(face, 3, 0.8)
		end
		badge = bg
	end
	-- the price button: big chunky block with a dark lip under it, the Robux sign + price filling it, a shine sweep
	local holder = make("Frame", {
		Name = "BuyHolder",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0.99, -6),
		Size = UDim2.fromScale(0.62, 0.18),
		ZIndex = 13,
		Parent = b,
	}) :: Frame
	local kind = o.kind or (if o.premium ~= false then "premium" else "money")
	local lip = make("Frame", {
		Name = "Lip",
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 6),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = darken(kindColor(kind), 0.45),
		ZIndex = 1,
		Parent = holder,
	})
	corner(lip, S.button.corner)
	stroke(lip, 3, S.color.ink, 0, true)
	local buy = K.button(
		holder,
		"Buy",
		o.buyText or ((if o.premium ~= false then K.ROBUX .. " " else "") .. tostring(o.price or "")),
		UDim2.fromScale(1, 1),
		kind
	)
	buy.ZIndex = 3
	local bface = buy:FindFirstChild("Face") :: GuiObject?
	if bface then
		K.shine(bface, 2.6)
	end
	local blbl = buy:FindFirstChild("Label", true) :: TextLabel?
	if blbl then
		blbl.Size = UDim2.fromScale(0.82, 0.64)
		local c = blbl:FindFirstChildOfClass("UITextSizeConstraint")
		if c then
			c.MaxTextSize = 140
		end
		local st = blbl:FindFirstChild("KitStroke") :: UIStroke?
		if st then
			st.Thickness = 3
		end
	end
	K.pulse(holder, 0.035, 1.3)
	if o.onBuy then
		buy.Activated:Connect(function()
			o.onBuy(buy)
		end)
	end
	win.Buy = buy
	win.Hero = ic
	win.Stagger = if badge then { hero, badge } else { hero }
	return win
end
-- reward grid: { title, sub, icon, color (header), items = { { icon, text, top?, color? (Color3 or "rainbow") } },
--   bigLast (last item = a tall cell on the right), dayWord, words = { got, today, later },
--   claimText (false = no claim button, pick a cell's tag instead), onClaim(btn), onPick(i, tag) }
-- win.mark(i, "got" | "today" | "later") · win.top(i, text) (e.g. a countdown on the next cell)
function K.rewards(gui: ScreenGui, name: string, o: any)
	local win = K.window(
		gui,
		name,
		o.title or "DAILY",
		o.height or 0.66,
		o.aspect or 1.5,
		{ sub = o.sub, icon = o.icon, color = o.color }
	)
	local W = o.words or { got = "CLAIMED", today = "CLAIM!", later = "LOCKED!" }
	local items = o.items or {}
	local n = #items
	local big = o.bigLast and n > 1
	local hasClaim = o.claimText ~= nil and o.claimText ~= false -- Claude 2026-12-08: off by default, the cell tags claim
	local gridH = if hasClaim then 0.8 else 1
	local grid = make("Frame", {
		Name = "Grid",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(if big then 0.755 else 1, gridH),
		ZIndex = 11,
		Parent = win.Body,
	}) :: Frame
	local m = if big then n - 1 else n
	local cols = if m <= 4 then m elseif m <= 8 then math.ceil(m / 2) else 5
	local rows = math.ceil(m / cols)
	make("UIGridLayout", {
		CellSize = UDim2.fromScale(0.97 / cols - 0.02, 1 / rows - 0.03),
		CellPadding = UDim2.fromScale(0.02, 0.03),
		HorizontalAlignment = Enum.HorizontalAlignment.Left,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = grid,
	})
	local cells, tags = {}, {}
	local function makeCell(i: number, it: any, parent: Instance, isBig: boolean): TextButton
		local cell = make(
			"TextButton",
			{ Name = "Day" .. i, Text = "", AutoButtonColor = false, LayoutOrder = i, ZIndex = 12, Parent = parent }
		) :: TextButton
		block(cell, it.color or S.color.card, S.card.corner, S.card.stroke)
		local top = K.label(
			cell,
			it.top or ((o.dayWord or "Day") .. " " .. i),
			UDim2.fromScale(0.92, if isBig then 0.12 else 0.19),
			"head",
			S.color.buttonText
		)
		top.Name = "Top"
		top.AnchorPoint = Vector2.new(0.5, 0)
		top.Position = UDim2.fromScale(0.5, 0.03)
		top.ZIndex = 13
		if it.icon then
			-- Claude 2026-12-08: small icons 0.414 at 0.46 so they clear the "Day N" label
			local ic =
				K.icon(cell, it.icon, UDim2.fromScale(if isBig then 0.78 else 0.414, if isBig then 0.78 else 0.414))
			ic.AnchorPoint = Vector2.new(0.5, 0.5)
			ic.Position = UDim2.fromScale(0.5, if isBig then 0.4 else 0.46)
			ic.SizeConstraint = Enum.SizeConstraint.RelativeXX
			ic.ZIndex = 13
		end
		local t = K.label(
			cell,
			it.text or "",
			UDim2.fromScale(0.94, if isBig then 0.13 else 0.15),
			"head",
			S.color.buttonText
		)
		t.Name = "Text"
		t.AnchorPoint = Vector2.new(0.5, 0.5)
		t.Position = UDim2.fromScale(0.5, if isBig then 0.66 else 0.655)
		t.ZIndex = 14
		local tag = K.button(cell, "Tag", W.later, UDim2.fromScale(0.86, if isBig then 0.13 else 0.2), "off")
		tag.AnchorPoint = Vector2.new(0.5, 1)
		tag.Position = UDim2.fromScale(0.5, 0.96)
		for _, d in tag:GetDescendants() do
			if d:IsA("GuiObject") then
				d.ZIndex += 14
			end
		end
		tag.ZIndex += 14
		tag.Activated:Connect(function()
			if o.onPick then
				o.onPick(i, tag)
			end
		end)
		tags[i] = tag
		return cell
	end
	for i, it in items do
		if big and i == n then
			local holder = make("Frame", {
				Name = "Big",
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.fromScale(1, 0),
				Size = UDim2.fromScale(0.235, gridH - 0.03),
				ZIndex = 11,
				Parent = win.Body,
			})
			local cell = makeCell(i, it, holder, true)
			cell.Size = UDim2.fromScale(1, 1)
			cells[i] = cell
		else
			cells[i] = makeCell(i, it, grid, false)
		end
	end
	local pulses: { [number]: () -> () } = {}
	local claim: TextButton? = nil
	if hasClaim then
		local c = K.button(win.Body, "Claim", o.claimText or "CLAIM", UDim2.fromScale(0.36, 0.16), "money")
		c.AnchorPoint = Vector2.new(0.5, 1)
		c.Position = UDim2.fromScale(0.5, 1)
		if o.onClaim then
			c.Activated:Connect(function()
				o.onClaim(c)
			end)
		end
		claim = c
	end
	function win.mark(i: number, state: string)
		local cell, tag = cells[i], tags[i]
		if not cell then
			return
		end
		tag.Text = if state == "got" then W.got elseif state == "today" then W.today else W.later
		K.setKind(tag, if state == "got" then "money" elseif state == "today" then "main" else "off")
		local st = cell:FindFirstChildOfClass("UIStroke")
		if st then
			-- Claude 2026-12-08 frame v2: no flat thick yellow border any more; the claimable cell gets a gold-white
			-- light running round its outline
			local oldSh = st:FindFirstChild("Shimmer")
			if oldSh then
				oldSh:Destroy()
			end
			st.Color = if state == "today" then Color3.new(1, 1, 1) else S.color.ink
			st.Thickness = if state == "today" then S.card.stroke + 1 else S.card.stroke
			if state == "today" then
				local g = make("UIGradient", {
					Name = "Shimmer",
					Parent = st,
					Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, S.color.money),
						ColorSequenceKeypoint.new(0.2, Color3.new(1, 1, 1)),
						ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 150, 0)),
						ColorSequenceKeypoint.new(0.6, S.color.money),
						ColorSequenceKeypoint.new(0.8, Color3.new(1, 1, 1)),
						ColorSequenceKeypoint.new(1, S.color.money),
					}),
				}) :: UIGradient
				task.spawn(function()
					while g.Parent do
						g.Rotation = (g.Rotation + 3) % 360
						RunService.Heartbeat:Wait()
					end
				end)
			end
		end
		-- Claude 2026-12-08: the claimable cell gets turning light rays behind its icon and a breathing tag
		local old = cell:FindFirstChild("TodayRays")
		if old then
			old:Destroy()
		end
		if pulses[i] then
			pulses[i]()
			pulses[i] = nil
		end
		if state == "today" then
			local ic = cell:FindFirstChild("Icon") :: ImageLabel?
			local rl = S.texture and S.texture.raysLight
			if ic and rl and rl ~= "" then
				local r = make("ImageLabel", {
					Name = "TodayRays",
					BackgroundTransparency = 1,
					Image = rl,
					ImageColor3 = S.color.money,
					ImageTransparency = 0.25,
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = ic.Position,
					Size = UDim2.fromScale(ic.Size.X.Scale * 1.9, ic.Size.X.Scale * 1.9),
					SizeConstraint = Enum.SizeConstraint.RelativeXX,
					ZIndex = 12,
					Parent = cell,
				})
				K.spin(r, 40)
			end
			pulses[i] = K.pulse(tag, 0.08, 0.9)
		end
	end
	function win.top(i: number, text: string)
		local cell = cells[i]
		local l = cell and cell:FindFirstChild("Top") :: TextLabel?
		if l then
			l.Text = text
		end
	end
	win.Claim = claim
	win.Cells = cells
	win.Tags = tags
	win.Stagger = cells
	return win
end

-- a settings row with a slider: { name, color, value 0..1, onChange(v) } -> set(v)
function K.slider(parent: Instance, o: any): (number) -> ()
	local row = make(
		"Frame",
		{ Name = o.name or "Slider", Size = UDim2.new(1, -4, 0, o.height or 64), ZIndex = 12, Parent = parent }
	) :: Frame
	block(row, o.color or S.color.card, S.card.corner, S.card.stroke)
	local nameL = K.label(row, o.name or "", UDim2.fromScale(0.34, 0.6), "head", S.color.buttonText)
	nameL.AnchorPoint = Vector2.new(0, 0.5)
	nameL.Position = UDim2.fromScale(0.04, 0.5)
	nameL.TextXAlignment = Enum.TextXAlignment.Left
	nameL.ZIndex = 13
	local track = make("TextButton", {
		Name = "Track",
		Text = "",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(0.94, 0.5),
		Size = UDim2.fromScale(0.52, 0.22),
		BackgroundColor3 = darken(if typeof(o.color) == "Color3" then o.color else S.color.card, 0.45),
		BorderSizePixel = 0,
		ZIndex = 13,
		Parent = row,
	}) :: TextButton
	corner(track, UDim.new(0.5, 0))
	stroke(track, 2, S.color.ink, 0.2, true)
	local knob = make("Frame", {
		Name = "Knob",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromScale(2.2, 2.2),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 15,
		Parent = track,
	}) :: Frame
	corner(knob, UDim.new(0.5, 0))
	grad(knob, lighten(S.color.knob or S.color.accent, 0.3), S.color.knob or S.color.accent)
	stroke(knob, 3, S.color.ink, 0, true)
	local value = 0
	local function set(v: number, fire: boolean?)
		value = math.clamp(v, 0, 1)
		knob.Position = UDim2.fromScale(value, 0.5)
		if fire and o.onChange then
			o.onChange(value)
		end
	end
	local UIS = game:GetService("UserInputService")
	local dragging = false
	local function follow(x: number)
		set((x - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), true)
	end
	track.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			dragging = true
			follow(input.Position.X)
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if
			dragging
			and (
				input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch
			)
		then
			follow(input.Position.X)
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			dragging = false
		end
	end)
	set(o.value or 0.5)
	return function(v: number)
		set(v)
	end
end

-- a text box in the skin (codes, names): returns the TextBox
function K.input(parent: Instance, placeholder: string, size: UDim2): TextBox
	local box = make("TextBox", {
		Name = "Input",
		Text = "",
		PlaceholderText = placeholder,
		ClearTextOnFocus = false,
		Size = size,
		BackgroundColor3 = S.color.inputBack or darken(S.color.panel, 0.35),
		BorderSizePixel = 0,
		ZIndex = 13,
		Parent = parent,
	}) :: TextBox
	K.text(box, "head", S.color.buttonText)
	box.BackgroundTransparency = 0
	box.PlaceholderColor3 = S.color.textDim
	box.TextXAlignment = Enum.TextXAlignment.Left
	corner(box, S.card.corner)
	stroke(box, S.card.stroke, S.color.ink, 0, true)
	make("UIPadding", {
		PaddingLeft = UDim.new(0.04, 0),
		PaddingTop = UDim.new(0.18, 0),
		PaddingBottom = UDim.new(0.18, 0),
		Parent = box,
	})
	return box
end

-- an ON/OFF switch row: { name, color, value = true/false, onChange(on) } -> set(on)
function K.toggle(parent: Instance, o: any): (boolean) -> ()
	local row = make(
		"Frame",
		{ Name = o.name or "Toggle", Size = UDim2.new(1, -4, 0, o.height or 64), ZIndex = 12, Parent = parent }
	) :: Frame
	block(row, o.color or S.color.card, S.card.corner, S.card.stroke)
	local nameL = K.label(row, o.name or "", UDim2.fromScale(0.55, 0.6), "head", S.color.buttonText)
	nameL.AnchorPoint = Vector2.new(0, 0.5)
	nameL.Position = UDim2.fromScale(0.04, 0.5)
	nameL.TextXAlignment = Enum.TextXAlignment.Left
	nameL.ZIndex = 13
	local sw = make("TextButton", {
		Name = "Switch",
		Text = "",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(0.95, 0.5),
		Size = UDim2.fromScale(0.2, 0.62),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 13,
		Parent = row,
	}) :: TextButton
	corner(sw, UDim.new(0.5, 0))
	stroke(sw, 3, S.color.ink, 0, true)
	local g = make("UIGradient", { Rotation = 90, Parent = sw }) :: UIGradient
	local txt = K.label(sw, "ON", UDim2.fromScale(0.5, 0.62), "body", S.color.buttonText)
	txt.AnchorPoint = Vector2.new(0.5, 0.5)
	txt.ZIndex = 14
	local knob = make("Frame", {
		Name = "Knob",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromScale(0.82, 0.82),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 15,
		Parent = sw,
	}) :: Frame
	corner(knob, UDim.new(0.5, 0))
	grad(knob, Color3.new(1, 1, 1), Color3.fromRGB(200, 205, 215))
	stroke(knob, 2.5, S.color.ink, 0, true)
	local on = false
	local function set(v: boolean, fire: boolean?, instant: boolean?)
		on = v
		local c = if on then S.color.good else S.color.disabled
		g.Color = ColorSequence.new(vivid(c, 1.1, 1.15), c)
		txt.Text = if on then "ON" else "OFF"
		local kp = UDim2.fromScale(if on then 0.76 else 0.24, 0.5)
		local tp = UDim2.fromScale(if on then 0.36 else 0.64, 0.5)
		if instant then
			knob.Position = kp
			txt.Position = tp
		else
			tw(knob, 0.22, { Position = kp }, Enum.EasingStyle.Back)
			tw(txt, 0.22, { Position = tp })
			K.punch(knob, 1.2)
		end
		if fire and o.onChange then
			o.onChange(on)
		end
	end
	sw.Activated:Connect(function()
		K.play("Click")
		set(not on, true)
	end)
	set(o.value == true, false, true)
	return function(v: boolean)
		set(v)
	end
end

-- a shop: a grid of item cards (name, icon on a light-ray burst, price button). onBuy(i, item, cell) returns true when bought.
-- { title, sub, icon, color, cols = 3, height, aspect, onBuy,
--   items = { { name, icon, sticker (ink-outline icon, shown instead of icon), price, color, priceText, priceIcon, kind,
--               tag ("NEW" / "HOT" / "-50%"), tagColor, owned, once (becomes OWNED after a buy) } },
--   rows (fit this many rows in the view), ratio (card height / width, 1.2), strip (text of the dark strip over the grid,
--   default = sub; false = the old plain sub line), burst (ray image), priceIcon, ownedText, bob = false }
-- win.Cells · win.Buttons · win.SetOwned(i, on)
-- Claude 2026-12-08 shop v2 (owner: "หน้า shop ก็ไม่เด่น", icons "จืดไปไม่เด่น"): ink-outline icons on a pale light-ray
-- burst with a drop shadow, card colours opposite to their icons, white names with a dark stroke, chunky 3D price buttons
-- with a cash icon, optional NEW / HOT / -50% tags, a dark "- TEXT -" strip like the clip's section bars, rows that fit
-- the view and scrolling that snaps to whole rows (names used to be cut by the scroll frame's top edge).
local function shopShort(n: number): string
	local s = K.short(n)
	s = s:gsub("%.00(%a)", "%1"):gsub("(%.%d)0(%a)", "%1%2")
	return s
end
function K.shop(gui: ScreenGui, name: string, o: any)
	local stripText = if o.strip == false then nil else (o.strip or o.sub)
	local win = K.window(
		gui,
		name,
		o.title or "SHOP",
		o.height or 0.7,
		o.aspect or 1.5,
		{ sub = if stripText then nil else o.sub, icon = o.icon, color = o.color }
	)
	local cols = o.cols or 3
	local top = 0
	if stripText then
		local strip = make("Frame", {
			Name = "Strip",
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 0.095),
			ZIndex = 11,
			Parent = win.Body,
			BackgroundColor3 = S.color.panel:Lerp(S.color.ink, 0.55),
		}) :: Frame
		corner(strip, S.card.corner)
		local stl = K.label(strip, stripText, UDim2.fromScale(0.94, 0.74), "head", S.color.buttonText)
		stl.Name = "Text"
		stl.AnchorPoint = Vector2.new(0.5, 0.5)
		stl.Position = UDim2.fromScale(0.5, 0.5)
		stl.ZIndex = 12
		win.Strip = stl
		top = 0.11
	end
	local sf = make("ScrollingFrame", {
		Name = "Grid",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(0, top),
		Size = UDim2.fromScale(1, 1 - top),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = S.color.text,
		ZIndex = 11,
		Parent = win.Body,
	}) :: ScrollingFrame
	local PAD_T, GAP_Y = 20, 18 -- room for the tags that hang over a card's top edge (above the name, never on it)
	win.Body.Size += UDim2.fromScale(0, 0.02) -- the grid ends nearer the panel's bottom edge (gap was 2x the top gap)
	local grid = make("UIGridLayout", {
		CellSize = UDim2.fromOffset(100, 120),
		CellPadding = UDim2.fromOffset(10, GAP_Y),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Parent = sf,
	}) :: UIGridLayout
	make("UIPadding", {
		PaddingTop = UDim.new(0, PAD_T),
		PaddingLeft = UDim.new(0, 4),
		PaddingRight = UDim.new(0, 10),
		PaddingBottom = UDim.new(0, 8),
		Parent = sf,
	})
	local rowStep = 0
	local function fit()
		local w, h = sf.AbsoluteSize.X, sf.AbsoluteSize.Y
		if w < 20 then
			return
		end
		local cw = (w - 16) / cols - 10
		local ch = cw * (o.ratio or 1.2)
		if o.rows then -- shrink the cards so `rows` whole rows show without scrolling
			local fitH = (h - PAD_T - 8 - GAP_Y * (o.rows - 1)) / o.rows -- Claude 2026-12-08: gaps only BETWEEN rows (one gap too many left an empty band)
			if ch > fitH then
				ch = fitH
				cw = math.min(cw, ch)
			elseif ch < fitH then -- Claude 2026-12-08: fill the rows (an empty band was left under the cards), up to 1.35x as tall as wide
				ch = math.min(fitH, cw * 1.35)
			end
		end
		grid.CellSize = UDim2.fromOffset(math.floor(cw), math.floor(ch))
		rowStep = math.floor(ch) + GAP_Y
	end
	sf:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	task.defer(fit)
	-- scrolling settles on a whole row, so no card is left with its name cut by the top edge
	-- it goes ON in the scroll's direction (rounding to the nearest row sent a short wheel tick back up -> footage 31/4 พลาด)
	local snapTok, snapping, settled = 0, false, 0
	sf:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		if snapping or rowStep <= 0 then
			return
		end
		snapTok += 1
		local my = snapTok
		task.delay(0.2, function()
			if my ~= snapTok or not sf.Parent then
				return
			end
			local maxY = math.max(0, sf.AbsoluteCanvasSize.Y - sf.AbsoluteWindowSize.Y)
			local cur = sf.CanvasPosition.Y
			local r = cur / rowStep
			local row = if cur > settled + 4
				then math.ceil(r - 0.02)
				elseif cur < settled - 4 then math.floor(r + 0.02)
				else math.floor(r + 0.5)
			local y = math.clamp(row * rowStep, 0, maxY)
			settled = y
			if math.abs(y - cur) > 1 then
				snapping = true
				tw(sf, 0.22, { CanvasPosition = Vector2.new(0, y) }).Completed:Once(function()
					snapping = false
				end)
			end
		end)
	end)
	local burstImg = o.burst
		or (S.texture and (S.texture.burst or (S.texture.machines and S.texture.machines.big and S.texture.machines.big.burst)))
		or ""
	local cells, buttons, refresh = {}, {}, {}
	for i, it in o.items or {} do
		local cell = make("Frame", { Name = "Item" .. i, LayoutOrder = i, ZIndex = 12, Parent = sf }) :: Frame
		block(cell, it.color or S.color.card, S.card.corner, S.card.stroke)
		-- icon: light-ray burst, a dark drop shadow that stays put, the ink icon floating over it
		local isz = it.iconSize or o.iconSize or 0.6
		local iy = 0.47
		if burstImg ~= "" then
			make("ImageLabel", {
				Name = "Burst",
				BackgroundTransparency = 1,
				Image = burstImg,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, iy),
				Size = UDim2.fromScale(isz * 1.6, isz * 1.6),
				SizeConstraint = Enum.SizeConstraint.RelativeXX,
				ImageTransparency = 0.1,
				ZIndex = 13,
				Parent = cell,
			})
		end
		local art = it.sticker or it.icon or ""
		local sh = K.icon(cell, art, UDim2.fromScale(isz, isz))
		sh.Name = "IconShadow"
		sh.SizeConstraint = Enum.SizeConstraint.RelativeXX
		sh.AnchorPoint = Vector2.new(0.5, 0.5)
		sh.Position = UDim2.new(0.5, 0, iy, 6)
		sh.ImageColor3 = Color3.new(0, 0, 0)
		sh.ImageTransparency = 0.6
		sh.ZIndex = 13
		local ic = K.icon(cell, art, UDim2.fromScale(isz, isz))
		ic.SizeConstraint = Enum.SizeConstraint.RelativeXX
		ic.AnchorPoint = Vector2.new(0.5, 0.5)
		ic.Position = UDim2.fromScale(0.5, iy)
		ic.ZIndex = 14
		if o.bob ~= false then
			K.bob(ic, 3, 2.4)
		end
		local nl = K.label(cell, it.name or "", UDim2.fromScale(0.9, 0.155), "head", S.color.buttonText)
		nl.Name = "ItemName"
		nl.AnchorPoint = Vector2.new(0.5, 0)
		nl.Position = UDim2.fromScale(0.5, 0.055)
		nl.ZIndex = 16
		-- chunky 3D price button: a dark base (named Lip so K.setKind recolours it) and the face that presses into it
		local buy =
			K.button(cell, "Buy", "", UDim2.fromScale(0.86, 0.215), if it.owned then "off" else (it.kind or "money"))
		buy.AnchorPoint = Vector2.new(0.5, 1)
		buy.Position = UDim2.fromScale(0.5, 0.955)
		local face = buy:FindFirstChild("Face") :: Frame
		local lbl = face:FindFirstChild("Label") :: TextLabel
		local LIP = 5
		if not buy:FindFirstChild("Lip") then
			local lip = make(
				"Frame",
				{ Name = "Lip", BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = buy.ZIndex, Parent = buy }
			)
			corner(lip, S.button.corner)
			stroke(lip, math.max(2, S.button.stroke), S.color.ink, 0, true)
			face.Size = UDim2.new(1, 0, 1, -LIP)
			buy.MouseButton1Down:Connect(function()
				face.Position = UDim2.fromOffset(0, LIP - 1)
			end)
			K.setKind(buy, buy:GetAttribute("Kind") :: string)
		end
		local pIcon = if it.priceText or it.kind == "premium"
			then it.priceIcon
			else (it.priceIcon or o.priceIcon or (S.icon and S.icon.Money))
		local coin: ImageLabel? = nil
		if pIcon and pIcon ~= "" then
			local c = K.icon(face, pIcon, UDim2.fromScale(1.05, 1.05))
			c.Name = "PriceIcon"
			c.SizeConstraint = Enum.SizeConstraint.RelativeYY
			c.AnchorPoint = Vector2.new(0, 0.5)
			c.Position = UDim2.fromScale(0.04, 0.5)
			c.ZIndex = lbl.ZIndex
			coin = c
		end
		for _, d in buy:GetDescendants() do
			if d:IsA("GuiObject") then
				d.ZIndex += 14
			end
		end
		buy.ZIndex += 14
		refresh[i] = function()
			local c = coin
			if it.owned then
				buy.Text = o.ownedText or "OWNED"
				lbl.TextColor3 = S.color.buttonText -- white on the grey "off" face (dim grey text was hard to read)
				lbl.Position = UDim2.fromScale(0.5, 0.5)
				lbl.Size = UDim2.fromScale(0.86, 0.7)
			else
				buy.Text = it.priceText or (if c then shopShort(it.price or 0) else "$" .. shopShort(it.price or 0))
				lbl.Position = UDim2.fromScale(if c then 0.6 else 0.5, 0.5)
				lbl.Size = UDim2.fromScale(if c then 0.62 else 0.86, 0.8)
			end
			if c then
				c.Visible = not it.owned
			end
		end
		refresh[i]()
		-- NEW / HOT / -50%: a small tilted block hanging over the card's top-right corner (above the name: at y +3 it
		-- covered "Potion" / "Orb" / "Gift" -> footage 31/1 พลาด), breathing gently
		if it.tag then
			local tc = it.tagColor or S.color.bad
			local tag = make("Frame", {
				Name = "Tag",
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, 8, 0, -9),
				Size = UDim2.fromScale(0.42, 0.15),
				Rotation = 9,
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
				ZIndex = 40,
				Parent = cell,
			}) :: Frame
			corner(tag, UDim.new(0.3, 0))
			grad(tag, vivid(lighten(tc, 0.12), 1.1, 1.05), darken(tc, 0.18))
			stroke(tag, 3, S.color.ink, 0, true)
			local tl = K.label(tag, it.tag, UDim2.fromScale(0.88, 0.84), "head", S.color.buttonText)
			tl.AnchorPoint = Vector2.new(0.5, 0.5)
			tl.Position = UDim2.fromScale(0.5, 0.5)
			tl.ZIndex = 41
			K.pulse(tag, 0.06, 1.3)
		end
		buy.Activated:Connect(function()
			if it.owned then
				K.punch(buy, 1.08)
				return
			end
			local ok = if o.onBuy then o.onBuy(i, it, cell) else false
			if ok then
				K.burst(ic, { spread = 110, count = 10 })
				K.punch(ic, 1.3)
				if it.once then
					win.SetOwned(i, true)
				end
			else
				K.shake(cell)
			end
		end)
		cell.MouseEnter:Connect(function()
			tw(ic, 0.15, { Rotation = -8, Size = UDim2.fromScale(isz * 1.12, isz * 1.12) }, Enum.EasingStyle.Back)
		end)
		cell.MouseLeave:Connect(function()
			tw(ic, 0.15, { Rotation = 0, Size = UDim2.fromScale(isz, isz) })
		end)
		cells[i] = cell
		buttons[i] = buy
	end
	function win.SetOwned(i: number, on: boolean)
		local it = (o.items or {})[i]
		if not it or not buttons[i] then
			return
		end
		it.owned = on
		K.setKind(buttons[i], if on then "off" else (it.kind or "money"))
		refresh[i]()
	end
	win.Cells = cells
	win.Buttons = buttons
	win.Stagger = cells
	return win
end

-- a codes window: a text box + a REDEEM button. onRedeem(code) returns ok, message.
-- { title, sub, icon, color, placeholder, buttonText, onRedeem }
function K.codes(gui: ScreenGui, name: string, o: any)
	local win = K.window(
		gui,
		name,
		o.title or "CODES",
		o.height or 0.46,
		o.aspect or 1.55,
		{ sub = o.sub, icon = o.icon, color = o.color }
	)
	local box = K.input(win.Body, o.placeholder or "Enter code here...", UDim2.fromScale(0.92, 0.34))
	box.AnchorPoint = Vector2.new(0.5, 0)
	box.Position = UDim2.fromScale(0.5, 0.06)
	local btn = K.button(win.Body, "Redeem", o.buttonText or "REDEEM", UDim2.fromScale(0.46, 0.3), "money")
	btn.AnchorPoint = Vector2.new(0.5, 1)
	btn.Position = UDim2.fromScale(0.5, 0.92)
	K.shine(btn:FindFirstChild("Face") :: GuiObject, 3)
	local st = box:FindFirstChildOfClass("UIStroke")
	local function flashEdge(c: Color3)
		if st then
			st.Color = c
			st.Thickness = S.card.stroke + 2
			task.delay(0.6, function()
				tw(st, 0.3, { Color = S.color.ink, Thickness = S.card.stroke })
			end)
		end
	end
	local function go()
		local code = (box.Text:gsub("^%s+", ""):gsub("%s+$", ""))
		if code == "" then
			K.shake(box)
			return
		end
		local ok, msg = false, "Invalid code"
		if o.onRedeem then
			ok, msg = o.onRedeem(code)
		end
		if ok then
			flashEdge(S.color.good)
			K.burst(btn, { spread = 150, count = 14 })
			K.toast(msg or "Code redeemed!", "good")
			box.Text = ""
		else
			flashEdge(S.color.bad)
			K.shake(box)
			K.toast(msg or "Invalid code", "bad")
		end
	end
	btn.Activated:Connect(go)
	box.FocusLost:Connect(function(enter)
		if enter then
			go()
		end
	end)
	win.Box = box
	win.Button = btn
	win.Stagger = { box, btn }
	return win
end

-- settings: a list of sliders and switches. { title, icon, color, items = { { kind = "slider"|"toggle", name, color,
-- value, onChange } } }; win.Set[name](v) changes one from code
function K.settings(gui: ScreenGui, name: string, o: any)
	local win = K.window(
		gui,
		name,
		o.title or "SETTINGS",
		o.height or 0.66,
		o.aspect or 1.35,
		{ sub = o.sub, icon = o.icon, color = o.color }
	)
	local list = K.list(win.Body, 0, 10)
	win.Set = {}
	local rows = {}
	for i, it in o.items or {} do
		local set = if it.kind == "toggle" then K.toggle(list, it) else K.slider(list, it)
		local row = list:FindFirstChild(it.name or (if it.kind == "toggle" then "Toggle" else "Slider")) :: GuiObject?
		if row then
			row.LayoutOrder = i
			table.insert(rows, row)
		end
		win.Set[it.name or tostring(i)] = set
	end
	win.Stagger = rows
	return win
end

-- a lucky wheel: n coloured slices (S.texture.wedge6 / wedge8, white, tinted), prize icons on the slices, a pointer
-- on top, bulbs around the rim, a SPIN button. pick() returns the slice to land on (default: random by weight).
-- { title, icon, color, prizes = { { text, icon, color, weight } }, spinText, spinsLeft, pick(), onResult(i, prize) }
function K.wheel(gui: ScreenGui, name: string, o: any)
	local win = K.window(
		gui,
		name,
		o.title or "LUCKY WHEEL",
		o.height or 0.78,
		o.aspect or 1.35,
		{ sub = o.sub, icon = o.icon, color = o.color }
	)
	local prizes = o.prizes or {}
	local n = #prizes
	local seg = 360 / math.max(1, n)
	-- Claude 2026-12-08 v2 (owner: "spin wheel ไม่สวยเลย"): drop shadow, thick gold rim with glowing bulbs, studs and a
	-- glossy light over the slices, white lines between slices, big icons + stroked text, a map-pin pointer
	-- (S.texture.pointer), a gold SPIN hub you can press, no legend (the wheel shows its prizes).
	-- v3: when the skin has painted wheel parts (S.texture.wheelRim / wheelPointer / wheelHub / wheelStand from
	-- assets/wheel, made with image generation) they replace the drawn rim, pointer, hub; the slices stay live UI.
	-- RIM_HOLE / RIM_BULB_R / RIM_BULBS are measured from assets/wheel/wheel_rim.png (hole 354 px of 512, bulbs r 206).
	local T = S.texture or {}
	local art = T.wheelRim and T.wheelRim ~= ""
	local RIM_HOLE, RIM_BULB_R, RIM_BULBS = 0.71, 0.403, 16
	local hasStand = T.wheelStand and T.wheelStand ~= ""
	local stand = make("Frame", {
		Name = "Wheel",
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.fromScale(0.0, if hasStand then -0.02 else 0.02),
		Size = UDim2.fromScale(if hasStand then 0.86 else 0.96, if hasStand then 0.86 else 0.96),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundTransparency = 1,
		ZIndex = 12,
		Parent = win.Body,
	}) :: Frame
	if hasStand then
		make("ImageLabel", {
			Name = "Stand",
			BackgroundTransparency = 1,
			Image = T.wheelStand,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 1.19),
			Size = UDim2.fromScale(0.62, 0.62),
			ZIndex = 11,
			Parent = stand,
		})
	end
	local shadow = make("Frame", {
		Name = "Shadow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 8),
		Size = UDim2.fromScale(if art then 0.9 else 1, if art then 0.9 else 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.55,
		ZIndex = 12,
		Parent = stand,
	})
	corner(shadow, UDim.new(0.5, 0))
	if art then
		make("ImageLabel", {
			Name = "RimArt",
			BackgroundTransparency = 1,
			Image = T.wheelRim,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 19,
			Parent = stand,
		})
	else
		local rim = make("Frame", {
			Name = "Rim",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			ZIndex = 13,
			Parent = stand,
		})
		corner(rim, UDim.new(0.5, 0))
		grad(rim, Color3.fromRGB(255, 226, 70), Color3.fromRGB(235, 140, 0))
		stroke(rim, 4, S.color.ink, 0, true)
		local rimEdge = make("Frame", {
			Name = "RimEdge",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, -8, 1, -8),
			BackgroundTransparency = 1,
			ZIndex = 13,
			Parent = stand,
		})
		corner(rimEdge, UDim.new(0.5, 0))
		stroke(rimEdge, 2, Color3.new(1, 1, 1), 0.35, true)
	end
	local discS = if art then RIM_HOLE + 0.01 else 0.84
	local well = make("Frame", {
		Name = "Well",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(discS + 0.02, discS + 0.02),
		BackgroundColor3 = S.color.ink,
		ZIndex = 13,
		Parent = stand,
	})
	corner(well, UDim.new(0.5, 0))
	local disc = make("Frame", {
		Name = "Disc",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(discS, discS),
		BackgroundTransparency = 1,
		ZIndex = 14,
		Parent = stand,
	}) :: Frame
	local wedge = S.texture and (if n == 8 then S.texture.wedge8 else S.texture.wedge6) or ""
	for i, p in prizes do
		local arm = make("Frame", {
			Name = "Slice" .. i,
			Size = UDim2.fromScale(1, 1),
			Rotation = (i - 1) * seg,
			BackgroundTransparency = 1,
			ZIndex = 14,
			Parent = disc,
		})
		if wedge ~= "" then
			make("ImageLabel", {
				Name = "Wedge",
				BackgroundTransparency = 1,
				Image = wedge,
				ImageColor3 = if typeof(p.color) == "Color3" then vivid(p.color, 1.15, 1.1) else S.color.card,
				Size = UDim2.fromScale(1, 1),
				ZIndex = 14,
				Parent = arm,
			})
		end
		if p.icon then
			-- v3: label near the rim, icon in the middle of the slice, clear of the hub
			local ic = K.icon(arm, p.icon, UDim2.fromScale(0.22, 0.22))
			ic.AnchorPoint = Vector2.new(0.5, 0.5)
			ic.Position = UDim2.fromScale(0.5, 0.245)
			ic.ZIndex = 17
		end
		local tl = K.label(arm, p.text or "", UDim2.fromScale(0.34, 0.085), "head", S.color.buttonText)
		tl.AnchorPoint = Vector2.new(0.5, 0.5)
		tl.Position = UDim2.fromScale(0.5, 0.085)
		tl.ZIndex = 17
		local tst = tl:FindFirstChild("KitStroke") :: UIStroke?
		if tst then
			tst.Thickness = 3
		end
		-- a white line on the slice border
		local lineArm = make("Frame", {
			Name = "LineArm" .. i,
			Size = UDim2.fromScale(1, 1),
			Rotation = (i - 1) * seg + seg / 2,
			BackgroundTransparency = 1,
			ZIndex = 16,
			Parent = disc,
		})
		local ln = make("Frame", {
			Name = "Line",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.new(0, 5, 0.5, 0),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			ZIndex = 16,
			Parent = lineArm,
		})
		stroke(ln, 1.5, S.color.ink, 0.3, true)
	end
	if S.texture and S.texture.image and S.texture.image ~= "" then -- studs over the slices (turn with them)
		local st = make("ImageLabel", {
			Name = "Studs",
			BackgroundTransparency = 1,
			Image = S.texture.image,
			ScaleType = Enum.ScaleType.Tile,
			TileSize = UDim2.fromOffset(S.texture.tile, S.texture.tile),
			ImageTransparency = 0.55,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 15,
			Parent = disc,
		})
		corner(st, UDim.new(0.5, 0))
	end
	local ov = S.texture and S.texture.wheelOverlay
	if ov and ov ~= "" then -- gloss + dark edge, does not turn
		make("ImageLabel", {
			Name = "Gloss",
			BackgroundTransparency = 1,
			Image = ov,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(discS, discS),
			ZIndex = 18,
			Parent = stand,
		})
	end
	-- bulbs on the gold rim, each with a glow (art rim: the bulbs are painted, only the glows blink over them)
	local bulbs = {}
	for i = 1, (if art then RIM_BULBS else 16) do
		local a = if art then math.rad((i - 1) * 360 / RIM_BULBS) else math.rad((i - 1) * 22.5 + 11.25)
		local r = if art then RIM_BULB_R else 0.465
		local pos = UDim2.fromScale(0.5 + math.sin(a) * r, 0.5 - math.cos(a) * r)
		local glow = sprite("glow", 10, Color3.fromRGB(255, 245, 160), stand)
		glow.Position = pos
		glow.Size = UDim2.fromScale(if art then 0.13 else 0.11, if art then 0.13 else 0.11)
		glow.ZIndex = if art then 20 else 13
		if art then
			bulbs[i] = { g = glow }
			continue
		end
		local bl = make("Frame", {
			Name = "Bulb",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromScale(0.042, 0.042),
			BorderSizePixel = 0,
			Position = pos,
			BackgroundColor3 = Color3.new(1, 1, 1),
			ZIndex = 14,
			Parent = stand,
		})
		corner(bl, UDim.new(0.5, 0))
		stroke(bl, 2, Color3.fromRGB(140, 70, 0), 0, true)
		bulbs[i] = { b = bl, g = glow }
	end
	-- pointer
	local pointer: GuiObject
	local pin = S.texture and S.texture.pointer
	local pinArt = T.wheelPointer
	if pinArt and pinArt ~= "" then
		pointer = make("ImageLabel", {
			Name = "Pointer",
			BackgroundTransparency = 1,
			Image = pinArt,
			AnchorPoint = Vector2.new(0.5, 0.3),
			Position = UDim2.fromScale(0.5, 0.02),
			Size = UDim2.fromScale(0.22, 0.22),
			ZIndex = 22,
			Parent = stand,
		})
	elseif pin and pin ~= "" then
		pointer = make("ImageLabel", {
			Name = "Pointer",
			BackgroundTransparency = 1,
			Image = pin,
			ImageColor3 = S.color.bad,
			AnchorPoint = Vector2.new(0.5, 0.3),
			Position = UDim2.fromScale(0.5, -0.02),
			Size = UDim2.fromScale(0.17, 0.17),
			ZIndex = 20,
			Parent = stand,
		})
	else
		pointer = make("Frame", {
			Name = "Pointer",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.035),
			Size = UDim2.fromScale(0.1, 0.1),
			Rotation = 45,
			BackgroundColor3 = Color3.new(1, 1, 1),
			ZIndex = 20,
			Parent = stand,
		})
		corner(pointer, UDim.new(0.15, 0))
		grad(pointer, Color3.fromRGB(255, 90, 100), S.color.bad, 45)
		stroke(pointer, 4, S.color.ink, 0, true)
	end
	local pointerRest = pointer.Rotation
	-- the hub is a button too
	local hubArt = T.wheelHub
	local hub = make("TextButton", {
		Name = "Hub",
		Text = "",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(
			if hubArt and hubArt ~= "" then 0.21 else 0.24,
			if hubArt and hubArt ~= "" then 0.21 else 0.24
		),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = if hubArt and hubArt ~= "" then 1 else 0,
		ZIndex = 21,
		Parent = stand,
	}) :: TextButton
	if hubArt and hubArt ~= "" then
		make("ImageLabel", {
			Name = "HubArt",
			BackgroundTransparency = 1,
			Image = hubArt,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 21,
			Parent = hub,
		})
	else
		corner(hub, UDim.new(0.5, 0))
		grad(hub, Color3.fromRGB(255, 236, 110), Color3.fromRGB(240, 150, 0))
		stroke(hub, 4, S.color.ink, 0, true)
		local hubEdge = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.84, 0.84),
			BackgroundTransparency = 1,
			ZIndex = 19,
			Parent = hub,
		})
		corner(hubEdge, UDim.new(0.5, 0))
		stroke(hubEdge, 2, Color3.new(1, 1, 1), 0.3, true)
	end
	local hubT = K.label(hub, o.hubText or "SPIN", UDim2.fromScale(0.72, 0.34), "title", S.color.buttonText)
	hubT.AnchorPoint = Vector2.new(0.5, 0.5)
	hubT.Position = UDim2.fromScale(0.5, 0.5)
	hubT.ZIndex = 23
	local stopHub: () -> () = K.pulse(hub, 0.05, 1.1)
	-- right side: spins left, SPIN button, a note
	local side = make("Frame", {
		Name = "Side",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromScale(0.33, 0.9),
		BackgroundTransparency = 1,
		ZIndex = 12,
		Parent = win.Body,
	})
	local card = make("Frame", { Name = "Count", Size = UDim2.fromScale(1, 0.4), ZIndex = 12, Parent = side })
	block(card, o.color or S.color.accent, S.card.corner, S.card.stroke)
	if o.icon then
		local ci = K.icon(card, o.icon, UDim2.fromScale(0.62, 0.62))
		ci.SizeConstraint = Enum.SizeConstraint.RelativeYY
		ci.AnchorPoint = Vector2.new(0, 0.5)
		ci.Position = UDim2.fromScale(0.04, 0.5)
		ci.ZIndex = 14
		K.bob(ci, 3, 1.8)
	end
	local cap = K.label(card, "SPINS", UDim2.fromScale(0.5, 0.26), "head", S.color.buttonText)
	cap.AnchorPoint = Vector2.new(0.5, 0)
	cap.Position = UDim2.fromScale(0.68, 0.1)
	cap.ZIndex = 14
	local left = K.label(card, "", UDim2.fromScale(0.5, 0.5), "title", S.color.money)
	left.AnchorPoint = Vector2.new(0.5, 0)
	left.Position = UDim2.fromScale(0.68, 0.38)
	left.ZIndex = 14
	local spin = K.button(side, "Spin", o.spinText or "SPIN!", UDim2.fromScale(1, 0.25), "money")
	spin.Position = UDim2.fromScale(0, 0.46)
	K.shine(spin:FindFirstChild("Face") :: GuiObject, 2.5)
	local note = K.label(side, o.note or "", UDim2.fromScale(1, 0.2), "head", S.color.text)
	note.Position = UDim2.fromScale(0, 0.76)
	note.ZIndex = 13
	local spinsLeft = o.spinsLeft
	local function showLeft()
		left.Text = if spinsLeft then tostring(spinsLeft) else "FREE"
	end
	showLeft()
	-- idle: bulbs blink slowly; spinning: fast chase
	local busy = false
	task.spawn(function()
		local k = 0
		while stand.Parent do
			k += 1
			for i, bl in bulbs do
				local onB = if busy then ((i + k) % 4 == 0) else ((i + k) % 2 == 0)
				if bl.b then
					bl.b.BackgroundColor3 = if onB then Color3.fromRGB(255, 250, 200) else Color3.fromRGB(200, 120, 20)
				end
				if bl.g:IsA("ImageLabel") then
					(bl.g :: ImageLabel).ImageTransparency = if onB then 0.1 else 1
				else
					bl.g.BackgroundTransparency = if onB then 0.55 else 1
				end
			end
			task.wait(if busy then 0.06 else 0.45)
		end
	end)
	local function pickRandom(): number
		local total = 0
		for _, p in prizes do
			total += p.weight or 1
		end
		local r = math.random() * total
		for i, p in prizes do
			r -= p.weight or 1
			if r <= 0 then
				return i
			end
		end
		return n
	end
	function win.Spin()
		if busy or n == 0 then
			return
		end
		if spinsLeft and spinsLeft <= 0 then
			K.shake(spin)
			K.toast("No spins left!", "bad")
			return
		end
		if spinsLeft then
			spinsLeft -= 1
			showLeft()
		end
		busy = true
		K.setKind(spin, "off")
		stopHub()
		K.punch(hub, 0.85)
		local i = if o.pick then o.pick() else pickRandom()
		local cur = disc.Rotation
		local want = (-(i - 1) * seg) % 360
		local jitter = (math.random() - 0.5) * seg * 0.6
		local target = cur + 360 * 5 + ((want - cur % 360) % 360) + jitter
		local v = Instance.new("NumberValue")
		v.Value = cur
		local lastSlice = math.floor((cur + seg / 2) / seg)
		v.Changed:Connect(function(x)
			disc.Rotation = x
			local s = math.floor((x + seg / 2) / seg)
			if s ~= lastSlice then
				lastSlice = s
				K.play("Tick")
				pointer.Rotation = pointerRest - 22
				tw(pointer, 0.14, { Rotation = pointerRest }, Enum.EasingStyle.Back)
			end
		end)
		local t = tw(v, 4.6, { Value = target }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
		t.Completed:Once(function()
			v:Destroy()
			busy = false
			K.setKind(spin, "money")
			stopHub = K.pulse(hub, 0.05, 1.1)
			-- the winning slice flashes white
			local won = disc:FindFirstChild("Slice" .. i)
			local wg = won and won:FindFirstChild("Wedge") :: ImageLabel?
			if wg then
				local c0 = wg.ImageColor3
				task.spawn(function()
					for _ = 1, 3 do
						wg.ImageColor3 = Color3.new(1, 1, 1)
						task.wait(0.09)
						wg.ImageColor3 = c0
						task.wait(0.09)
					end
				end)
			end
			K.burst(pointer, { spread = 120, count = 12 })
			K.punch(stand, 1.04)
			if o.onResult then
				o.onResult(i, prizes[i])
			end
		end)
	end
	spin.Activated:Connect(win.Spin)
	hub.Activated:Connect(win.Spin)
	function win.SetSpins(k: number)
		spinsLeft = k
		showLeft()
	end
	win.Stagger = { stand, side }
	return win
end

-- Claude 2026-12-08: the stud dial (owner: the gold wheel "เหมือนแมพข้าวมันไก่ ... ไม่สวย, design ใหม่ให้ creative").
-- Nothing turns but the arrow: the prizes are upright stud tiles in a ring on a round stud baseplate, so every label
-- reads the right way up. Idle, a soft light runs round the tiles; SPIN spins the chunky arrow in the middle, each
-- tile it passes lights up and ticks, and the winner jumps out with rays. Same options / win.Spin / win.SetSpins /
-- onResult as K.wheel, plus plateColor, arrowColor, hubColor. Texture: S.texture.spinnerArrow (make_textures.py).
function K.dial(gui: ScreenGui, name: string, o: any)
	local win = K.window(
		gui,
		name,
		o.title or "LUCKY SPIN",
		o.height or 0.78,
		o.aspect or 1.35,
		{ sub = o.sub, icon = o.icon, color = o.color }
	)
	local prizes = o.prizes or {}
	local n = #prizes
	local seg = 360 / math.max(1, n)
	local T = S.texture or {}
	local dial = make("Frame", {
		Name = "Dial",
		Position = UDim2.fromScale(0.01, 0.02),
		Size = UDim2.fromScale(0.96, 0.96),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundTransparency = 1,
		ZIndex = 12,
		Parent = win.Body,
	}) :: Frame
	if T.raysLight and T.raysLight ~= "" then
		local r = make("ImageLabel", {
			Name = "Rays",
			BackgroundTransparency = 1,
			Image = T.raysLight,
			ImageTransparency = 0.7,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1.12, 1.12),
			ZIndex = 12,
			Parent = dial,
		})
		K.spin(r, 10)
	end
	local plateC = o.plateColor or Color3.fromRGB(40, 70, 210)
	local plate = make("Frame", {
		Name = "Plate",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.98, 0.98),
		ZIndex = 13,
		Parent = dial,
	})
	block(plate, plateC, UDim.new(0.5, 0), S.card.stroke + 1)
	local R, TS = 0.345, 0.235
	-- a light track the tiles sit on, and a dark well the arrow turns in
	local track = make("Frame", {
		Name = "Track",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(R * 2, R * 2),
		ZIndex = 14,
		Parent = dial,
	})
	corner(track, UDim.new(0.5, 0))
	stroke(track, 7, Color3.new(1, 1, 1), 0.65, true)
	local well = make("Frame", {
		Name = "Well",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.505),
		Size = UDim2.fromScale(0.4, 0.4),
		BackgroundColor3 = darken(plateC, 0.55),
		BackgroundTransparency = 0.15,
		ZIndex = 14,
		Parent = dial,
	})
	corner(well, UDim.new(0.5, 0))
	stroke(well, 3, S.color.ink, 0.2, true)
	-- the prize tiles
	local tiles = {}
	for i, p in prizes do
		local a = math.rad((i - 1) * seg)
		local holder = make("Frame", {
			Name = "Tile" .. i,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5 + math.sin(a) * R, 0.5 - math.cos(a) * R),
			Size = UDim2.fromScale(TS, TS),
			BackgroundTransparency = 1,
			ZIndex = 16,
			Parent = dial,
		})
		local card = make("Frame", { Name = "Card", Size = UDim2.fromScale(1, 1), ZIndex = 16, Parent = holder })
		block(card, if typeof(p.color) == "Color3" then p.color else S.color.card, S.card.corner, S.card.stroke)
		if p.icon then
			local ic = K.icon(card, p.icon, UDim2.fromScale(0.7, 0.7))
			ic.AnchorPoint = Vector2.new(0.5, 0.5)
			ic.Position = UDim2.fromScale(0.5, 0.4)
			ic.ZIndex = 18
		end
		local tl = K.label(card, p.text or "", UDim2.fromScale(0.94, 0.3), "head", S.color.buttonText)
		tl.AnchorPoint = Vector2.new(0.5, 1)
		tl.Position = UDim2.fromScale(0.5, 0.95)
		tl.ZIndex = 19
		local lit = make("Frame", {
			Name = "Lit",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 1,
			ZIndex = 20,
			Parent = card,
		})
		corner(lit, S.card.corner)
		tiles[i] = { holder = holder, card = card, lit = lit, stroke = card:FindFirstChildOfClass("UIStroke") }
	end
	-- sparkles twinkling round the plate
	for k = 1, 5 do
		local a = math.rad(k * 72 + 20)
		local sp = sprite("sparkle", 10, Color3.new(1, 1, 1), dial)
		sp.Position = UDim2.fromScale(0.5 + math.sin(a) * 0.47, 0.5 - math.cos(a) * 0.47)
		sp.Size = UDim2.fromScale(0.07, 0.07)
		sp.ZIndex = 24
		K.spin(sp, 40 + k * 8)
		task.delay(k * 0.3, function()
			K.pulse(sp, 0.45, 1.2 + k * 0.17)
		end)
	end
	-- the arrow (turns) and the hub button (does not)
	local spinner = make("Frame", {
		Name = "Spinner",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 21,
		Parent = dial,
	}) :: Frame
	local arrowImg = T.spinnerArrow
	local AS = 0.25
	if arrowImg and arrowImg ~= "" then
		make("ImageLabel", {
			Name = "ArrowShadow",
			BackgroundTransparency = 1,
			Image = arrowImg,
			ImageColor3 = Color3.new(0, 0, 0),
			ImageTransparency = 0.6,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 5, 0.5, 7),
			Size = UDim2.fromScale(AS, AS),
			ZIndex = 21,
			Parent = spinner,
		})
		make("ImageLabel", {
			Name = "Arrow",
			BackgroundTransparency = 1,
			Image = arrowImg,
			ImageColor3 = o.arrowColor or S.color.bad,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(AS, AS),
			ZIndex = 22,
			Parent = spinner,
		})
	else
		local shaft = make("Frame", {
			Name = "Arrow",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.05, AS * 0.8),
			BackgroundColor3 = o.arrowColor or S.color.bad,
			ZIndex = 22,
			Parent = spinner,
		})
		stroke(shaft, 3, S.color.ink, 0, true)
		local head = make("Frame", {
			Name = "Head",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5 - AS * 0.8),
			Size = UDim2.fromScale(0.09, 0.09),
			Rotation = 45,
			BackgroundColor3 = o.arrowColor or S.color.bad,
			ZIndex = 22,
			Parent = spinner,
		})
		stroke(head, 3, S.color.ink, 0, true)
	end
	local hub = make("TextButton", {
		Name = "Hub",
		Text = "",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.19, 0.19),
		ZIndex = 23,
		Parent = dial,
	}) :: TextButton
	block(hub, o.hubColor or S.color.money, UDim.new(0.5, 0), S.card.stroke + 1)
	local hubT = K.label(hub, o.hubText or "SPIN", UDim2.fromScale(0.8, 0.34), "title", S.color.buttonText)
	hubT.AnchorPoint = Vector2.new(0.5, 0.5)
	hubT.Position = UDim2.fromScale(0.5, 0.46)
	hubT.ZIndex = 25
	local stopHub: () -> () = K.pulse(hub, 0.05, 1.1)
	-- right side: spins left, SPIN button, a note (same as K.wheel)
	local side = make("Frame", {
		Name = "Side",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromScale(0.33, 0.9),
		BackgroundTransparency = 1,
		ZIndex = 12,
		Parent = win.Body,
	})
	local card = make("Frame", { Name = "Count", Size = UDim2.fromScale(1, 0.4), ZIndex = 12, Parent = side })
	block(card, o.color or S.color.accent, S.card.corner, S.card.stroke)
	if o.icon then
		local ci = K.icon(card, o.icon, UDim2.fromScale(0.62, 0.62))
		ci.SizeConstraint = Enum.SizeConstraint.RelativeYY
		ci.AnchorPoint = Vector2.new(0, 0.5)
		ci.Position = UDim2.fromScale(0.04, 0.5)
		ci.ZIndex = 14
		K.bob(ci, 3, 1.8)
	end
	local cap = K.label(card, "SPINS", UDim2.fromScale(0.5, 0.26), "head", S.color.buttonText)
	cap.AnchorPoint = Vector2.new(0.5, 0)
	cap.Position = UDim2.fromScale(0.68, 0.1)
	cap.ZIndex = 14
	local left = K.label(card, "", UDim2.fromScale(0.5, 0.5), "title", S.color.money)
	left.AnchorPoint = Vector2.new(0.5, 0)
	left.Position = UDim2.fromScale(0.68, 0.38)
	left.ZIndex = 14
	local spin = K.button(side, "Spin", o.spinText or "SPIN!", UDim2.fromScale(1, 0.25), "money")
	spin.Position = UDim2.fromScale(0, 0.46)
	K.shine(spin:FindFirstChild("Face") :: GuiObject, 2.5)
	local note = K.label(side, o.note or "", UDim2.fromScale(1, 0.2), "head", S.color.text)
	note.Position = UDim2.fromScale(0, 0.76)
	note.ZIndex = 13
	local spinsLeft = o.spinsLeft
	local function showLeft()
		left.Text = if spinsLeft then tostring(spinsLeft) else "FREE"
	end
	showLeft()
	-- lighting tiles
	local function setLit(i: number, alpha: number, big: boolean?)
		local t = tiles[i]
		if not t then
			return
		end
		t.lit.BackgroundTransparency = alpha
		if t.stroke then
			t.stroke.Color = if alpha < 1 then Color3.new(1, 1, 1) else S.color.ink
		end
		local s = if big then TS * 1.13 else TS
		tw(t.holder, 0.08, { Size = UDim2.fromScale(s, s) })
	end
	local function sliceAt(rot: number): number
		return math.floor(((rot % 360) + seg / 2) / seg) % n + 1
	end
	local busy, winI, winRays = false, 0, nil :: Instance?
	local function clearWin()
		if winRays then
			winRays:Destroy()
			winRays = nil
		end
		if winI > 0 then
			setLit(winI, 1)
			winI = 0
		end
	end
	-- idle: a soft light walks round the tiles
	task.spawn(function()
		local k = 0
		while dial.Parent do
			if not busy and winI == 0 and n > 0 then
				local prev = (k - 1) % n + 1
				k = k % n + 1
				setLit(prev, 1)
				setLit(k, 0.84)
			end
			task.wait(0.4)
		end
	end)
	local function pickRandom(): number
		local total = 0
		for _, p in prizes do
			total += p.weight or 1
		end
		local r = math.random() * total
		for i, p in prizes do
			r -= p.weight or 1
			if r <= 0 then
				return i
			end
		end
		return n
	end
	function win.Spin()
		if busy or n == 0 then
			return
		end
		if spinsLeft and spinsLeft <= 0 then
			K.shake(spin)
			K.toast("No spins left!", "bad")
			return
		end
		if spinsLeft then
			spinsLeft -= 1
			showLeft()
		end
		busy = true
		clearWin()
		for j = 1, n do
			setLit(j, 1)
		end
		K.setKind(spin, "off")
		stopHub()
		K.punch(hub, 0.8)
		local i = if o.pick then o.pick() else pickRandom()
		local cur = spinner.Rotation
		local want = ((i - 1) * seg) % 360
		local jitter = (math.random() - 0.5) * seg * 0.5
		local target = cur + 360 * 4 + ((want - cur % 360) % 360) + jitter
		local v = Instance.new("NumberValue")
		v.Value = cur
		local lit = 0
		v.Changed:Connect(function(x)
			spinner.Rotation = x
			local s = sliceAt(x)
			if s ~= lit then
				if lit > 0 then
					setLit(lit, 1)
				end
				lit = s
				setLit(s, 0.7, true)
				K.play("Tick", 0.9 + 0.4 * math.clamp((x - cur) / math.max(1, target - cur), 0, 1))
			end
		end)
		local t = tw(v, 4.4, { Value = target }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
		t.Completed:Once(function()
			v:Destroy()
			busy = false
			winI = i
			K.setKind(spin, "money")
			stopHub = K.pulse(hub, 0.05, 1.1)
			local tt = tiles[i]
			if tt then
				if T.raysLight and T.raysLight ~= "" then
					local r = make("ImageLabel", {
						Name = "WinRays",
						BackgroundTransparency = 1,
						Image = T.raysLight,
						ImageColor3 = S.color.money,
						ImageTransparency = 0.1,
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = tt.holder.Position,
						Size = UDim2.fromScale(TS * 2.3, TS * 2.3),
						ZIndex = 15,
						Parent = dial,
					})
					K.spin(r, 70)
					winRays = r
				end
				task.spawn(function()
					for _ = 1, 3 do
						tt.lit.BackgroundTransparency = 0.1
						task.wait(0.08)
						tt.lit.BackgroundTransparency = 0.8
						task.wait(0.08)
					end
					setLit(i, 1, true)
					if tt.stroke then
						tt.stroke.Color = Color3.new(1, 1, 1)
					end
				end)
				K.punch(tt.holder, 1.25)
				K.burst(tt.holder, { spread = 110, count = 14 })
			end
			if o.onResult then
				o.onResult(i, prizes[i])
			end
		end)
	end
	spin.Activated:Connect(win.Spin)
	hub.Activated:Connect(win.Spin)
	function win.SetSpins(k: number)
		spinsLeft = k
		showLeft()
	end
	win.Tiles = tiles
	win.Stagger = { dial, side }
	return win
end

-- Claude 2026-12-08: prize machines. The owner picked three concepts (assets/refs/spin_idea_1..3.png) and wants all:
--   "bot"   a red brick robot, the wheel in its octagon window, a pull lever, blinking eyes, 5-stud MEGA CHEST meter
--   "gear"  the wheel inside a brick gear that turns with it, a crank that winds, a flag pointer, coin tokens, a brick tower
--   "gacha" a capsule tower: capsules jiggle round the wheel, a knob turns, a capsule pops out of the chute and opens
-- Art: S.texture.machines[style] (assets/machines, image generation + scripts/key_flood.py). The numbers in MACHINE
-- are measured from those PNGs and the concept pictures: hole = where the live wheel shows (centre x, y, diameter as
-- a part of the machine HEIGHT); the rest are places (x, y as parts of the machine width / height) and sizes (part of height).
-- Options as K.wheel plus: style, progress = { value, max, text, icon, onFull() }, board = window background colour.
-- the crank picture's pixel size (m_gear_crank, trimmed 490 x 358) and its axle row (31% down)
-- the pull lever seen from the front: deg 0 = up, 90 = pointing at the camera, 180 = down under the socket
local LEVER_PX = Vector2.new(190, 490)
local function setLever(st: ImageLabel, deg: number)
	local r = math.rad(deg)
	local c, sn = math.cos(r), math.sin(r)
	local w = 1 + 0.18 * sn -- a little wider when it comes toward us
	st.Size = UDim2.fromScale(w, 0.5 * math.max(math.abs(c), 0.12))
	if c >= 0 then
		st.ImageRectOffset, st.ImageRectSize, st.AnchorPoint = Vector2.zero, LEVER_PX, Vector2.new(0.5, 1)
	else
		st.ImageRectOffset, st.ImageRectSize = Vector2.new(0, LEVER_PX.Y), Vector2.new(LEVER_PX.X, -LEVER_PX.Y)
		st.AnchorPoint = Vector2.new(0.5, 0)
	end
	local shade = 1 - 0.25 * math.max(0, -c)
	st.ImageColor3 = Color3.new(shade, shade, shade)
end
local CRANK_PX = Vector2.new(490, 358)
local CRANK_HUB_Y = 0.31
local function setCrank(arm: ImageLabel, deg: number)
	local r = math.rad(deg)
	local c, sn = math.cos(r), math.sin(r)
	arm.Size = UDim2.fromScale(0.58, 0.58 / 1.369 * math.max(math.abs(c), 0.1))
	if c >= 0 then
		arm.ImageRectOffset, arm.ImageRectSize = Vector2.zero, CRANK_PX
		arm.AnchorPoint = Vector2.new(0.14, CRANK_HUB_Y)
	else -- flipped: the arm is above the axle
		arm.ImageRectOffset, arm.ImageRectSize = Vector2.new(0, CRANK_PX.Y), Vector2.new(CRANK_PX.X, -CRANK_PX.Y)
		arm.AnchorPoint = Vector2.new(0.14, 1 - CRANK_HUB_Y)
	end
	local shade = if sn < 0 then 0.72 + 0.28 * (1 + sn) else 1
	arm.ImageColor3 = Color3.new(shade, shade, shade)
end

-- Claude 2026-12-08 (owner: "เนื้อที่ว่างเล็กๆ" inside the bot window, gear "อึดอัด"): the bot disc is the octagon
-- hole's CORNER size (0.50) + a hair, so no board shows in the corners (the body covers the rest); the gear ring is a
-- bit bigger so its hole (54.8% of the ring picture) gives the slices more room.
local MACHINE = {
	-- Claude 2026-12-08 (owner: "เอาให้เหลือแค่วงกลมกับคันโยก ทำวงกลมใหญ่ๆ เอาขา หัว แขนออก"): no body art, just a
	-- big hero wheel with a stud rim, a beak pointer on top and the pull lever on a red block at the right
	-- Claude 2026-12-08 (owner: "ลดขอบบางกว่านี้ ขยายด้านใน"): rim 0.06 -> 0.03, slices 0.8 -> 0.86 (same outer size);
	-- icons bigger, each on a light-ray burst (art.burst) like the clip's reward cells icons 0.29 -> 0.255 (owner: "ใหญ่ไปนิดนึง")
	big = {
		aspect = 1.1,
		disc = { 0.42, 0.5, 0.86 },
		hero = { 0.5, 0.86, 0.03, 0.075 },
		iconSize = 0.255,
		iconY = 0.21,
		pointer = { 0.42, 0.075, 0.11 },
		lever = { 0.905, 0.5, 0.36 },
		leverArm = { 0.861, 0.5, 0.1, 0.07 },
		hub = 0.11,
		rimStuds = 16,
		side = 0.35,
		scale = 0.92,
		noShadow = true,
	},
	bot = {
		aspect = 0.743,
		disc = { 0.588, 0.48, 0.53 },
		pointer = { 0.588, 0.225, 0.085 },
		-- hero wheel (owner: "วงกลมด้านในเล็กเกิน ควรเด่นสุด"): the wheel sits IN FRONT of the robot, bigger than its
		-- window, with its own stud rim: { centre y, disc diameter, rim width, pointer y } (parts of the height)
		hero = { 0.5, 0.53, 0.045, 0.205 },
		lever = { 1.06, 0.6, 0.29 },
		blink = { 0.593, 0.125, 0.52 },
	},
	gear = {
		aspect = 0.849,
		disc = { 0.49, 0.46, 0.42 },
		ring = 0.76,
		flag = { 0.49, 0.25, 0.21 },
		crank = { 0.9, 0.55, 0.19 },
		side = 0.37,
	},
	gacha = {
		aspect = 0.657,
		disc = { 0.472, 0.3, 0.29 },
		pointer = { 0.472, 0.13, 0.06 },
		knob = { 0.664, 0.675, 0.18 },
		chute = { 0.47, 0.86 },
		caps = {
			{ 0.165, 0.22 },
			{ 0.165, 0.34 },
			{ 0.2, 0.47 },
			{ 0.78, 0.22 },
			{ 0.78, 0.34 },
			{ 0.745, 0.47 },
			{ 0.36, 0.49 },
			{ 0.585, 0.49 },
		},
		glass = { 0.472, 0.337, 0.807, 0.392 },
	},
}
function K.machine(gui: ScreenGui, name: string, o: any)
	local style = o.style or "bot"
	local G = MACHINE[style]
	local A = (S.texture and S.texture.machines and S.texture.machines[style]) or {}
	local win = K.window(
		gui,
		name,
		o.title or "LUCKY SPIN",
		o.height or 0.78,
		o.aspect or 1.45,
		{ sub = o.sub, icon = o.icon, color = o.color }
	)
	local prizes = o.prizes or {}
	local n = #prizes
	local seg = 360 / math.max(1, n)
	local body = win.Body :: Frame
	-- a bright stud board behind everything (the concepts have a blue stud panel, not the dark window)
	local board = make("Frame", {
		Name = "Board",
		Position = UDim2.fromScale(0.012, body.Position.Y.Scale - 0.012),
		Size = UDim2.fromScale(0.976, body.Size.Y.Scale + 0.03),
		ZIndex = 7,
		Parent = win.Panel,
	})
	block(board, o.board or Color3.fromRGB(20, 150, 255), S.card.corner, 0)
	-- the machine, sized by its art (RelativeYY: x and y scales are parts of the body height)
	local M = make("Frame", {
		Name = "Machine",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0.04, 0.52),
		Size = UDim2.fromScale(G.aspect * 0.98 * (G.scale or 1), 0.98 * (G.scale or 1)),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundTransparency = 1,
		ZIndex = 12,
		Parent = body,
	}) :: Frame
	local function img(
		nm: string,
		id: string?,
		x: number,
		y: number,
		h: number,
		aspect: number,
		z: number,
		parent: Instance?
	): ImageLabel
		return make("ImageLabel", {
			Name = nm,
			BackgroundTransparency = 1,
			Image = id or "",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, y),
			Size = UDim2.fromScale(h * aspect / G.aspect, h),
			ZIndex = z,
			Parent = parent or M,
		}) :: ImageLabel
	end
	-- shadow under the machine
	local sh = make("Frame", {
		Name = "Shadow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.55, 0.985),
		Size = UDim2.fromScale(0.75, 0.035),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.8,
		ZIndex = 12,
		Parent = M,
	})
	corner(sh, UDim.new(0.5, 0))
	sh.Visible = not G.noShadow
	-- glass back (gacha): a light pane behind the wheel and capsules
	if G.glass then
		local gx, gy, gw, gh = table.unpack(G.glass)
		local pane = make("Frame", {
			Name = "Glass",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(gx, gy),
			Size = UDim2.fromScale(gw * 1.02, gh * 1.03),
			BackgroundColor3 = Color3.fromRGB(190, 235, 255),
			BackgroundTransparency = 0.35,
			ZIndex = 13,
			Parent = M,
		})
		grad(pane, Color3.fromRGB(230, 250, 255), Color3.fromRGB(150, 210, 245))
	end
	-- the turning part: the disc of slices (+ the gear ring)
	local dx, dy, dd = table.unpack(G.disc)
	local hero = G.hero
	if hero then
		dy, dd = hero[1], hero[2]
		local rw = hero[3]
		local od = dd + rw * 2
		local drop = make("Frame", { -- soft shadow under the wheel
			Name = "WheelShadow",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(dx, dy + 0.018),
			Size = UDim2.fromScale(od / G.aspect, od),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.6,
			ZIndex = 20,
			Parent = M,
		})
		corner(drop, UDim.new(0.5, 0))
		local rim = make("Frame", {
			Name = "WheelRim",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(dx, dy),
			Size = UDim2.fromScale(od / G.aspect, od),
			BackgroundColor3 = Color3.new(1, 1, 1),
			ZIndex = 20,
			Parent = M,
		})
		corner(rim, UDim.new(0.5, 0))
		grad(rim, Color3.fromRGB(255, 230, 70), Color3.fromRGB(255, 160, 0))
		stroke(rim, 4, S.color.ink, 0, true)
		local studs = G.rimStuds or 12
		for k = 0, studs - 1 do -- round studs on the rim (stud style, not casino bulbs)
			local a = math.rad(k * 360 / studs + 15)
			local r = (dd / 2 + rw / 2) / od
			local st = make("Frame", {
				Name = "RimStud" .. k,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5 + math.sin(a) * r, 0.5 - math.cos(a) * r),
				Size = UDim2.fromScale(rw * 0.7 / od, rw * 0.7 / od),
				BackgroundColor3 = Color3.new(1, 1, 1),
				ZIndex = 20,
				Parent = rim,
			})
			corner(st, UDim.new(0.5, 0))
			grad(st, Color3.fromRGB(255, 250, 190), Color3.fromRGB(255, 200, 30))
			stroke(st, 2, Color3.fromRGB(190, 110, 0), 0, true)
		end
	end
	local rotor = make("Frame", {
		Name = "Rotor",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(dx, dy),
		Size = UDim2.fromScale(dd / G.aspect, dd),
		BackgroundTransparency = 1,
		ZIndex = if hero then 21 else 14,
		Parent = M,
	}) :: Frame
	if hero then -- a crisp ink line where the slices meet the rim
		local edge = make("Frame", {
			Name = "WheelEdge",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(dx, dy),
			Size = UDim2.fromScale(dd / G.aspect, dd),
			BackgroundTransparency = 1,
			ZIndex = 22,
			Parent = M,
		})
		corner(edge, UDim.new(0.5, 0))
		stroke(edge, 3, S.color.ink, 0, true)
	end
	local discBack = make(
		"Frame",
		{ Name = "Back", Size = UDim2.fromScale(1, 1), BackgroundColor3 = S.color.ink, ZIndex = 14, Parent = rotor }
	)
	corner(discBack, UDim.new(0.5, 0))
	local wedge = S.texture and (if n == 8 then S.texture.wedge8 else S.texture.wedge6) or ""
	local wedges = {}
	local uprights = {} -- prize icons kept upright as the wheel turns
	for i, p in prizes do
		local arm = make("Frame", {
			Name = "Slice" .. i,
			Size = UDim2.fromScale(1, 1),
			Rotation = (i - 1) * seg,
			BackgroundTransparency = 1,
			ZIndex = 15,
			Parent = rotor,
		})
		if wedge ~= "" then
			wedges[i] = make("ImageLabel", {
				Name = "Wedge",
				BackgroundTransparency = 1,
				Image = wedge,
				ImageColor3 = if typeof(p.color) == "Color3" then vivid(p.color, 1.15, 1.1) else S.color.card,
				-- Claude 2026-12-08 (owner: "เนื้อที่เล็กๆ มืดๆ" at the rim): slices fill the whole disc, no dark ring
				Size = UDim2.fromScale(1.01, 1.01),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				ZIndex = 15,
				Parent = arm,
			})
			-- a darker band at the rim, bright in the middle: the slices look deep instead of flat
			make("UIGradient", {
				Rotation = 90,
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromRGB(175, 175, 190)),
					ColorSequenceKeypoint.new(0.09, Color3.fromRGB(225, 225, 235)),
					ColorSequenceKeypoint.new(0.22, Color3.new(1, 1, 1)),
					ColorSequenceKeypoint.new(1, Color3.new(1, 1, 1)),
				}),
				Parent = wedges[i],
			})
		end
		if p.icon then
			-- Claude 2026-12-08 (owner: prizes hard to see; then white badges "ล้นไปหมด" and icons must not turn upside
			-- down; then "ยังเหลือเนื้อที่ ... ดูจางๆ"): no badge, big icons that fill the slice, a soft dark halo, kept
			-- upright while the wheel turns. They live in their own layer ABOVE the stud overlay: in Sibling ZIndex a
			-- slice renders as one unit, so icons inside the slice were drawn under the 40% studs and looked faded.
			-- then "ของข้างในไม่เด่น": p.sticker = the icon with a white outline + ink line + shadow
			-- (scripts/make_stickers.py), so it reads on any slice colour; the prize under the pointer is bigger.
			local iarm = make("Frame", {
				Name = "Prize" .. i,
				Size = UDim2.fromScale(1, 1),
				Rotation = (i - 1) * seg,
				BackgroundTransparency = 1,
				ZIndex = 18,
				Parent = rotor,
			})
			local sh: ImageLabel? = nil
			if not p.sticker then -- no sticker art: a dark halo copy instead
				sh = K.icon(iarm, p.icon, UDim2.fromScale(0.33, 0.33))
				sh.AnchorPoint = Vector2.new(0.5, 0.5)
				sh.Position = UDim2.fromScale(0.5, 0.215)
				sh.ImageColor3 = Color3.new(0, 0, 0)
				sh.ImageTransparency = 0.55
				sh.ZIndex = 18
			end
			local isz = G.iconSize or (if p.sticker then 0.25 else 0.24)
			local iy = G.iconY or 0.205
			if A.burst and A.burst ~= "" then -- Claude 2026-12-08: a pale light-ray burst behind the prize (clip reward cells)
				make("ImageLabel", {
					Name = "Burst",
					BackgroundTransparency = 1,
					Image = A.burst,
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, iy),
					Size = UDim2.fromScale(isz * 1.3, isz * 1.3),
					ImageTransparency = 0.1,
					ZIndex = 17,
					Parent = iarm,
				})
			end
			local ic = K.icon(iarm, p.sticker or p.icon, UDim2.fromScale(isz, isz))
			ic.AnchorPoint = Vector2.new(0.5, 0.5)
			ic.Position = UDim2.fromScale(0.5, iy)
			ic.ZIndex = 18
			local sc = make("UIScale", { Parent = ic })
			if sh then
				make("UIScale", { Parent = sh })
			end
			uprights[i] = { ic = ic, sh = sh, sc = sc, base = (i - 1) * seg }
			ic.Rotation = -(i - 1) * seg
			if sh then
				sh.Rotation = -(i - 1) * seg
			end
		end
	end
	if S.texture and S.texture.image and S.texture.image ~= "" then -- studs on the slices
		local st = make("ImageLabel", {
			Name = "Studs",
			BackgroundTransparency = 1,
			Image = S.texture.image,
			ScaleType = Enum.ScaleType.Tile,
			TileSize = UDim2.fromOffset(S.texture.tile, S.texture.tile),
			ImageTransparency = 0.6,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 16,
			Parent = rotor,
		})
		corner(st, UDim.new(0.5, 0))
	end
	do -- white lines between the slices
		for k = 0, n - 1 do
			local hold = make("Frame", {
				Name = "Line" .. k,
				Size = UDim2.fromScale(1, 1),
				Rotation = k * seg + seg / 2,
				BackgroundTransparency = 1,
				ZIndex = 17,
				Parent = rotor,
			})
			make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0),
				Size = UDim2.fromScale(0.014, 0.5),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.1,
				BorderSizePixel = 0,
				ZIndex = 17,
				Parent = hold,
			})
		end
	end
	if G.ring and A.ring and A.ring ~= "" then -- the gear ring turns with the slices
		make("ImageLabel", {
			Name = "Ring",
			BackgroundTransparency = 1,
			Image = A.ring,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(G.ring / dd, G.ring / dd),
			ZIndex = 19,
			Parent = rotor,
		})
	end
	-- the machine body over the slices (its window is a hole)
	local bodyArt = A.body or A.frame
	local bodyImg: ImageLabel? = nil
	if bodyArt and bodyArt ~= "" then
		bodyImg = img("Body", bodyArt, 0.5, 0.5, 1, G.aspect, if G.ring then 13 else 19)
	end
	local hub = make("Frame", {
		Name = "Hub",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(dx, dy),
		Size = UDim2.fromScale((G.hub or 0.065) / G.aspect, G.hub or 0.065),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 23,
		Parent = M,
	})
	corner(hub, UDim.new(0.5, 0))
	grad(hub, Color3.fromRGB(255, 110, 110), Color3.fromRGB(200, 10, 30))
	stroke(hub, 3, S.color.ink, 0, true)
	-- pointer / flag
	local pointer: GuiObject? = nil
	if G.pointer and A.pointer and A.pointer ~= "" then
		local px, py, ph = table.unpack(G.pointer)
		if hero then
			py = hero[4]
		end
		pointer = img("Pointer", A.pointer, px, py, ph, 0.97, 24)
	elseif G.pointer then
		local px, py, ph = table.unpack(G.pointer)
		pointer = img(
			"Pointer",
			(S.texture and S.texture.machines and S.texture.machines.bot and S.texture.machines.bot.pointer) or "",
			px,
			py,
			ph,
			0.97,
			22
		)
	end
	if G.flag and A.flag and A.flag ~= "" then
		local fx, fy, fh = table.unpack(G.flag)
		local f = img("Flag", A.flag, fx, fy, fh, 0.693, 22)
		f.AnchorPoint = Vector2.new(0.2, 1) -- the pole tip is at 20% of the picture width, at the bottom
		pointer = f
	end
	local pointerRest = if pointer then pointer.Rotation else 0
	-- style parts
	local lever: Frame? = nil
	local leverImg: ImageLabel? = nil
	local blink: ImageLabel? = nil
	local crank: Frame? = nil
	local crankArm: ImageLabel? = nil
	local crankAngle = 0
	local knob: ImageLabel? = nil
	local caps = {}
	if G.lever then
		if G.leverArm then -- the red block that holds the lever to the wheel
			local ax, ay, aw, ah = table.unpack(G.leverArm)
			local arm = make("Frame", {
				Name = "LeverArm",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(ax, ay),
				Size = UDim2.fromScale(aw, ah),
				ZIndex = 17,
				Parent = M,
			})
			block(arm, Color3.fromRGB(235, 30, 45), 6, 3)
		end
		local lx, ly, lh = table.unpack(G.lever)
		-- the lever turns round its socket: a holder twice its height, centred on the socket
		lever = make("Frame", {
			Name = "Lever",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(lx, ly),
			Size = UDim2.fromScale(lh * 0.388 / G.aspect, lh * 2),
			BackgroundTransparency = 1,
			ZIndex = 18,
			Parent = M,
		}) :: Frame
		leverImg = make("ImageLabel", {
			Name = "Stick",
			BackgroundTransparency = 1,
			Image = A.lever or "",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 0.5),
			ZIndex = 18,
			Parent = lever,
		}) :: ImageLabel
		if G.blink then
			local bx, by, bw = table.unpack(G.blink)
			blink = make("ImageLabel", {
				Name = "Blink",
				BackgroundTransparency = 1,
				Image = A.blink or "",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(bx, by),
				Size = UDim2.fromScale(bw / G.aspect, bw / 2.068),
				ZIndex = 20,
				Visible = false,
				Parent = M,
			}) :: ImageLabel
		end
	elseif style == "gear" then
		local cx, cy, cw = table.unpack(G.crank)
		-- Claude 2026-12-08 (owner: the crank "หมุนแปลกๆ"): the crank picture is a SIDE view (axle points out of the
		-- machine), so spinning it flat looked wrong. Now the hub stays still and the arm swings round the axle:
		-- its height follows cos(angle) and it flips above the axle for the back half of the turn (shaded darker).
		crank = make("Frame", {
			Name = "Crank",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(cx, cy),
			Size = UDim2.fromScale(cw * 1.72 / G.aspect, cw * 1.72),
			BackgroundTransparency = 1,
			ZIndex = 19,
			Parent = M,
		}) :: Frame
		crankArm = make("ImageLabel", {
			Name = "Arm",
			BackgroundTransparency = 1,
			Image = A.crank or "",
			AnchorPoint = Vector2.new(0.14, CRANK_HUB_Y),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.58, 0.58 / 1.369),
			ZIndex = 19,
			Parent = crank,
		}) :: ImageLabel
		make("ImageLabel", { -- the hub (left 27% of the picture) never squashes
			Name = "Hub",
			BackgroundTransparency = 1,
			Image = A.crank or "",
			ImageRectOffset = Vector2.new(0, 0),
			ImageRectSize = Vector2.new(CRANK_PX.X * 0.27, CRANK_PX.Y),
			AnchorPoint = Vector2.new(0.14 / 0.27, CRANK_HUB_Y),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.58 * 0.27, 0.58 / 1.369),
			ZIndex = 20,
			Parent = crank,
		})
	elseif style == "gacha" then
		local kx, ky, kd = table.unpack(G.knob)
		knob = img("Knob", A.knob, kx, ky, kd, 1, 21)
		local capColors = {
			Color3.fromRGB(255, 60, 60),
			Color3.fromRGB(255, 200, 0),
			Color3.fromRGB(190, 80, 255),
			Color3.fromRGB(255, 140, 0),
			Color3.fromRGB(60, 220, 60),
			Color3.fromRGB(40, 150, 255),
		}
		for i, c in G.caps do
			local cp = img("Capsule" .. i, A.capsule, c[1], c[2], 0.1, 0.96, 18)
			cp.ImageColor3 = capColors[(i - 1) % #capColors + 1]
			cp.Rotation = (i * 37) % 40 - 20
			caps[i] = { img = cp, home = cp.Position }
			K.bob(cp, 2, 1.4 + i * 0.13)
		end
	end
	-- right side: SPIN, spins left, MEGA CHEST meter
	local side = make("Frame", {
		Name = "Side",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(0.97, 0.5),
		Size = UDim2.fromScale(G.side or 0.42, 0.86),
		BackgroundTransparency = 1,
		ZIndex = 12,
		Parent = body,
	})
	local spin = K.button(side, "Spin", o.spinText or "SPIN", UDim2.fromScale(1, 0.34), "money")
	spin.Position = UDim2.fromScale(0, 0.04)
	K.shine(spin:FindFirstChild("Face") :: GuiObject, 2.5)
	do -- Claude 2026-12-08 (owner: "ไม่สมส่วน"): SPIN fills its button like the concept, not a small word in a big block
		local lbl = spin:FindFirstChild("Label", true) :: TextLabel?
		if lbl then
			lbl.Size = UDim2.fromScale(0.8, 0.6)
			lbl.Position = UDim2.fromScale(0.5, 0.43)
			local c = lbl:FindFirstChildOfClass("UITextSizeConstraint")
			if c then
				c.MaxTextSize = 140
			end
		end
	end
	local spinsLeft = o.spinsLeft
	local maxTokens = math.clamp(o.spinsLeft or 3, 1, 5)
	local leftLabel: TextLabel? = nil
	local tokens = {}
	if style == "gear" then -- coins, one per spin
		for i = 1, maxTokens do
			local t = make("Frame", {
				Name = "Token" .. i,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5 + (i - (maxTokens + 1) / 2) * 0.22, 0.47),
				Size = UDim2.fromScale(0.16, 0.16),
				SizeConstraint = Enum.SizeConstraint.RelativeXX,
				BackgroundColor3 = Color3.new(1, 1, 1),
				ZIndex = 14,
				Parent = side,
			})
			corner(t, UDim.new(0.5, 0))
			stroke(t, 3, S.color.ink, 0, true)
			local inner = make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(0.62, 0.62),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.6,
				ZIndex = 15,
				Parent = t,
			})
			corner(inner, UDim.new(0.5, 0))
			tokens[i] = t
		end
	else
		local pill = make("Frame", {
			Name = "Left",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.385),
			Size = UDim2.fromScale(0.56, 0.13),
			BackgroundColor3 = Color3.new(1, 1, 1),
			ZIndex = 16,
			Parent = side,
		})
		corner(pill, UDim.new(0.5, 0))
		stroke(pill, 3, S.color.ink, 0, true)
		local l = K.label(pill, "", UDim2.fromScale(0.86, 0.8), "head", S.color.ink)
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Position = UDim2.fromScale(0.5, 0.5)
		l.ZIndex = 17
		local lc = l:FindFirstChildOfClass("UITextSizeConstraint")
		if lc then
			lc.MaxTextSize = 70
		end
		local ks = l:FindFirstChild("KitStroke") :: UIStroke?
		if ks then
			ks.Enabled = false
		end
		leftLabel = l
	end
	local function showLeft()
		if leftLabel then
			leftLabel.Text = if spinsLeft then tostring(spinsLeft) .. " left" else "FREE"
		end
		for i, t in tokens do
			local on = spinsLeft == nil or i <= spinsLeft
			local og = t:FindFirstChildOfClass("UIGradient")
			if og then
				og:Destroy()
			end
			grad(
				t,
				if on then Color3.fromRGB(255, 235, 70) else Color3.fromRGB(200, 205, 215),
				if on then Color3.fromRGB(240, 160, 0) else Color3.fromRGB(140, 145, 160)
			)
		end
	end
	showLeft()
	-- MEGA CHEST meter
	local P = o.progress or { value = 0, max = 5, text = "MEGA CHEST" }
	P.value = P.value or 0
	P.max = P.max or 5
	local ptitle = K.label(side, P.text or "MEGA CHEST", UDim2.fromScale(0.9, 0.1), "head", S.color.buttonText)
	ptitle.AnchorPoint = Vector2.new(0.5, 0.5)
	ptitle.Position = UDim2.fromScale(0.45, if style == "gear" then 0.6 else 0.58)
	ptitle.ZIndex = 14
	local chest = K.icon(side, P.icon or "", UDim2.fromScale(0.24, 0.24))
	chest.SizeConstraint = Enum.SizeConstraint.RelativeXX
	chest.AnchorPoint = Vector2.new(0.5, 0.5)
	chest.Position = UDim2.fromScale(if style == "gear" then 0.7 else 0.88, if style == "gear" then 0.8 else 0.73)
	chest.ZIndex = 15
	if style == "gear" then
		chest.Size = UDim2.fromScale(0.4, 0.4)
	end
	local cells = {}
	local fill: Frame? = nil
	if style == "bot" or style == "big" then -- a row of studs
		for i = 1, P.max do
			local c = make("Frame", {
				Name = "Stud" .. i,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.08 + (i - 1) * 0.15, 0.735),
				Size = UDim2.fromScale(0.13, 0.13),
				SizeConstraint = Enum.SizeConstraint.RelativeXX,
				ZIndex = 14,
				Parent = side,
			})
			block(c, Color3.new(1, 1, 1), UDim.new(0.5, 0), 3)
			cells[i] = c
		end
	elseif style == "gear" then -- a brick tower that grows
		for i = 1, P.max do
			local c = make("Frame", {
				Name = "Brick" .. i,
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.fromScale(0.25, 0.99 - (i - 1) * 0.065),
				Size = UDim2.fromScale(0.3, 0.07),
				ZIndex = 14 + i,
				Parent = side,
			})
			block(c, Color3.new(1, 1, 1), 4, 3)
			cells[i] = c
		end
	else -- a bar
		local bar = make("Frame", {
			Name = "Bar",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0, 0.735),
			Size = UDim2.fromScale(0.78, 0.08),
			BackgroundColor3 = Color3.fromRGB(200, 235, 255),
			ZIndex = 14,
			Parent = side,
		})
		corner(bar, UDim.new(0.5, 0))
		stroke(bar, 3, S.color.ink, 0, true)
		local f = make("Frame", {
			Name = "Fill",
			Size = UDim2.fromScale(0, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			ZIndex = 15,
			Parent = bar,
		})
		corner(f, UDim.new(0.5, 0))
		grad(f, Color3.fromRGB(255, 240, 80), Color3.fromRGB(255, 190, 0))
		fill = f
	end
	local function showProgress(animate: boolean?)
		for i, c in cells do
			local on = i <= P.value
			local face = c:FindFirstChild("Face") or c
			local g = face:FindFirstChildOfClass("UIGradient")
			if g then
				local top = if on then Color3.fromRGB(255, 235, 60) else Color3.fromRGB(200, 230, 255)
				local bot = if on then Color3.fromRGB(255, 170, 0) else Color3.fromRGB(150, 200, 240)
				g.Color = ColorSequence.new(top, bot)
			end
			if animate and i == P.value then
				K.punch(c, 1.35)
			end
		end
		if fill then
			tw(
				fill,
				if animate then 0.35 else 0,
				{ Size = UDim2.fromScale(math.clamp(P.value / P.max, 0, 1), 1) },
				Enum.EasingStyle.Back
			)
		end
	end
	showProgress()
	K.bob(chest, 3, 1.6)
	-- idle life
	local busy = false
	task.spawn(function()
		while M.Parent do
			task.wait(2.6 + math.random() * 2)
			if blink and not busy then
				blink.Visible = true
				task.wait(0.14)
				blink.Visible = false
			end
		end
	end)
	local function pickRandom(): number
		local total = 0
		for _, p in prizes do
			total += p.weight or 1
		end
		local r = math.random() * total
		for i, p in prizes do
			r -= p.weight or 1
			if r <= 0 then
				return i
			end
		end
		return n
	end
	local function popCapsule(i: number, done: () -> ())
		-- gacha: a capsule in the winning colour drops out of the chute, wobbles, opens with a "?"
		local cx, cy = table.unpack(G.chute)
		local col = if typeof(prizes[i].color) == "Color3" then vivid(prizes[i].color, 1.15, 1.1) else S.color.money
		local cp = img("Prize", A.capsule, cx, cy - 0.05, 0.01, 0.96, 24)
		cp.ImageColor3 = col
		tw(
			cp,
			0.35,
			{ Size = UDim2.fromScale(0.16 * 0.96 / G.aspect, 0.16), Position = UDim2.fromScale(cx, cy) },
			Enum.EasingStyle.Back
		)
		task.wait(0.4)
		for k = 1, 3 do
			tw(cp, 0.08, { Rotation = if k % 2 == 1 then 14 else -14 })
			task.wait(0.09)
		end
		tw(cp, 0.08, { Rotation = 0 })
		task.wait(0.12)
		cp.Image = A.open or cp.Image
		cp.Size = UDim2.fromScale(0.18 * 0.734 / G.aspect, 0.18)
		K.punch(cp, 1.3)
		K.burst(cp, { spread = 90, count = 12, color = col })
		K.play("Burst")
		task.wait(0.45)
		done()
		task.delay(1.2, function()
			tw(cp, 0.25, { ImageTransparency = 1 })
			task.wait(0.3)
			cp:Destroy()
		end)
	end
	-- the prize under the pointer stands out (bigger, gently breathing); nil = none
	local focusStop: (() -> ())? = nil
	local function focus(idx: number?)
		if focusStop then
			focusStop()
			focusStop = nil
		end
		for j, u in uprights do
			if j ~= idx then
				tw(u.sc, 0.15, { Scale = 1 })
			end
		end
		local u = idx and uprights[idx]
		if u then
			tw(u.sc, 0.35, { Scale = 1.12 }, Enum.EasingStyle.Back)
			local alive = true
			focusStop = function()
				alive = false
			end
			task.delay(0.36, function() -- breathe 1.12 .. 1.15 until the next spin
				local t0 = os.clock()
				while alive and u.ic.Parent do
					u.sc.Scale = 1.12 + 0.015 * (1 - math.cos((os.clock() - t0) * 2 * math.pi / 1.1))
					task.wait()
				end
			end)
		end
	end
	focus(1)
	function win.Spin()
		if busy or n == 0 then
			return
		end
		if spinsLeft and spinsLeft <= 0 then
			K.shake(spin)
			K.toast("No spins left!", "bad")
			return
		end
		if spinsLeft then
			spinsLeft -= 1
			showLeft()
		end
		busy = true
		K.setKind(spin, "off")
		K.punch(M, 1.04)
		if leverImg then
			-- Claude 2026-12-08 (owner: "คันโยกตอนกด spin มันต้องโยกลงไหม"): a real slot pull. The stick swings toward the
			-- camera and down past its socket (it shortens, flips under the socket, then springs back up); the old 55 degree
			-- side tilt was hard to see.
			local v = Instance.new("NumberValue")
			v.Changed:Connect(function(deg)
				setLever(leverImg :: ImageLabel, deg)
			end)
			local down = TweenService:Create(
				v,
				TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Value = 165 }
			)
			down:Play()
			down.Completed:Once(function()
				task.wait(0.12)
				local up = TweenService:Create(
					v,
					TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
					{ Value = 0 }
				)
				up:Play()
				up.Completed:Once(function()
					v:Destroy()
				end)
			end)
		end
		if blink then
			blink.Visible = true
		end
		local i = if o.pick then o.pick() else pickRandom()
		focus(nil)
		local cur = rotor.Rotation
		local want = (-(i - 1) * seg) % 360
		local jitter = (math.random() - 0.5) * seg * 0.5
		local target = cur + 360 * 5 + ((want - cur % 360) % 360) + jitter
		local v = Instance.new("NumberValue")
		v.Value = cur
		local lastSlice = math.floor((cur + seg / 2) / seg)
		local k0 = if knob then knob.Rotation else 0
		local c0 = crankAngle
		v.Changed:Connect(function(x)
			rotor.Rotation = x
			for _, u in uprights do
				local r = -(u.base + x)
				u.ic.Rotation = r
				if u.sh then
					u.sh.Rotation = r
				end
			end
			if knob then
				knob.Rotation = k0 + (x - cur) * 0.6
			end
			if crankArm then
				crankAngle = c0 + (x - cur) * 1.5
				setCrank(crankArm, crankAngle)
			end
			local s = math.floor((x + seg / 2) / seg)
			if s ~= lastSlice then
				lastSlice = s
				K.play("Tick")
				local u = uprights[-s % n + 1] -- the prize passing the pointer pops
				if u then
					u.sc.Scale = 1.14
					tw(u.sc, 0.18, { Scale = 1 })
				end
				if pointer then
					pointer.Rotation = pointerRest - 18
					tw(pointer, 0.14, { Rotation = pointerRest }, Enum.EasingStyle.Back)
				end
				for _, c in caps do -- capsules rattle
					c.img.Position = c.home
						+ UDim2.fromScale((math.random() - 0.5) * 0.03, (math.random() - 0.5) * 0.025)
				end
			end
		end)
		local t = tw(v, 4.4, { Value = target }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
		t.Completed:Once(function()
			v:Destroy()
			for _, c in caps do
				tw(c.img, 0.2, { Position = c.home })
			end
			local wg = wedges[i]
			if wg then
				local c0w = wg.ImageColor3
				task.spawn(function()
					for _ = 1, 3 do
						wg.ImageColor3 = Color3.new(1, 1, 1)
						task.wait(0.09)
						wg.ImageColor3 = c0w
						task.wait(0.09)
					end
				end)
			end
			K.burst(pointer or hub, { spread = 110, count = 12 })
			K.punch(M, 1.05)
			focus(i)
			P.value += 1
			showProgress(true)
			local function finish()
				busy = false
				K.setKind(spin, "money")
				if blink then
					task.delay(0.8, function()
						blink.Visible = false
					end)
				end
				if o.onResult then
					o.onResult(i, prizes[i])
				end
				if P.value >= P.max then
					task.delay(2.8, function()
						P.value = 0
						showProgress()
						if P.onFull then
							P.onFull()
						end
					end)
				end
			end
			if style == "gacha" and A.capsule and A.capsule ~= "" then
				task.spawn(popCapsule, i, finish)
			else
				finish()
			end
		end)
	end
	spin.Activated:Connect(win.Spin)
	function win.SetSpins(k: number)
		spinsLeft = k
		showLeft()
	end
	function win.SetProgress(value: number)
		P.value = value
		showProgress()
	end
	win.Machine = M
	win.Stagger = { M, side }
	return win
end
----------------------------------------------------------------------
-- HUD pieces
----------------------------------------------------------------------
function K.icon(parent: Instance?, image: string, size: UDim2): ImageLabel
	return make("ImageLabel", {
		Name = "Icon",
		BackgroundTransparency = 1,
		Image = image or "",
		ScaleType = Enum.ScaleType.Fit,
		Size = size,
		Parent = parent,
	}) :: ImageLabel
end
function K.fmt(n: number): string
	local s = tostring(math.floor(math.abs(n)))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then
		out = out:sub(2)
	end
	return (if n < 0 then "-" else "") .. out
end
-- 12100 -> "12.1K", 3400000 -> "3.4M", 2000 -> "2K"
function K.short(n: number): string
	local a = math.abs(n)
	local units = { { 1e15, "Qa" }, { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }
	for _, u in units do
		if a >= u[1] then
			local t = string.format("%.2f", math.floor(a / u[1] * 100) / 100):gsub("0+$", ""):gsub("%.$", "") -- 12.10K -> 12.1K
			return (if n < 0 then "-" else "") .. t .. u[2]
		end
	end
	return tostring(math.floor(n))
end
-- the money counter (bottom-left by default): returns set(n)
function K.money(gui: ScreenGui, o: any?): any
	local p = o or {}
	local box = make("Frame", {
		Name = "Money",
		AnchorPoint = p.anchor or Vector2.new(0, 1),
		Position = p.position or UDim2.new(0, 16, 1, -16),
		Size = UDim2.fromScale(0.2, 0.075),
		BackgroundTransparency = 1,
		ZIndex = 5,
		Parent = gui,
	}) :: Frame
	make("UIAspectRatioConstraint", { AspectRatio = 4, Parent = box })
	if S.hud.moneyPanel then
		local bg = make("Frame", { Name = "Back", Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = box })
		K.panel(bg, 999)
	end
	local ic = K.icon(box, p.icon or (S.icon and S.icon.Money) or "", UDim2.fromScale(0.9, 0.9))
	ic.AnchorPoint = Vector2.new(0, 0.5)
	ic.Position = UDim2.fromScale(0.03, 0.5)
	ic.SizeConstraint = Enum.SizeConstraint.RelativeYY
	ic.ZIndex = 6
	local t =
		K.label(box, (p.prefix or "") .. "0", UDim2.fromScale(0.72, 0.8), "title", S.hud.moneyColor or S.color.money)
	t.AnchorPoint = Vector2.new(0, 0.5)
	t.Position = UDim2.fromScale(0.26, 0.5)
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.ZIndex = 6
	local pop = make("UIScale", { Parent = t }) :: UIScale
	local shown = 0
	local counting: thread? = nil
	local function write(x: number)
		t.Text = (p.prefix or "") .. (if p.short then K.short(x) else K.fmt(x))
	end
	-- returns set(n) and the box (a target for K.fly)
	return function(n: number)
		local from = shown
		shown = n
		if n > from then
			pop.Scale = 1.15
			tw(pop, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		end
		-- Counted by a thread, not a tween on a NumberValue that nothing holds (MISTAKE 30).
		if counting then
			task.cancel(counting)
		end
		counting = task.spawn(function()
			local start = os.clock()
			repeat
				task.wait()
				local a = math.min((os.clock() - start) / 0.4, 1)
				write(from + (n - from) * a)
			until a == 1
			write(n)
		end)
	end,
		box
end
-- a side tile (icon + caption, a red dot for "new"): slot 1.. goes down the left side in S.hud.tileCols columns
function K.tile(gui: ScreenGui, name: string, o: any): (TextButton, (boolean) -> ())
	local slot = (o.slot or 1) - 1
	local cols = S.hud.tileCols
	local size = S.hud.tileSize
	local span = o.span or 1 -- 2 = a wide tile over two columns (start it in column 1)
	local gapY = S.hud.tileGapY or 1.5
	-- (size = part of the screen height, so tiles stay square on every screen; column 2.. is placed below)
	local b = make("TextButton", {
		Name = name,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 5,
		Parent = gui,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 14, (S.hud.tileTop or 0.36) + math.floor(slot / cols) * (size * gapY), 0),
		Size = if span > 1 then UDim2.new(size * span, 10 * (span - 1), size, 0) else UDim2.fromScale(size, size),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
	}) :: TextButton
	if o.col and o.col > 1 then -- column 2.. beside the first, as far apart as the rows are (o.col = 2 for a 2 x N grid)
		local function nudge()
			local step = b.AbsoluteSize.X * gapY
			b.Position = UDim2.new(UDim.new(0, 14 + (o.col - 1) * step), b.Position.Y)
		end
		b:GetPropertyChangedSignal("AbsoluteSize"):Connect(nudge)
		nudge()
	end
	if o.color then -- a coloured block tile (o.color = Color3 or "rainbow")
		block(b, o.color, S.hud.tileCorner, S.hud.tileStroke or S.panel.stroke)
	else
		K.panel(b, S.hud.tileCorner)
	end
	local inside = S.hud.captionInside
	-- Claude 2026-12-08 (owner: icon size "ไม่สมส่วน กับ background"): the icon fills about 60% of the tile and sits
	-- above the caption instead of under it; a wide tile puts the icon on the left and the caption beside it.
	local iconS = if inside then (S.hud.tileIcon or 0.68) else 0.78
	local ic = K.icon(b, o.icon or "", UDim2.fromScale(iconS, iconS))
	ic.SizeConstraint = Enum.SizeConstraint.RelativeYY
	ic.AnchorPoint = Vector2.new(0.5, 0.5)
	ic.Position = UDim2.fromScale(0.5, if inside then (S.hud.tileIconY or 0.37) else 0.45)
	ic.ZIndex = 6
	local cap = K.label(
		b,
		o.caption or name,
		UDim2.fromScale(if inside then 0.9 else 1.3, if inside then 0.25 else 0.32),
		if inside then "head" else "small",
		if inside then S.color.buttonText else S.color.text
	)
	cap.AnchorPoint = Vector2.new(0.5, 0.5)
	cap.Position = UDim2.fromScale(0.5, if inside then 0.8 else 0.98)
	cap.ZIndex = 7
	if inside and span > 1 then
		local wideS = S.hud.tileIconWide or 0.84
		ic.Size = UDim2.fromScale(wideS, wideS)
		ic.Position = UDim2.fromScale(0.5 / span, 0.46)
		cap.AnchorPoint = Vector2.new(0, 0.5)
		cap.Position = UDim2.fromScale(0.96 / span + 0.02, 0.48)
		cap.Size = UDim2.fromScale(1 - 0.96 / span - 0.05, 0.62)
		cap.TextXAlignment = Enum.TextXAlignment.Left
	end
	-- Claude 2026-12-08 (owner: HUD tiles "ทำให้เด่น"): the same pop recipe as the wheel and shop - a pale light-ray
	-- burst turning slowly behind the icon (pass ink icons as o.icon), icon above it. o.burst = false turns it off.
	local burstArt = if o.burst == false
		then nil
		else (
			o.burst
			or (
				S.texture
				and (
					S.texture.burst or (S.texture.machines and S.texture.machines.big and S.texture.machines.big.burst)
				)
			)
		)
	if burstArt and burstArt ~= "" then
		local bs = math.min(ic.Size.X.Scale * 1.3, 0.9) -- stays inside the tile (1.6 spilled past the edges)
		local br = make("ImageLabel", {
			Name = "Burst",
			BackgroundTransparency = 1,
			Image = burstArt,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = ic.Position,
			Size = UDim2.fromScale(bs, bs),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			ImageTransparency = 0,
			ZIndex = 6,
			Parent = b,
		})
		ic.ZIndex = 7
		local spin = TweenService:Create(
			br,
			TweenInfo.new(24, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1),
			{ Rotation = 360 }
		)
		spin:Play()
	end
	local dot = make("Frame", {
		Name = "Dot",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.9, 0.1),
		Size = UDim2.fromScale(0.26, 0.26),
		BackgroundColor3 = S.color.bad,
		Visible = false,
		ZIndex = 8,
		Parent = b,
	})
	corner(dot, UDim.new(0.5, 0))
	stroke(dot, 2, S.color.ink, 0, true)
	local feel = make("UIScale", { Parent = b }) :: UIScale
	-- Claude 2026-12-08: hover = grow + tilt + icon hop, click = punch, a light sweep now and then, the red dot breathes
	b.MouseEnter:Connect(function()
		K.play("Hover", nil, 0.3)
		tw(feel, 0.12, { Scale = 1.08 })
		tw(b, 0.12, { Rotation = -3 })
		tw(ic, 0.15, { Rotation = 8 }, Enum.EasingStyle.Back)
	end)
	b.MouseLeave:Connect(function()
		tw(feel, 0.12, { Scale = 1 })
		tw(b, 0.12, { Rotation = 0 })
		tw(ic, 0.15, { Rotation = 0 })
	end)
	b.Activated:Connect(function()
		K.play("Click")
		K.punch(ic, 1.25)
		if o.onClick then
			o.onClick(b)
		end
	end)
	if o.color and S.hud.tileShine ~= false then
		K.shine(b, S.hud.tileShine or 5, (o.slot or 1) * 0.35)
	end
	K.pulse(dot, 0.18, 0.8)
	-- second column: shift right by one tile width (+ gap) once the tile knows its size
	local col = slot % cols
	if col > 0 then
		local function place()
			b.Position = UDim2.new(
				0,
				14 + col * (b.AbsoluteSize.X + 10),
				(S.hud.tileTop or 0.36) + math.floor(slot / cols) * (size * gapY),
				0
			)
		end
		b:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
		task.defer(place)
	end
	return b, function(on: boolean)
		dot.Visible = on
	end
end
-- a top-right pill (timer, daily, event): index 1.. goes down; returns the label
function K.pill(gui: ScreenGui, name: string, o: any): TextLabel
	local i = (o.index or 1) - 1
	local f = make("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0.02 + i * 0.075, 0),
		Size = UDim2.fromScale(0.22, 0.06),
		ZIndex = 5,
		Parent = gui,
	}) :: Frame
	make("UIAspectRatioConstraint", { AspectRatio = 4.2, Parent = f })
	K.panel(f, 999)
	local x = 0.06
	if o.icon then
		local ic = K.icon(f, o.icon, UDim2.fromScale(0.85, 0.85))
		ic.AnchorPoint = Vector2.new(0, 0.5)
		ic.Position = UDim2.fromScale(0.03, 0.5)
		ic.SizeConstraint = Enum.SizeConstraint.RelativeYY
		ic.ZIndex = 6
		x = 0.25
	end
	local t = K.label(f, o.text or "", UDim2.fromScale(0.95 - x, 0.72), "body", o.color)
	t.AnchorPoint = Vector2.new(0, 0.5)
	t.Position = UDim2.fromScale(x, 0.5)
	t.ZIndex = 6
	return t
end
-- a floating shop icon down the right side (no panel): spinning dark rays behind, caption under, a price badge
-- o = { icon, caption, index, badge = "1" (text next to the Robux sign; nil = none), onClick }
function K.float(gui: ScreenGui, name: string, o: any): TextButton
	local i = (o.index or 1) - 1
	local size = S.hud.floatSize or 0.13
	local b = make("TextButton", {
		Name = name,
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0.17 + i * size * 1.18, 0),
		Size = UDim2.fromScale(size * 1.05, size),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		ZIndex = 5,
		Parent = gui,
	}) :: TextButton
	-- Claude 2026-12-08 (owner: "icon ฝั่งนี้ยังไม่สวย"): like the clip the icon is BIG (0.86) over wide dark rays and a
	-- dark glow, the caption overlaps the icon's foot, the price badge sits on the icon's top-right; icon bobs and rocks.
	-- Claude 2026-12-08 float v2 (owner: "icon พวกนี้จืดไป ไม่เด่น"): the dark shade/rays made them washed out. Now a
	-- glow in the offer's own colour (o.color) + slow light rays + a pale burst behind an ink-outlined icon (o.sticker),
	-- a chunky green price pill with an ink edge, and a hop every few seconds. o.burst = image (default: skin burst).
	local T = S.texture or {}
	local col = o.color or S.color.money
	if T.glow and T.glow ~= "" then
		make("ImageLabel", {
			Name = "Glow",
			BackgroundTransparency = 1,
			Image = T.glow,
			ImageColor3 = vivid(col, 1.1, 1.1),
			ImageTransparency = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.42),
			Size = UDim2.fromScale(1.3, 1.3),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			ZIndex = 1,
			Parent = b,
		})
	end
	local raysId = if T.raysLight and T.raysLight ~= "" then T.raysLight else T.rays
	if raysId and raysId ~= "" then
		local rays = make("ImageLabel", {
			Name = "Rays",
			BackgroundTransparency = 1,
			Image = raysId,
			ImageColor3 = lighten(col, 0.25),
			ImageTransparency = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.42),
			Size = UDim2.fromScale(1.5, 1.5),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			ZIndex = 2,
			Parent = b,
		}) :: ImageLabel
		K.spin(rays, 18)
	end
	local burstId = o.burst or T.burst or (T.machines and T.machines.big and T.machines.big.burst)
	if burstId and burstId ~= "" then
		make("ImageLabel", {
			Name = "Burst",
			BackgroundTransparency = 1,
			Image = burstId,
			ImageTransparency = 0.15,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.42),
			Size = UDim2.fromScale(0.8, 0.8),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			ZIndex = 3,
			Parent = b,
		})
	end
	local ic = K.icon(b, o.sticker or o.icon or "", UDim2.fromScale(0.86, 0.86))
	ic.SizeConstraint = Enum.SizeConstraint.RelativeYY
	ic.AnchorPoint = Vector2.new(0.5, 0.5)
	ic.Position = UDim2.fromScale(0.5, 0.4)
	ic.ZIndex = 6
	K.bob(ic, 3, 2.4)
	task.spawn(function() -- a slow rock left and right
		local ph = math.random() * 6
		while ic.Parent do
			ic.Rotation = math.sin(os.clock() * 1.7 + ph) * 6
			task.wait()
		end
	end)
	local cap = K.label(b, o.caption or name, UDim2.fromScale(1.2, 0.27), "head", S.color.buttonText)
	cap.AnchorPoint = Vector2.new(0.5, 0)
	cap.Position = UDim2.fromScale(0.5, 0.7)
	cap.ZIndex = 7
	local capStroke = cap:FindFirstChild("KitStroke") :: UIStroke?
	if capStroke then
		capStroke.Thickness = 3
	end
	if o.badge then -- Claude 2026-12-08 float v2: a green pill with an ink edge + gloss, white price (was bare green text)
		local pill = make("Frame", {
			Name = "Price",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1.08, -0.06),
			Size = UDim2.fromScale(0.52, 0.23),
			Rotation = 6,
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			ZIndex = 8,
			Parent = b,
		}) :: Frame
		corner(pill, UDim.new(0.5, 0))
		local pc = S.color.badge or S.color.good
		grad(pill, vivid(lighten(pc, 0.15), 1.1, 1.05), darken(pc, 0.2))
		stroke(pill, 3, S.color.ink, 0, true)
		local gloss = make("Frame", {
			Name = "Gloss",
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.7,
			BorderSizePixel = 0,
			Position = UDim2.fromScale(0.12, 0.1),
			Size = UDim2.fromScale(0.76, 0.3),
			ZIndex = 9,
			Parent = pill,
		})
		corner(gloss, UDim.new(0.5, 0))
		local bd = K.label(pill, K.ROBUX .. o.badge, UDim2.fromScale(0.86, 0.8), "head", Color3.new(1, 1, 1))
		bd.Name = "Text"
		bd.AnchorPoint = Vector2.new(0.5, 0.5)
		bd.Position = UDim2.fromScale(0.5, 0.5)
		bd.ZIndex = 10
		bd.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Heavy) -- has the Robux sign
		local bst = bd:FindFirstChild("KitStroke") :: UIStroke?
		if bst then
			bst.Thickness = 2.5
			bst.Color = S.color.ink
		end
		K.pulse(pill, 0.08, 1.2)
	end
	task.spawn(function() -- Claude 2026-12-08: a hop now and then so the offers catch the eye
		task.wait(1 + (o.index or 1) * 0.7)
		while ic.Parent do
			K.punch(ic, 1.16)
			task.wait(4.5 + math.random() * 2)
		end
	end)
	local feel = make("UIScale", { Parent = b }) :: UIScale
	b.MouseEnter:Connect(function()
		tw(feel, 0.12, { Scale = 1.1 })
	end)
	b.MouseLeave:Connect(function()
		tw(feel, 0.12, { Scale = 1 })
	end)
	b.Activated:Connect(function()
		K.play("Click")
		K.punch(ic, 1.25)
		if o.onClick then
			o.onClick(b)
		end
	end)
	return b
end

-- a short message under the top (kinds: "good", "bad", "money", "info")
local toastGui: ScreenGui? = nil
local function toastScreen(): ScreenGui
	if toastGui and toastGui.Parent then
		return toastGui
	end
	local g = K.screen("KitToasts", 50)
	local holder = make("Frame", {
		-- Claude 2026-12-08: top strip ABOVE the windows (at 0.14 it sat on every window's title bar, footage 39)
		Name = "Stack",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.008),
		Size = UDim2.fromScale(0.5, 0.1),
		BackgroundTransparency = 1,
		Parent = g,
	})
	make("UIListLayout", {
		Padding = UDim.new(0, 6),
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = holder,
	})
	toastGui = g
	return g
end
function K.toast(text: string, kind: string?)
	local g = toastScreen()
	local stack = g:FindFirstChild("Stack") :: Frame
	local shown = {} -- at most 2 at once (newest stay), so the stack never reaches the window bars
	for _, ch in stack:GetChildren() do
		if ch:IsA("Frame") then
			table.insert(shown, ch)
		end
	end
	table.sort(shown, function(x, y)
		return x.LayoutOrder < y.LayoutOrder
	end)
	for i = 1, #shown - 1 do
		shown[i]:Destroy()
	end
	local f = make(
		"Frame",
		{ Name = "Toast", Size = UDim2.fromScale(0.8, 0.46), LayoutOrder = os.clock() * 1000, Parent = stack }
	) :: Frame
	local c = if kind == "good"
		then S.color.good
		elseif kind == "bad" then S.color.bad
		elseif kind == "money" then S.color.money
		else S.color.text
	local strip = S.toast and S.toast.style == "strip"
	if strip then -- a soft coloured band that fades out to both sides, white text with a coloured edge
		f.BorderSizePixel = 0
		f.BackgroundColor3 = c
		make("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.25, 0.55),
				NumberSequenceKeypoint.new(0.75, 0.55),
				NumberSequenceKeypoint.new(1, 1),
			}),
			Parent = f,
		})
	else
		K.panel(f, 999)
	end
	local l = K.label(f, text, UDim2.fromScale(0.92, 0.72), "head", if strip then Color3.new(1, 1, 1) else c)
	if strip then
		local st = l:FindFirstChild("KitStroke") :: UIStroke?
		if st then
			st.Color = darken(c, 0.45)
		end
		l.TextColor3 = lighten(c, 0.55)
	end
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromScale(0.5, 0.5)
	local sc = make("UIScale", { Scale = 0.6, Parent = f }) :: UIScale
	tw(sc, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	K.play(if kind == "bad" then "Error" else "Toast")
	task.delay(2.6, function()
		local t = tw(sc, 0.2, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		t.Completed:Once(function()
			f:Destroy()
		end)
	end)
end
-- a full-width band across the top third (events: "IT'S RAINING!")
function K.banner(text: string, sub: string?, seconds: number?)
	local g = K.screen("KitBanner", 49)
	local band = make("Frame", {
		Name = "Band",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.28),
		Size = UDim2.new(1, 40, 0.13, 0),
		BackgroundColor3 = S.color.panel,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		Parent = g,
	}) :: Frame
	stroke(band, S.panel.stroke, S.color.accent, 0.2, true)
	local l = K.label(band, text, UDim2.fromScale(0.8, if sub then 0.58 else 0.8), "title", S.color.money)
	l.AnchorPoint = Vector2.new(0.5, 0)
	l.Position = UDim2.fromScale(0.5, 0.08)
	if sub then
		local s = K.label(band, sub, UDim2.fromScale(0.8, 0.28), "body")
		s.AnchorPoint = Vector2.new(0.5, 1)
		s.Position = UDim2.fromScale(0.5, 0.94)
	end
	band.Position = UDim2.fromScale(-0.6, 0.28)
	tw(band, 0.45, { Position = UDim2.fromScale(0.5, 0.28) }, Enum.EasingStyle.Back)
	K.play("Banner")
	task.delay(seconds or 3.5, function()
		local t =
			tw(band, 0.5, { Position = UDim2.fromScale(1.6, 0.28) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		t.Completed:Once(function()
			g:Destroy()
		end)
	end)
end

function K.screen(name: string, order: number?): ScreenGui
	local g = make("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = order or 10,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}) :: ScreenGui
	local pl = Players.LocalPlayer
	if pl then
		g.Parent = pl:WaitForChild("PlayerGui")
	end
	return g
end

K.use("Base")
return K
