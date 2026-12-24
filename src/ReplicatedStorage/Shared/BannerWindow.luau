local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)

-- The title bar, in parts of the screen height, so it is the same on every window.
local MARGIN = 0.013 -- between the window's edge and the bar
local BAR = 0.085
local TOP = 0.115 -- what the bar takes from the top of the window
local NAVY = Color3.fromRGB(0, 20, 36)
local GLOW = Color3.fromRGB(110, 196, 255)

-- A rounded navy box filling its parent, with an edge in the glow colour.
local function box(class: string, parent: Instance, edge: number): (any, UIStroke)
	local f = Instance.new(class) :: any
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = NAVY
	f.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 16)
	corner.Parent = f
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = GLOW
	stroke.Thickness = edge
	stroke.Parent = f
	f.Parent = parent
	return f, stroke
end

-- The dark glowing window with a stud title bar inside its top edge (owner, 2026-12-24). `width` is the window's width
-- and `height` the height its Body is laid out for (Body is 0.9 of it), both parts of the screen height; the bar is
-- added on top. `gui` is a ScreenGui that holds this window only: the window switches it on and off. `icon` is the
-- picture at the left of the bar, `color` the bar's colour: the colour of the window's tile, blue without one.
--
--   local window = BannerWindow(gui, "Upgrades", 0.8, 0.72, ICON) -- window.Body, window.Toggle()
return function(gui: ScreenGui, title: string, width: number, height: number, icon: string, color: Color3?)
	local palette = GameStyle.use() -- also sets the stud picture the bar is covered with
	local tint: Color3 = color or palette.blue
	local total = TOP + height * 0.91
	gui.Enabled = false

	local dim = Instance.new("TextButton") -- a click outside closes; it also covers the tiles of the other windows
	dim.Size = UDim2.fromScale(1, 1)
	dim.BackgroundColor3 = Color3.new(0, 0, 0)
	dim.BackgroundTransparency = 0.4
	dim.Text = ""
	dim.AutoButtonColor = false
	dim.Parent = gui

	local holder = Instance.new("Frame")
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromScale(width, total)
	holder.SizeConstraint = Enum.SizeConstraint.RelativeYY
	holder.BackgroundTransparency = 1
	holder.ZIndex = 2
	holder.Parent = gui

	local glow, halo = box("Frame", holder, 14)
	glow.BackgroundTransparency = 1
	halo.Transparency = 0.75

	-- A button, so a click on the window itself does not reach the dim behind it.
	local panel, rim = box("TextButton", holder, 3)
	panel.Text = ""
	panel.AutoButtonColor = false
	panel.BackgroundTransparency = 0.05
	panel.ZIndex = 2

	local body = Instance.new("Frame")
	body.Position = UDim2.fromScale(0, TOP / total)
	body.Size = UDim2.fromScale(1, height * 0.9 / total)
	body.BackgroundTransparency = 1
	body.Parent = panel

	-- A block with an ink edge: a darker frame under a face that stops short of its bottom, so it has a lip.
	local function slab(parent: Instance, fill: Color3): Frame
		local f = Instance.new("Frame")
		f.BackgroundColor3 = fill
		f.BorderSizePixel = 0
		f.ZIndex = 3
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 12)
		corner.Parent = f
		f.Parent = parent
		return f
	end
	local bar = slab(holder, tint:Lerp(Color3.new(0, 0, 0), 0.35))
	bar.Position = UDim2.fromScale(MARGIN / width, MARGIN / total)
	bar.Size = UDim2.fromScale(1 - 2 * MARGIN / width, BAR / total)
	local ink = Instance.new("UIStroke")
	ink.Color = Color3.fromRGB(18, 18, 24)
	ink.Thickness = 3
	ink.Parent = bar
	local face = slab(bar, tint)
	face.Size = UDim2.new(1, 0, 1, -6)
	K.studs(face, 0.55)

	local picture = K.icon(holder, icon, UDim2.fromScale(0.09 / width, 0.09 / total))
	picture.AnchorPoint = Vector2.new(0, 0.5)
	picture.Position = UDim2.fromScale(0.028 / width, (MARGIN + BAR / 2) / total)
	picture.ZIndex = 4
	local label = K.label(holder, title, UDim2.fromScale(1 - 0.23 / width, 0.062 / total), "title")
	label.AnchorPoint = Vector2.new(0, 0.5)
	label.Position = UDim2.fromScale(0.132 / width, (MARGIN + BAR / 2) / total)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.ZIndex = 4

	local close = K.closeButton(holder) -- the same X as the other windows
	close.AnchorPoint = Vector2.new(1, 0.5)
	close.Position = UDim2.fromScale(1 - (MARGIN + 0.014) / width, (MARGIN + BAR / 2) / total)
	close.Size = UDim2.fromScale(0.058 / total, 0.058 / total) -- parts of the holder's height
	close.SizeConstraint = Enum.SizeConstraint.RelativeYY

	local function set(on: boolean)
		gui.Enabled = on
		if on then
			K.popIn({ holder }, 0, 0.6)
			K.play("Open")
		end
	end
	local function shut()
		set(false)
	end
	close.Activated:Connect(shut)
	dim.Activated:Connect(shut)

	return {
		Body = body,
		-- A window that is not navy: its background, and its edge with the glow.
		Paint = function(fill: Color3, edge: Color3)
			panel.BackgroundColor3 = fill
			rim.Color = edge
			halo.Color = edge
		end,
		Set = set, -- window.Set(true) opens it, window.Set(false) closes it
		Toggle = function()
			set(not gui.Enabled)
		end,
	}
end
