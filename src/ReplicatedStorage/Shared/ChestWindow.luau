local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)

local BURST = "rbxassetid://138752564928244" -- the light rays turning behind the reels (scripts/ASSETS.md)

local STRIP = 18 -- cells in a reel's strip
local TARGET = 16 -- the cell the strip stops on
local GOLD = Color3.fromRGB(255, 205, 40) -- the glow of the gold board
local GOLD_TOP = Color3.fromRGB(255, 232, 110) -- the gold board, light at the top
local GOLD_BOTTOM = Color3.fromRGB(225, 140, 10)
local GLOW = { { 30, 0.88 }, { 20, 0.76 }, { 10, 0.5 } } -- outer glow strokes: thickness, transparency
local REEL_PURPLE = Color3.fromRGB(40, 30, 90) -- the reels on the purple board
local REEL_GOLD = Color3.fromRGB(140, 90, 22) -- the reels on the gold board
local RAYS_PURPLE = Color3.fromRGB(185, 135, 255) -- the turning light of the purple board
local SUB_COLOR = Color3.fromRGB(60, 170, 255) -- the line under a name: blue, the same for every result (owner, 2026-12-11)

-- The treasure chest screen (stud-ui kit, DEVELOPMENT.md "UI"): one slot reel per result, spinning and stopping one
-- after the other on the weapon or item that was upgraded, with its name and new level under it. It only shows what the
-- server rolled (ChestService.Opened); it decides nothing. Used by ChestController.
--
--   local window = ChestWindow(gui, pool)       -- pool: icons to spin past, { "rbxassetid://..." }
--   window.Show(prizes, mine, onContinue)       -- prizes: { { icon, name, sub, evolved } }, mine: the opener
--   window.Skip()  -- finish the reveal at once; window.IsReady() -- true once every reel has stopped
--   window.Hide() · window.IsOpen()
return function(gui: ScreenGui, pool: { string })
	local palette = GameStyle.use()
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
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		Active = true,
		Visible = false,
		Parent = gui,
	})
	local board = K.make("Frame", {
		Name = "Board",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.62, 0.62),
		ClipsDescendants = true,
		Visible = false,
		ZIndex = 2,
		Parent = gui,
	})
	K.make("UIAspectRatioConstraint", { AspectRatio = 1.6, Parent = board })
	local grow = K.make("UIScale", { Parent = board })
	K.block(board, Color3.fromRGB(40, 30, 90), 10, 3)

	-- The gold board (4 to 6 results): a fill over the purple board, a glow round its edge and a shine passing over it.
	local fill = K.make("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 2,
		Parent = board,
	}, {
		K.make("UICorner", { CornerRadius = UDim.new(0, 10) }),
	})
	local fillGradient = K.make("UIGradient", { Parent = fill })
	local glows = {}
	for _, g in GLOW do
		local stroke = K.make("UIStroke", {
			Color = Color3.new(1, 1, 1),
			Thickness = g[1],
			Transparency = g[2],
			Enabled = false,
			Parent = board,
		})
		table.insert(glows, stroke)
	end
	local pulses = {} -- the tweens that breathe the glow of the gold board

	local rays = K.make("ImageLabel", {
		Name = "Rays",
		Image = BURST,
		BackgroundTransparency = 1,
		ImageTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1.7, 1.7),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		ZIndex = 2,
		Parent = board,
	})
	K.spin(rays, 20)
	local shine = K.shine(board, 2.2, 0.4)
	shine.ZIndex = 10
	shine.Visible = false

	local head = K.label(board, "", UDim2.fromScale(0.9, 0.12), "head", Color3.new(1, 1, 1))
	head.AnchorPoint, head.Position, head.ZIndex = Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.03), 8

	local holder = K.make("Frame", {
		Name = "Reels",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.96, 0.62),
		ZIndex = 5,
		Parent = board,
	})
	K.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0.012, 0),
		Parent = holder,
	})

	local button = K.button(board, "Continue", "SKIP", UDim2.fromScale(0.34, 0.14), "money")
	button.AnchorPoint, button.Position, button.ZIndex = Vector2.new(0.5, 1), UDim2.fromScale(0.5, 0.975), 9

	local note = K.label(board, "", UDim2.fromScale(0.7, 0.08), "small", Color3.new(1, 1, 1))
	note.AnchorPoint, note.Position, note.ZIndex = Vector2.new(0.5, 1), UDim2.fromScale(0.5, 0.96), 9

	local ready = false
	local look = "purple" -- "purple" or "gold": the board, and so the reels and the band behind a result
	local skip = false
	local token = 0 -- a new Show or a Hide drops the reveal that was running
	local onDone: (() -> ())? = nil

	-- Waits, but returns at once on a skip or when this reveal has been replaced.
	local function pause(seconds: number, mine: number)
		local till = os.clock() + seconds
		while not skip and token == mine and os.clock() < till do
			task.wait()
		end
	end

	-- The board look: purple is the plain board; gold adds the fill, the glow and the shine, and the glow breathes until
	-- the next Show or Hide.
	local function setLook(name: string)
		local on = name == "gold"
		fill.Visible, shine.Visible = on, on
		for _, tween in pulses do
			tween:Cancel()
		end
		table.clear(pulses)
		fillGradient.Enabled = on
		fillGradient.Color = ColorSequence.new(GOLD_TOP, GOLD_BOTTOM)
		fillGradient.Rotation = 90
		for i, stroke in glows do
			stroke.Enabled = on
			stroke.Transparency = GLOW[i][2]
			if on then
				local tween = TweenService:Create(
					stroke,
					TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
					{ Transparency = GLOW[i][2] + 0.12 }
				)
				tween:Play()
				table.insert(pulses, tween)
			end
		end
	end

	local function clear()
		for _, child in holder:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
	end

	-- One column: the reel on top, the name and the level under it.
	local function makeColumn(count: number, prize)
		local col = K.make("Frame", {
			Name = "Column",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(math.min(0.3, 0.95 / count - 0.012), 1),
			ZIndex = 5,
			Parent = holder,
		})
		local reel = K.make("Frame", {
			Name = "Reel",
			Size = UDim2.fromScale(1, 0.74),
			ClipsDescendants = true,
			ZIndex = 5,
			Parent = col,
		})
		K.block(reel, if look == "gold" then REEL_GOLD else REEL_PURPLE, 10, 3)
		local strip = K.make("Frame", {
			Name = "Strip",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, STRIP / 3),
			ZIndex = 6,
			Parent = reel,
		})
		local won
		for i = 1, STRIP do
			local cell = K.make("ImageLabel", {
				Image = if i == TARGET then prize.icon else pool[math.random(#pool)],
				BackgroundTransparency = 1,
				ScaleType = Enum.ScaleType.Fit,
				Position = UDim2.fromScale(0.08, (i - 0.9) / STRIP),
				Size = UDim2.fromScale(0.84, 0.8 / STRIP),
				ZIndex = 7,
				Parent = strip,
			})
			if i == TARGET then
				won = cell
			end
		end
		local name = K.label(col, prize.name, UDim2.fromScale(1, 0.15), "body", Color3.new(1, 1, 1))
		name:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = 28 -- smaller than the body default (owner, 2026-12-11)
		name.Position, name.Visible, name.ZIndex = UDim2.fromScale(0, 0.76), false, 8
		local sub = K.label(col, prize.sub, UDim2.fromScale(1, 0.1), "small", SUB_COLOR)
		sub:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = 16
		sub.Position, sub.Visible, sub.ZIndex = UDim2.fromScale(0, 0.87), false, 8
		-- cells are a third of the reel high: this puts the target in the middle row
		return reel, strip, won, UDim2.fromScale(0, (2 - TARGET) / 3), name, sub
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
		dim.Visible, board.Visible = false, false
		setLook("purple")
		clear()
	end

	-- prizes: the results in order, an evolution first. mine: the opener sees the Continue button.
	function win.Show(prizes, mine: boolean, onContinue: () -> ())
		token += 1
		local me = token
		ready, skip, onDone = false, false, onContinue
		clear()
		local evolved = prizes[1] and prizes[1].evolved
		local count = #prizes
		head.Text = if count >= 5 then "LEGENDARY!" elseif count >= 3 then "RARE!" else "NICE!"
		local tint = if count >= 5 then palette.pink elseif count >= 3 then palette.yellow else palette.cyan
		-- 1 to 3 results are on the purple board and 4 to 6 on the gold one.
		look = if count >= 4 then "gold" else "purple"
		local lit = look == "gold"
		head.TextColor3 = if lit then Color3.new(1, 1, 1) else tint
		rays.ImageColor3, rays.ImageTransparency = if lit then Color3.fromRGB(255, 248, 190) else RAYS_PURPLE, 0.45
		setLook(look)
		button.Visible = mine
		button.Text = "SKIP"
		note.Visible = not mine
		note.Text = "Another player opened it"
		dim.Visible, board.Visible = true, true
		grow.Scale = 0.6
		K.tween(grow, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		K.punch(head, 1.4)
		sounds.Spin.Looped = true
		sounds.Spin:Play()
		if look == "gold" then
			K.flash(GOLD, 0.3)
		end

		local columns = {}
		for i, prize in prizes do
			local reel, strip, cell, goal, name, sub = makeColumn(count, prize)
			local seconds = 0.9 + i * 0.35
			columns[i] = {
				reel = reel,
				strip = strip,
				cell = cell,
				goal = goal,
				name = name,
				sub = sub,
				seconds = seconds,
				tween = K.tween(strip, seconds, { Position = goal }, Enum.EasingStyle.Quart),
			}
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
			local band = K.make("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0,
				BorderSizePixel = 0,
				Position = UDim2.fromScale(0.05, 0.33),
				Size = UDim2.fromScale(0.9, 0.34),
				ZIndex = 5,
				Parent = c.reel,
			}, { K.make("UICorner", { CornerRadius = UDim.new(0, 8) }) })
			-- Glass: a clear white band whose top half is a little brighter, like a reflection, with a pale edge.
			K.make("UIGradient", {
				Rotation = 90,
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.5),
					NumberSequenceKeypoint.new(0.48, 0.62),
					NumberSequenceKeypoint.new(0.5, 0.82),
					NumberSequenceKeypoint.new(1, 0.78),
				}),
				Parent = band,
			})
			K.make("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2, Transparency = 0.45, Parent = band })
			c.name.Visible, c.sub.Visible = true, true
			K.punch(c.cell, 1.45)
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
