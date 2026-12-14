local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local SlotTier = require(ReplicatedStorage.Shared.SlotTier)

-- The square frame of a weapon or an item in a run (owner, 2026-12-14): a thick coloured band with a dark fill of
-- the same hue, black lines around both, and "+level" in the bottom right corner. The colour follows Shared/SlotTier.
--
--   local slot, icon = SlotFrame(id, level, showLevel) -- the caller sets Size, LayoutOrder and Parent

local TIERS = {
	low = { Band = Color3.fromRGB(236, 184, 52), Fill = Color3.fromRGB(50, 39, 12) },
	high = { Band = Color3.fromRGB(230, 62, 92), Fill = Color3.fromRGB(62, 16, 28) },
	max = { Band = Color3.fromRGB(72, 214, 192), Fill = Color3.fromRGB(14, 54, 50) },
	evolved = { Band = Color3.fromRGB(226, 226, 244), Fill = Color3.fromRGB(36, 22, 74) },
}
local INK = Color3.fromRGB(8, 6, 14)
local BAND = 0.08 -- of the slot, on each side

-- The evolved band shines through these, the other bands go from light to dark.
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(190, 215, 255)),
	ColorSequenceKeypoint.new(0.35, Color3.new(1, 1, 1)),
	ColorSequenceKeypoint.new(0.65, Color3.fromRGB(255, 200, 235)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 180, 255)),
})

local function outline(parent: GuiObject, px: number)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.LineJoinMode = Enum.LineJoinMode.Miter
	stroke.Color = INK
	stroke.Thickness = px
	stroke.Parent = parent
end

return function(id: string, level: number?, showLevel: boolean?): (Frame, ImageLabel)
	local def = Config.Weapons[id] or Config.Items[id]
	local name = SlotTier(id, level or 1, Config.maxLevel(id), Config.Evolutions)
	local tier = TIERS[name]

	local slot = Instance.new("Frame")
	slot.BorderSizePixel = 0
	slot.BackgroundColor3 = Color3.new(1, 1, 1)
	outline(slot, 2)
	local shade = Instance.new("UIGradient")
	shade.Rotation = 90
	shade.Color = if name == "evolved"
		then RAINBOW
		else ColorSequence.new(tier.Band:Lerp(Color3.new(1, 1, 1), 0.25), tier.Band:Lerp(Color3.new(0, 0, 0), 0.2))
	shade.Parent = slot

	local fill = Instance.new("Frame")
	fill.AnchorPoint = Vector2.new(0.5, 0.5)
	fill.Position = UDim2.fromScale(0.5, 0.5)
	fill.Size = UDim2.fromScale(1 - 2 * BAND, 1 - 2 * BAND)
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = tier.Fill
	outline(fill, 1)
	fill.Parent = slot

	local icon = Instance.new("ImageLabel")
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Size = UDim2.fromScale(1.12, 1.12) -- the icon pictures have a margin of their own
	icon.BackgroundTransparency = 1
	icon.ScaleType = Enum.ScaleType.Fit
	icon.Image = def.Icon or ""
	icon.Parent = fill

	local function text(content: string, position: UDim2, size: UDim2, color: Color3)
		local label = Instance.new("TextLabel")
		label.AnchorPoint = Vector2.new(1, 1)
		label.Position = position
		label.Size = size
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.Arcade
		label.TextScaled = true
		label.TextColor3 = color
		label.TextStrokeColor3 = INK
		label.TextStrokeTransparency = 0
		label.Text = content
		label.ZIndex = 2
		label.Parent = slot
		return label
	end

	if not def.Icon then
		text(def.Title or def.Name, UDim2.fromScale(0.95, 0.7), UDim2.fromScale(0.9, 0.35), Color3.new(1, 1, 1))
	end
	-- An evolved weapon has no levels.
	if showLevel and level and name ~= "evolved" then
		local label = text(`+{level}`, UDim2.fromScale(0.94, 0.96), UDim2.fromScale(0.7, 0.34), TIERS.low.Band)
		label.TextColor3 = Color3.fromRGB(255, 232, 140)
		label.TextXAlignment = Enum.TextXAlignment.Right
	end

	return slot, icon
end
