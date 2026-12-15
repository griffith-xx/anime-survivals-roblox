local TOP = Color3.fromRGB(4, 12, 18)
local BOTTOM = Color3.fromRGB(16, 46, 60)
local EDGE = Color3.fromRGB(0, 104, 156)

-- The card of a row inside a BannerWindow: near black at the top, dark teal at the bottom, a blue edge. The caller
-- sizes it.
return function(parent: Instance): Frame
	local f = Instance.new("Frame")
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = f
	local stroke = Instance.new("UIStroke")
	stroke.Color = EDGE
	stroke.Thickness = 3
	stroke.Parent = f
	local shade = Instance.new("UIGradient")
	shade.Rotation = 90
	shade.Color = ColorSequence.new(TOP, BOTTOM)
	shade.Parent = f
	f.Parent = parent
	return f
end
