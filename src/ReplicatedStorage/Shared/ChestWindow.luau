local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local K = require(ReplicatedStorage.Shared.KitUI)

local BURST = "rbxassetid://138752564928244" -- the light rays turning behind the reels (scripts/ASSETS.md)

local STRIP = 18 -- cells in a reel's strip; each is one reel high
local TARGET = 16 -- the cell the strip stops on
local NAVY = Color3.fromRGB(0, 31, 51) -- the lobby windows' navy (BannerWindow, LevelUpWindow)
local NAVY_DEEP = Color3.fromRGB(0, 18, 32)
local REEL = Color3.fromRGB(0, 16, 30)
local EDGE = Color3.fromRGB(11, 74, 110)
local INK = Color3.fromRGB(8, 8, 18)
local GOLD = Color3.fromRGB(255, 200, 0)
local GOLD_NEW = Color3.fromRGB(255, 243, 176) -- the pip of the level just reached
local PIP_OFF = Color3.fromRGB(0, 58, 90)
local SUB_COLOR = Color3.fromRGB(143, 208, 255) -- the line under a name: blue, the same for every result (owner, 2026-12-11)
local SOFT = Color3.fromRGB(188, 215, 234)
-- 1 to 2 results: violet; 3 to 4: pink; 5 to 6: gold. accent = edge and effects, ray = the turning light, top and
-- bottom = the colours of the title letters.
local LOOKS = {
	nice = {
		accent = Color3.fromRGB(122, 92, 255),
		ray = Color3.fromRGB(190, 150, 255),
		top = Color3.fromRGB(200, 245, 255),
		bottom = Color3.fromRGB(60, 150, 255),
		line = "Your gear got stronger",
	},
	rare = {
		accent = Color3.fromRGB(255, 95, 176),
		ray = Color3.fromRGB(255, 170, 220),
		top = Color3.fromRGB(255, 215, 240),
		bottom = Color3.fromRGB(255, 60, 160),
		line = "Upgrades piling up",
	},
	legendary = {
		accent = Color3.fromRGB(255, 197, 49),
		ray = Color3.fromRGB(255, 235, 140),
		top = Color3.fromRGB(255, 250, 190),
		bottom = Color3.fromRGB(255, 160, 0),
		line = "A hoard fit for a hero",
	},
}
local GLOW = { { 30, 0.88 }, { 20, 0.76 }, { 10, 0.5 } } -- outer glow strokes: thickness, transparency
local REEL_H = 0.55 -- a reel's height as a share of its column; with the column width of Show it is a square
local GAP = 0.03 -- space between columns, as a share of the holder's width

