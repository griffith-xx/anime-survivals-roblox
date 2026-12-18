local ReplicatedStorage = game:GetService("ReplicatedStorage")

local K = require(ReplicatedStorage.Shared.KitUI)

local TILE = Color3.fromRGB(20, 12, 14) -- a chest tile, tinted by its colour
local GLOW = { { 4, 0.55 }, { 8, 0.8 }, { 12, 0.92 } } -- rings of glow past the edge: reach in px, see-through
local WHITE = Color3.new(1, 1, 1)

-- A chest tile, shared by the Backpack and the shop (owner's reference, 2026-12-18): dark, tinted by the chest's colour
-- (`chest` is a row of Config.CrestBox.Chests), that colour as the edge and a soft glow round it, the icon, and `xN` in
-- the corner when `n` is given (the second result is that label, to change later). The button is the whole tile; the
-- caller sizes and places it.
return function(parent: Instance, chest: any, n: number?): (TextButton, TextLabel?)
	local color = Color3.fromRGB(table.unpack(chest.Color))
	local button = Instance.new("TextButton")
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundColor3 = TILE:Lerp(color, 0.18)
	button.BorderSizePixel = 0
	button.ZIndex = 12
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = button
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = color
	edge.Thickness = 3
	edge.Parent = button
	for _, ring in GLOW do
		local halo = Instance.new("Frame")
		halo.Name = "Glow"
		halo.Position = UDim2.fromOffset(-3, -3)
		halo.Size = UDim2.new(1, 6, 1, 6)
		halo.BackgroundTransparency = 1
		halo.ZIndex = 11
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0, 13)
		round.Parent = halo
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Color = color
		stroke.Thickness = ring[1]
		stroke.Transparency = ring[2]
		stroke.Parent = halo
		halo.Parent = button
	end
	local icon = K.icon(button, chest.Icon, UDim2.fromScale(0.8, 0.8))
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.52)
	icon.ZIndex = 13
	local count = nil
	if n then
		count = K.label(button, `x{n}`, UDim2.fromScale(0.56, 0.2), "small", WHITE)
		count.Position = UDim2.fromScale(0.4, 0.04)
		count.TextXAlignment = Enum.TextXAlignment.Right
		count.ZIndex = 14
	end
	button.Parent = parent
	return button, count
end
