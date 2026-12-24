local ReplicatedStorage = game:GetService("ReplicatedStorage")

local K = require(ReplicatedStorage.Shared.KitUI)

-- The parts of the insides of the lobby windows (owner, 2026-12-24): a dark theme, rounded boxes, labels, buttons, a
-- scrolling grid and a row of tabs. Every x, y, w and h is a part of the parent. BannerWindow is the frame round them.
local WindowKit = {}

WindowKit.INK = Color3.fromRGB(8, 6, 14)
WindowKit.GREEN = Color3.fromRGB(50, 225, 20) -- a progress bar, and the edge of what is done
WindowKit.GOLD = Color3.fromRGB(255, 214, 40) -- the edge of the marked card

local INK = WindowKit.INK
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

-- The dark theme of a tile colour: the window (back, rim for Paint), a card, a well inside it, an edge and dim text.
function WindowKit.theme(accent: Color3)
	return {
		back = BLACK:Lerp(accent, 0.16),
		rim = BLACK:Lerp(accent, 0.9),
		card = BLACK:Lerp(accent, 0.27),
		dark = BLACK:Lerp(accent, 0.11),
		line = BLACK:Lerp(accent, 0.5),
		soft = accent:Lerp(WHITE, 0.85),
		faded = accent:Lerp(Color3.fromRGB(150, 150, 160), 0.75),
	}
end

-- Orange and green look muddy when darkened, so those windows keep their tile colour on the edge only, and inside are
-- grey (Backpack) or navy (Crests); the owner picked both from a mock, 2026-12-24.
function WindowKit.charcoal(accent: Color3)
	return {
		back = Color3.fromRGB(30, 31, 38),
		rim = accent,
		card = Color3.fromRGB(50, 52, 63),
		dark = Color3.fromRGB(21, 22, 27),
		line = Color3.fromRGB(90, 93, 110),
		soft = Color3.fromRGB(220, 222, 236),
		faded = Color3.fromRGB(150, 152, 166),
	}
end

function WindowKit.navy(accent: Color3)
	return {
		back = Color3.fromRGB(20, 24, 42),
		rim = accent,
		card = Color3.fromRGB(36, 43, 72),
		dark = Color3.fromRGB(14, 17, 30),
		line = Color3.fromRGB(66, 78, 126),
		soft = Color3.fromRGB(214, 220, 240),
		faded = Color3.fromRGB(138, 146, 176),
	}
end

-- Rounded corners, a colour and an edge `px` thick.
function WindowKit.dress(f: GuiObject, color: Color3, radius: number, edge: Color3, px: number): UIStroke
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = f
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = edge
	stroke.Thickness = px
	stroke.Parent = f
	return stroke
end

-- A dressed Frame.
function WindowKit.box(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3,
	radius: number,
	edge: Color3,
	px: number
): Frame
	local f = Instance.new("Frame")
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	WindowKit.dress(f, color, radius, edge, px)
	f.Parent = parent
	return f
end

-- Text that fills its box. Never set TextWrapped = false on it (MISTAKE.md 37).
function WindowKit.label(
	parent: Instance,
	value: string,
	x: number,
	y: number,
	w: number,
	h: number,
	role: string,
	color: Color3
): TextLabel
	local out = K.label(parent, value, UDim2.fromScale(w, h), role, color)
	out.Position = UDim2.fromScale(x, y)
	out.TextWrapped = true
	out.ZIndex = 2
	return out
end

-- A square picture with its middle at (x, y), `size` of the parent's height.
function WindowKit.image(parent: Instance, image: string, x: number, y: number, size: number): ImageLabel
	local out = K.icon(parent, image, UDim2.fromScale(size, size))
	out.AnchorPoint = Vector2.new(0.5, 0.5)
	out.Position = UDim2.fromScale(x, y)
	out.SizeConstraint = Enum.SizeConstraint.RelativeYY
	out.ZIndex = 2
	return out
end

