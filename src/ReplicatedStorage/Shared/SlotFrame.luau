local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local CrestEdge = require(ReplicatedStorage.Shared.CrestEdge)
local SlotTier = require(ReplicatedStorage.Shared.SlotTier)

-- The square frame of a weapon or an item in a run (owner, 2026-12-14): a thick band with a dark fill, black lines
-- around both, and "+level" in the bottom right corner. Every frame is white-grey whatever its level, and only an
-- evolved weapon (Shared/SlotTier) has a rainbow band (owner, 2026-12-15; the gold, red and teal levels are gone).
--
--   local slot, icon = SlotFrame(id, level, showLevel) -- the caller sets Size, LayoutOrder and Parent

local NORMAL = { Band = Color3.fromRGB(222, 226, 232), Fill = Color3.fromRGB(34, 38, 46) }
local EVOLVED = { Band = Color3.new(1, 1, 1), Fill = Color3.fromRGB(36, 22, 74) }
local INK = Color3.fromRGB(8, 6, 14)
local BAND = 0.08 -- of the slot, on each side

-- The evolved band turns round the slot (CrestEdge.turn); the normal band goes from light to dark. The last colour is the
-- first again, so the turning band has no seam.
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 82, 82)),
	ColorSequenceKeypoint.new(1 / 6, Color3.fromRGB(255, 176, 52)),
	ColorSequenceKeypoint.new(2 / 6, Color3.fromRGB(250, 232, 70)),
	ColorSequenceKeypoint.new(3 / 6, Color3.fromRGB(80, 214, 110)),
	ColorSequenceKeypoint.new(4 / 6, Color3.fromRGB(64, 160, 255)),
	ColorSequenceKeypoint.new(5 / 6, Color3.fromRGB(170, 100, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 82, 82)),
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
	local def = Config.Weapons[id] or Config.Items[id] or Config.LevelUp.Bonus[id]
	local name = SlotTier(id, level or 1, Config.maxLevel(id), Config.Evolutions)
	local tier = if name == "evolved" then EVOLVED else NORMAL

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
	if name == "evolved" then
		CrestEdge.turn(shade)
	end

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
		local label = text(`+{level}`, UDim2.fromScale(0.94, 0.96), UDim2.fromScale(0.7, 0.34), Color3.new(1, 1, 1))
		label.TextXAlignment = Enum.TextXAlignment.Right
	end

	return slot, icon
end
