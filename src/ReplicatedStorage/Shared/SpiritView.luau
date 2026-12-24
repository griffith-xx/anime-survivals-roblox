local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ModelBuild = require(ReplicatedStorage.Shared.ModelBuild)
local Spirits = require(ReplicatedStorage.Shared.Config).Spirits

local FOV = 30

-- What a window shows of a crest's companion spirit (Config.Spirits, a row under the crest id): its model standing
-- still, and its move in words (owner, 2026-12-24).
local SpiritView = {}

-- "Pulls in XP gems, every 25s", at that tier.
function SpiritView.info(id: string, tier: string): string
	local def = Spirits[id]
	return `{def.Info}, every {def.Every[tier]}s`
end

-- The model, seen from the front and a little to one side, filling a box of `parent` given in scale.
function SpiritView.picture(parent: Instance, id: string, x: number, y: number, w: number, h: number): ViewportFrame
	local frame = Instance.new("ViewportFrame")
	frame.BackgroundTransparency = 1
	frame.Position = UDim2.fromScale(x, y)
	frame.Size = UDim2.fromScale(w, h)
	frame.Ambient = Color3.fromRGB(190, 190, 190)
	frame.ZIndex = 2

	local assets = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Spirits"):WaitForChild(id)
	local model = ModelBuild(require(assets:WaitForChild(`{Spirits[id].Model}Data`)), CFrame.new(), id)
	model.Parent = frame

	local bounds, size = model:GetBoundingBox()
	local camera = Instance.new("Camera")
	camera.FieldOfView = FOV
	local far = math.max(size.X, size.Y) / 2 / math.tan(math.rad(FOV / 2)) + size.Z / 2
	-- The models face -Z, so the camera stands there.
	camera.CFrame = CFrame.lookAt(bounds.Position + Vector3.new(-0.35, 0.15, -1).Unit * far, bounds.Position)
	camera.Parent = frame
	frame.CurrentCamera = camera
	frame.Parent = parent
	return frame
end

return SpiritView