-- A studded kit button. `kind` as in K.button ("money", "off", "main", "tabOn").
function WindowKit.button(
	parent: Instance,
	text: string,
	x: number,
	y: number,
	w: number,
	h: number,
	kind: string
): TextButton
	local b = K.button(parent, "Button", text, UDim2.fromScale(w, h), kind)
	b.Position = UDim2.fromScale(x, y)
	b.ZIndex = 2
	K.studs((b :: any).Face, 0.55)
	return b
end

-- A dark track with a green fill, `part` of it (0 to 1). Returns the fill, so it can be set again.
function WindowKit.bar(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, part: number): Frame
	local track = WindowKit.box(parent, x, y, w, h, color, 8, INK, 2)
	track.ZIndex = 2
	return WindowKit.box(track, 0, 0, part, 1, WindowKit.GREEN, 8, INK, 0)
end

-- A scrolling grid, `columns` across, each cell `aspect` times as wide as it is tall. `gap` is between columns.
function WindowKit.grid(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	columns: number,
	aspect: number,
	gap: number,
	scroll: Color3
): ScrollingFrame
	local grid = Instance.new("ScrollingFrame")
	grid.Position = UDim2.fromScale(x, y)
	grid.Size = UDim2.fromScale(w, h)
	grid.BackgroundTransparency = 1
	grid.BorderSizePixel = 0
	grid.ScrollBarThickness = 6
	grid.ScrollBarImageColor3 = scroll
	grid.Parent = parent
	local layout = Instance.new("UIGridLayout")
	-- The constraint below makes each cell as wide as this.
	layout.CellSize = UDim2.fromScale((1 - gap * (columns - 1)) / columns, 1)
	layout.CellPadding = UDim2.new(gap, 0, 0, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	local shape = Instance.new("UIAspectRatioConstraint")
	shape.AspectRatio = aspect
	shape.Parent = layout
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 5) -- room for the edge of a marked card
	padding.PaddingBottom = UDim.new(0, 5)
	padding.PaddingLeft = UDim.new(0, 5)
	padding.PaddingRight = UDim.new(0, 10)
	padding.Parent = grid
	-- The automatic canvas stays too short while the window pops in, so the canvas follows the content.
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		-- Read here, not fixed: a window may widen the padding (Crests does).
		local pad = padding.PaddingTop.Offset + padding.PaddingBottom.Offset
		grid.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + pad)
	end)
	return grid
end

-- A row of tabs, each with how many of its things are done and a bar. Returns `open(i)`, which lights tab i and calls
-- `onOpen`, and `count(i, done, total)`.
function WindowKit.tabs(
	parent: Instance,
	titles: { string },
	x: number,
	y: number,
	w: number,
	h: number,
	theme: any,
	accent: Color3,
	onOpen: (index: number) -> ()
): ((number) -> (), (number, number, number) -> ())
	local tabs: { { button: TextButton, studs: ImageLabel?, text: TextLabel, fill: Frame } } = {}
	local gap = 0.009
	local each = (w - gap * (#titles - 1)) / #titles

	local function open(index: number)
		for i, tab in tabs do
			tab.button.BackgroundColor3 = if i == index then accent else theme.card
			if tab.studs then
				tab.studs.Visible = i == index
			end
		end
		onOpen(index)
	end

	for i, title in titles do
		local button = Instance.new("TextButton")
		button.Name = title
		button.Text = ""
		button.AutoButtonColor = false
		button.Position = UDim2.fromScale(x + (i - 1) * (each + gap), y)
		button.Size = UDim2.fromScale(each, h)
		WindowKit.dress(button, theme.card, 10, INK, 3)
		button.Parent = parent
		local studs = K.studs(button, 0.55)
		local text = WindowKit.label(button, title, 0.05, 0.1, 0.9, 0.48, "head", WHITE)
		local fill = WindowKit.bar(button, 0.07, 0.67, 0.86, 0.18, theme.dark, 0)
		tabs[i] = { button = button, studs = studs, text = text, fill = fill }
		button.Activated:Connect(function()
			open(i)
		end)
	end

	local function count(index: number, done: number, total: number)
		tabs[index].text.Text = `{titles[index]} {done}/{total}`
		tabs[index].fill.Size = UDim2.fromScale(if total > 0 then done / total else 0, 1)
	end

	return open, count
end

return WindowKit
