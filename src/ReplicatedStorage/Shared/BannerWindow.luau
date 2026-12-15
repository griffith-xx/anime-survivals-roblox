local ReplicatedStorage = game:GetService("ReplicatedStorage")

local K = require(ReplicatedStorage.Shared.KitUI)

local BANNER = "rbxassetid://118266497031892" -- the slanted title banner with a star (scripts/ASSETS.md)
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

-- The dark glowing window with the slanted banner title (the owner's reference picture, 2026-12-15). `width` and
-- `height` are parts of the screen height. `gui` is a ScreenGui that holds this window only: the window switches it
-- on and off. The banner and the X are the same size on every window.
--
--   local window = BannerWindow(gui, "Upgrades", 0.8, 0.72) -- window.Body, window.Toggle()
return function(gui: ScreenGui, title: string, width: number, height: number)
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
	holder.Position = UDim2.fromScale(0.5, 0.54) -- the banner stands out above
	holder.Size = UDim2.fromScale(width, height)
	holder.SizeConstraint = Enum.SizeConstraint.RelativeYY
	holder.BackgroundTransparency = 1
	holder.ZIndex = 2
	holder.Parent = gui

	local glow, halo = box("Frame", holder, 14)
	glow.BackgroundTransparency = 1
	halo.Transparency = 0.75

	-- A button, so a click on the window itself does not reach the dim behind it.
	local panel = box("TextButton", holder, 3)
	panel.Text = ""
	panel.AutoButtonColor = false
	panel.BackgroundTransparency = 0.05
	panel.ZIndex = 2

	local body = Instance.new("Frame")
	body.Position = UDim2.fromScale(0, 0.09)
	body.Size = UDim2.fromScale(1, 0.9)
	body.BackgroundTransparency = 1
	body.Parent = panel

	local banner = Instance.new("ImageLabel")
	banner.AnchorPoint = Vector2.new(0, 0.5)
	banner.Position = UDim2.fromScale(-0.08, 0)
	banner.Size = UDim2.fromScale(0.656 / height, 0.128 / height)
	banner.SizeConstraint = Enum.SizeConstraint.RelativeYY
	banner.BackgroundTransparency = 1
	banner.Image = BANNER
	banner.ZIndex = 3
	banner.Parent = holder
	local label = K.label(banner, `<i>{title}</i>`, UDim2.fromScale(0.6, 0.56), "title", Color3.new(1, 1, 1))
	label.Position = UDim2.fromScale(0.24, 0.22)
	label.TextXAlignment = Enum.TextXAlignment.Left

	local close = K.closeButton(holder) -- the same X as the other windows
	close.AnchorPoint = Vector2.new(0.5, 0.5)
	close.Position = UDim2.fromScale(0.97, 0)
	close.Size = UDim2.fromScale(0.076 / height, 0.076 / height)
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
		Set = set, -- window.Set(true) opens it, window.Set(false) closes it
		Toggle = function()
			set(not gui.Enabled)
		end,
	}
end
