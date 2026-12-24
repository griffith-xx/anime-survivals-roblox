local RunService = game:GetService("RunService")

-- The look of a crest tier's edge, shared by the Crests window (lobby) and the badge that shows the crest held (lobby and
-- run), so a tier looks the same everywhere. Every tier has an edge with a gradient that turns round it, and a glow
-- outside it (owner's reference, 2026-12-18). Basic is white (owner, 2026-12-10), Secret is red (owner, 2026-12-18); the
-- other colours are proposals. TierColor is the colour of the tier's word.
--
--   CrestEdge.paint(stroke, tier)                  -- colour a UIStroke with the tier's turning gradient
--   CrestEdge.glow(frame, tier, edgePx, radiusPx)  -- a halo outside a frame whose edge is `edgePx` thick; a fifth
--                                                     number under 1 makes it reach less far
--   CrestEdge.turn(gradient)                       -- turn any UIGradient (its first and last colour must match)
local WHITE = Color3.new(1, 1, 1)

local TierColor = {
	Basic = WHITE,
	Gold = Color3.fromRGB(255, 200, 0),
	Rainbow = Color3.fromRGB(255, 80, 200),
	Secret = Color3.fromRGB(255, 60, 60),
}

-- The colours of a gradient, from 0 to 1. The last is the first, so the turning edge has no seam.
local GRADIENT = {
	Basic = { WHITE, Color3.fromRGB(180, 170, 215), WHITE },
	Gold = { Color3.fromRGB(255, 232, 90), Color3.fromRGB(255, 140, 0), Color3.fromRGB(255, 232, 90) },
	Rainbow = {
		Color3.fromRGB(255, 70, 70),
		Color3.fromRGB(255, 160, 40),
		Color3.fromRGB(255, 235, 60),
		Color3.fromRGB(80, 220, 90),
		Color3.fromRGB(60, 170, 255),
		Color3.fromRGB(150, 90, 255),
		Color3.fromRGB(255, 70, 70),
	},
	Secret = { Color3.fromRGB(255, 95, 95), Color3.fromRGB(150, 10, 30), Color3.fromRGB(255, 95, 95) },
}

-- The halo is rings of stroke: how far each reaches past the edge and how see-through it is, nearest first.
local RINGS = { { 4, 0.5 }, { 8, 0.75 }, { 12, 0.9 } }
local BASIC_FAINTER = 0.5 -- Basic's glow is weaker than the others' (the reference)

local TURN_SECONDS = 4

-- One connection turns every gradient made here; one that has left the game is forgotten.
local turning: { [UIGradient]: boolean } = {}
local connection: RBXScriptConnection? = nil
local function keepTurning(gradient: UIGradient)
	turning[gradient] = true
	if connection then
		return
	end
	connection = RunService.Heartbeat:Connect(function()
		local angle = (os.clock() / TURN_SECONDS * 360) % 360
		for g in turning do
			if g.Parent then
				g.Rotation = angle
			else
				turning[g] = nil
			end
		end
	end)
end

local function paint(edge: UIStroke, tier: string)
	for _, child in edge:GetChildren() do
		if child:IsA("UIGradient") then
			child:Destroy()
		end
	end
	local colors = GRADIENT[tier]
	edge.Color = WHITE
	local keys = {}
	for i, color in colors do
		table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#colors - 1), color))
	end
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(keys)
	gradient.Parent = edge
	keepTurning(gradient)
end

local function glow(frame: GuiObject, tier: string, edgePx: number, radiusPx: number, reach: number?)
	for _, ring in RINGS do
		local halo = Instance.new("Frame")
		halo.Name = "Glow"
		halo.Position = UDim2.fromOffset(-edgePx, -edgePx)
		halo.Size = UDim2.new(1, 2 * edgePx, 1, 2 * edgePx)
		halo.BackgroundTransparency = 1
		halo.BorderSizePixel = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, radiusPx + edgePx)
		corner.Parent = halo
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Thickness = ring[1] * (reach or 1)
		stroke.Transparency = if tier == "Basic" then 1 - (1 - ring[2]) * BASIC_FAINTER else ring[2]
		stroke.Parent = halo
		paint(stroke, tier)
		halo.Parent = frame
	end
end

-- `turn` is also used by Shared/SlotFrame for the rainbow band of an evolved weapon (owner, 2026-12-18).
return { TierColor = TierColor, paint = paint, glow = glow, turn = keepTurning }