-- The treasure chest screen (stud-ui kit, DEVELOPMENT.md "UI"), redrawn 2026-12-16 in the navy of the lobby windows: a
-- big title over a board, one slot reel per result that spins and stops one after the other on the weapon or item
-- that was upgraded, with a burst at each stop, its name, its level and a row of pips. It only shows what the server
-- rolled (ChestService.Opened); it decides nothing. Used by ChestController.
--
--   local window = ChestWindow(gui, pool)       -- pool: icons to spin past, { "rbxassetid://..." }
--   window.Show(prizes, mine, onContinue)       -- prizes: { { icon, name, sub, evolved, level, max } }, mine: the opener
--   window.Skip()  -- finish the reveal at once; window.IsReady() -- true once every reel has stopped
--   window.Hide() · window.IsOpen()
return function(gui: ScreenGui, pool: { string })
	local win = {}

	-- Sounds (Config.Sound.Chest), made now and loaded at once so the first one is not late. They sit in SoundService,
	-- so the Settings SFX switch mutes them with the rest.
	local sounds: { [string]: Sound } = {}
	local list = {}
	for key, def in Config.Sound.Chest do
		local s = Instance.new("Sound")
		s.Name = "Chest" .. key
		s.SoundId, s.Volume = def[1], def[2]
		s.Parent = SoundService
		sounds[key] = s
		table.insert(list, s)
	end
	task.spawn(ContentProvider.PreloadAsync, ContentProvider, list)
	local function play(key: string, pitch: number?)
		sounds[key].PlaybackSpeed = pitch or 1
		SoundService:PlayLocalSound(sounds[key])
	end
	local function stopSpin()
		sounds.Spin:Stop()
	end
	-- No window frame and no close button (owner, 2026-12-11): only the board, over a dim wash that blocks clicks.
	local dim = K.make("Frame", {
		Name = "ChestDim",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
		Active = true,
		Visible = false,
		Parent = gui,
	})
	-- The light turns behind the board, in the colour of the tier.
	local rays = K.make("ImageLabel", {
		Name = "Rays",
		Image = BURST,
		BackgroundTransparency = 1,
		ImageTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.54),
		Size = UDim2.fromScale(1.9, 1.9),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		Visible = false,
		ZIndex = 2,
		Parent = gui,
	})
	K.spin(rays, 20)

	local board = K.make("Frame", {
		Name = "Board",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.56), -- the banner stands out above
		Size = UDim2.fromScale(0.94, 0.78),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 3,
		Parent = gui,
	})
	local ratio = K.make("UIAspectRatioConstraint", { AspectRatio = 1.2, Parent = board })
	local grow = K.make("UIScale", { Parent = board })
	local panel = K.make("Frame", {
		Name = "Panel",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.04,
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = board,
	}, {
		K.make("UICorner", { CornerRadius = UDim.new(0, 16) }),
		K.make("UIGradient", { Color = ColorSequence.new(NAVY, NAVY_DEEP), Rotation = 90 }),
	})
	local edge = K.make("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = Color3.new(1, 1, 1),
		Thickness = 3,
		Parent = panel,
	})
	local glows = {}
	for _, g in GLOW do
		table.insert(
			glows,
			K.make("UIStroke", {
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = Color3.new(1, 1, 1),
				Thickness = g[1],
				Transparency = g[2],
				Parent = panel,
			})
		)
	end
	local pulses = {} -- the tweens that breathe the glow

	-- The title stands over the top edge of the board: big letters with a coloured top and bottom and a thick ink edge,
	-- between two fading lines that end in a diamond. (The slanted banner is only for the lobby windows, owner, 2026-12-16.)
	local head = K.label(board, "", UDim2.fromScale(0.5, 0.17), "title", Color3.new(1, 1, 1))
	head.AnchorPoint, head.Position, head.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.005), 10
	local headConstraint = head:FindFirstChildOfClass("UITextSizeConstraint")
	if headConstraint then
		headConstraint.MaxTextSize = 120
	end
	local headStroke = head:FindFirstChild("KitStroke")
	if headStroke then
		headStroke.Thickness = 5
	end
	local oldGradient = head:FindFirstChild("KitTextGradient")
	if oldGradient then
		oldGradient:Destroy()
	end
	local headGradient = K.make("UIGradient", { Rotation = 90, Parent = head })
	local flanks = {} -- the line and the diamond on the left and on the right of the title
	for _, side in { -1, 1 } do
		local flank = K.make("Frame", {
			AnchorPoint = Vector2.new(if side < 0 then 1 else 0, 0.5),
			Size = UDim2.new(0.17, 0, 0, 5),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			ZIndex = 9,
			Parent = board,
		}, {
			K.make("UIGradient", {
				Transparency = if side < 0 then NumberSequence.new(1, 0) else NumberSequence.new(0, 1),
			}),
		})
		local diamond = K.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(18, 18),
			Rotation = 45,
			BackgroundColor3 = GOLD_NEW,
			BorderSizePixel = 0,
			ZIndex = 10,
			Parent = board,
		}, {
			K.make("UIStroke", { Color = INK, Thickness = 3 }),
		})
		table.insert(flanks, { line = flank, diamond = diamond, side = side })
	end
	local line = K.label(board, "", UDim2.fromScale(0.9, 0.05), "small", SOFT)
	line.AnchorPoint, line.Position, line.ZIndex = Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.095), 8

	local holder = K.make("Frame", {
		Name = "Reels",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.155),
		Size = UDim2.fromScale(0.94, 0.64),
		ZIndex = 5,
		Parent = board,
	})
	K.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Top,
		Padding = UDim.new(GAP, 0),
		Parent = holder,
	})

	local button = K.button(board, "Continue", "SKIP", UDim2.fromScale(0.3, 0.13), "money")
	button.AnchorPoint, button.Position, button.ZIndex = Vector2.new(0.5, 1), UDim2.fromScale(0.5, 0.965), 9

	local note = K.label(board, "", UDim2.fromScale(0.7, 0.08), "small", Color3.new(1, 1, 1))
	note.AnchorPoint, note.Position, note.ZIndex = Vector2.new(0.5, 1), UDim2.fromScale(0.5, 0.95), 9

	local ready = false
	local skip = false
	local token = 0 -- a new Show or a Hide drops the reveal that was running
	local onDone: (() -> ())? = nil
	local accent = LOOKS.nice.accent

	-- Waits, but returns at once on a skip or when this reveal has been replaced.
	local function pause(seconds: number, mine: number)
		local till = os.clock() + seconds
		while not skip and token == mine and os.clock() < till do
			task.wait()
		end
	end

	local function stopPulses()
		for _, tween in pulses do
			tween:Cancel()
		end
		table.clear(pulses)
	end

	-- The tier look: the edge, the glow round it (it breathes until the next Show or Hide) and the turning light.
	local function setLook(look)
		accent = look.accent
		edge.Color = look.accent
		stopPulses()
		for i, stroke in glows do
			stroke.Color = look.accent
			stroke.Transparency = GLOW[i][2]
			local tween = TweenService:Create(
				stroke,
				TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ Transparency = GLOW[i][2] + 0.12 }
			)
			tween:Play()
			table.insert(pulses, tween)
		end
		rays.ImageColor3, rays.ImageTransparency = look.ray, 0.5
	end

	local function clear()
		for _, child in holder:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
	end

	-- A ring and a few sparks at the middle of a reel when it stops. They live in the column, which does not clip.
	local function burst(col: Frame, centerY: number)
		local size = col.AbsoluteSize
		local ring = K.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, centerY),
			Size = UDim2.fromScale(0.5, 0.5),
			SizeConstraint = Enum.SizeConstraint.RelativeXX,
			BackgroundTransparency = 1,
			ZIndex = 11,
			Parent = col,
		}, {
			K.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		})
		local stroke = K.make("UIStroke", { Color = accent, Thickness = 6, Parent = ring })
		K.tween(ring, 0.6, { Size = UDim2.fromScale(1.7, 1.7) }, Enum.EasingStyle.Quart)
		K.tween(stroke, 0.6, { Transparency = 1, Thickness = 1 })
		task.delay(0.65, function()
			ring:Destroy()
		end)
		local colors = { Color3.new(1, 1, 1), accent, GOLD }
		for i = 1, 6 do
			local a = i / 6 * math.pi * 2 + math.random() * 0.5
			local r = size.X * (0.5 + math.random() * 0.2)
			local spark = K.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, centerY),
				Size = UDim2.fromOffset(12, 12),
				Rotation = 45,
				BackgroundColor3 = colors[i % 3 + 1],
				BorderSizePixel = 0,
				ZIndex = 11,
				Parent = col,
			})
			K.tween(spark, 0.7, {
				Position = UDim2.new(0.5, math.cos(a) * r, centerY, math.sin(a) * r),
				Rotation = 225,
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(4, 4),
			}, Enum.EasingStyle.Quart)
			task.delay(0.75, function()
				spark:Destroy()
			end)
		end
	end

	-- One column: the reel on top, then the name, the level and its pips.
	local function makeColumn(colW: number, reelH: number, prize)
		local col = K.make("Frame", {
			Name = "Column",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(colW, 1),
			ZIndex = 5,
			Parent = holder,
		})
		local reel = K.make("Frame", {
			Name = "Reel",
			Size = UDim2.fromScale(1, reelH),
			BackgroundColor3 = REEL,
			ClipsDescendants = true,
			ZIndex = 5,
			Parent = col,
		}, {
			K.make("UICorner", { CornerRadius = UDim.new(0, 12) }),
		})
		local reelStroke = K.make("UIStroke", {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = EDGE,
			Thickness = 3,
			Parent = reel,
		})
		-- the strip is STRIP reels high, so one cell fills the window at a time
		local strip = K.make("Frame", {
			Name = "Strip",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, STRIP),
			ZIndex = 6,
			Parent = reel,
		})
		local won
		for i = 1, STRIP do
			local cell = K.make("ImageLabel", {
				Image = if i == TARGET then prize.icon else pool[math.random(#pool)],
				BackgroundTransparency = 1,
				ScaleType = Enum.ScaleType.Fit,
				Position = UDim2.fromScale(0.12, (i - 1 + 0.12) / STRIP),
				Size = UDim2.fromScale(0.76, 0.76 / STRIP),
				ZIndex = 7,
				Parent = strip,
			})
			if i == TARGET then
				won = cell
			end
		end
		-- the top and the bottom of the window fade, so the icons seem to come out of the dark
		for _, top in { true, false } do
			K.make("Frame", {
				BackgroundColor3 = REEL,
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0, if top then 0 else 1),
				Position = UDim2.fromScale(0, if top then 0 else 1),
				Size = UDim2.fromScale(1, 0.3),
				ZIndex = 8,
				Parent = reel,
			}, {
				K.make("UIGradient", {
					Rotation = if top then 90 else 270,
					Transparency = NumberSequence.new(0.1, 1),
				}),
			})
		end
		local name = K.label(col, prize.name, UDim2.fromScale(1, 0.14), "body", Color3.new(1, 1, 1))
		name:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = 34
		name.Position, name.Visible, name.ZIndex = UDim2.fromScale(0, reelH + 0.015), false, 8
		local chip = K.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, reelH + 0.165),
			Size = UDim2.fromScale(0.8, 0.1),
			BackgroundColor3 = INK,
			BackgroundTransparency = 0.2,
			Visible = false,
			ZIndex = 8,
			Parent = col,
		}, {
			K.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
			K.make("UIStroke", { Color = accent, Thickness = 2 }),
		})
		local sub = K.label(chip, prize.sub, UDim2.fromScale(1, 1), "small", SUB_COLOR)
		sub:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = 22
		sub.ZIndex = 9
		local pips = K.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, reelH + 0.285),
			Size = UDim2.fromScale(0.9, 0.06),
			BackgroundTransparency = 1,
			Visible = false,
			ZIndex = 8,
			Parent = col,
		}, {
			K.make("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 5),
			}),
		})
		local newPip
		if prize.level and prize.max then
			for i = 1, prize.max do
				local pip = K.make("Frame", {
					Size = UDim2.fromScale(0, 1),
					BackgroundColor3 = if i == prize.level then GOLD_NEW elseif i < prize.level then GOLD else PIP_OFF,
					BorderSizePixel = 0,
					LayoutOrder = i,
					ZIndex = 9,
					Parent = pips,
				}, {
					K.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
					K.make("UIAspectRatioConstraint", { DominantAxis = Enum.DominantAxis.Height }),
					K.make("UIStroke", { Color = INK, Thickness = 2 }),
				})
				if i == prize.level then
					newPip = pip
				end
			end
		end
		-- cells are a reel high: this puts the target in the window
		return {
			col = col,
			reel = reel,
			reelStroke = reelStroke,
			strip = strip,
			cell = won,
			goal = UDim2.fromScale(0, -(TARGET - 1)),
			name = name,
			chip = chip,
			pips = pips,
			newPip = newPip,
		}
	end

	local function finish()
		ready = true
		button.Text = "CONTINUE"
	end

	function win.IsReady(): boolean
		return ready
	end

	function win.Skip()
		skip = true
	end

	-- The lid of the chest opens: the controller calls this when it starts the Open clip.
	function win.Lid()
		play("Open")
	end

	function win.Hide()
		stopSpin()
		token += 1
		onDone = nil -- the server has closed the chest already
		dim.Visible, board.Visible, rays.Visible = false, false, false
		stopPulses()
		clear()
	end

	-- prizes: the results in order, an evolution first. mine: the opener sees the Continue button.
	function win.Show(prizes, mine: boolean, onContinue: () -> ())
		token += 1
		local me = token
		ready, skip, onDone = false, false, onContinue
		clear()
		stopPulses()
		local evolved = prizes[1] and prizes[1].evolved
		local count = #prizes
		local title = if count >= 5 then "LEGENDARY!" elseif count >= 3 then "RARE!" else "NICE!"
		local look = if count >= 5 then LOOKS.legendary elseif count >= 3 then LOOKS.rare else LOOKS.nice
		head.Text = title
		headGradient.Color = ColorSequence.new(look.top, look.bottom)
		-- the letters take about this much of the board's width; the lines start just outside them
		local half = 0.04 + 0.036 * #title
		head.Size = UDim2.fromScale(half * 2, 0.17)
		for _, f in flanks do
			f.line.Position = UDim2.fromScale(0.5 + f.side * (half + 0.025), 0.005)
			f.line.BackgroundColor3 = look.accent
			f.diamond.Position = UDim2.fromScale(0.5 + f.side * (half + 0.025), 0.005)
		end
		line.Text = if evolved then "It evolved!" else look.line
		setLook(look)
		-- the board closes round the columns: they keep one size, so 1 or 2 results do not float in a wide board
		ratio.AspectRatio = math.max(1.15, 0.374 * count / (1 - GAP * (count - 1)))
		local colW = 0.374 / ratio.AspectRatio
		button.Visible = mine
		button.Text = "SKIP"
		note.Visible = not mine
		note.Text = "Another player opened it"
		dim.Visible, board.Visible, rays.Visible = true, true, true
		grow.Scale = 0.6
		K.tween(grow, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		K.punch(head, 1.4)
		sounds.Spin.Looped = true
		sounds.Spin:Play()
		if count >= 5 then
			K.flash(look.accent, 0.4)
		end

		local columns = {}
		for i, prize in prizes do
			local c = makeColumn(colW, REEL_H, prize)
			c.seconds = 0.9 + i * 0.35
			c.tween = K.tween(c.strip, c.seconds, { Position = c.goal }, Enum.EasingStyle.Quart)
			columns[i] = c
		end
		local spent = 0
		for i, c in columns do
			pause(c.seconds - spent, me)
			if token ~= me then
				return
			end
			spent = c.seconds
			c.tween:Cancel()
			c.strip.Position = c.goal
			-- the reel lights up in the colour of the tier (purple for an evolution), with a burst
			local lit = if prizes[i].evolved then LOOKS.nice.accent else accent
			c.reelStroke.Color = lit
			K.tween(c.reelStroke, 0.3, { Thickness = 5 })
			c.name.Visible, c.chip.Visible, c.pips.Visible = true, true, true
			K.punch(c.cell, 1.4)
			K.punch(c.name, 1.2)
			burst(c.col, REEL_H / 2)
			if c.newPip then
				local sc = K.make("UIScale", { Parent = c.newPip })
				local tween = TweenService:Create(
					sc,
					TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
					{ Scale = 1.35 }
				)
				tween:Play()
				table.insert(pulses, tween)
			end
			if not skip then
				play("Stop", 1 + i * 0.05)
				play(if prizes[i].evolved then "Evolution" else "Reward", 1 + i * 0.05)
			end
		end
		stopSpin()
		if token ~= me then
			return
		end
		play(if count >= 5 then "Legendary" elseif count >= 3 then "Rare" else "Nice")
		if count >= 3 or evolved then
			K.confetti(count * 14)
		end
		finish()
	end

	local function press()
		if ready then
			if onDone then
				onDone()
			end
		else
			win.Skip()
		end
	end
	button.Activated:Connect(press)
	win.Press = press

	return win
end
