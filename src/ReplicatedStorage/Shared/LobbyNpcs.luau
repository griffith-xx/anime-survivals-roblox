-- The people of the lobby (server only, looks only): a stallkeeper behind each stall's counter. Plain R15 rigs in solid
-- colours, so nothing is uploaded or loaded from a user.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LobbyVoxel = require(ReplicatedStorage.Shared.LobbyVoxel)

local IDLE = "rbxassetid://507766388" -- Roblox's own R15 idle animation
local SKIN = Color3.fromRGB(245, 205, 160)
local PANTS = Color3.fromRGB(45, 55, 90)
local SHIRTS = {
	Upgrades = Color3.fromRGB(230, 70, 80),
	Crests = Color3.fromRGB(70, 130, 230),
	Shop = Color3.fromRGB(80, 190, 100),
	Index = Color3.fromRGB(170, 90, 220),
}
local KEEPER_SCALE = 1.3

local function rig(shirt: Color3): (Model, Humanoid, BasePart)
	local description = Instance.new("HumanoidDescription")
	description.HeadColor = SKIN
	description.TorsoColor, description.LeftArmColor, description.RightArmColor = shirt, shirt, shirt
	description.LeftLegColor, description.RightLegColor = PANTS, PANTS
	local model = Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	return model, humanoid, model.PrimaryPart :: BasePart
end

local function track(humanoid: Humanoid, id: string): AnimationTrack
	local animation = Instance.new("Animation")
	animation.AnimationId = id
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if animator == nil then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end
	local out = (animator :: Animator):LoadAnimation(animation)
	out.Looped = true
	return out
end

local function nameTag(part: BasePart, text: string)
	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromScale(8, 1.6) -- scale = studs, so it shrinks with distance
	board.StudsOffsetWorldSpace = Vector3.new(0, 5.5, 0)
	board.MaxDistance = 90
	board.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 232, 90)
	label.TextStrokeTransparency = 0
	label.Parent = board
end

-- Puts a rig's feet on `floor` at (x, z), looking along `look`.
local function stand(
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	x: number,
	floor: number,
	z: number,
	look: Vector3
)
	local y = floor + humanoid.HipHeight + root.Size.Y / 2
	model:PivotTo(CFrame.lookAlong(Vector3.new(x, y, z), look))
end

local function keeper(folder: Instance, id: string)
	local stall = LobbyVoxel.Config.Stalls[id]
	local model, humanoid, root = rig(SHIRTS[id])
	model.Name = stall.Npc
	model:ScaleTo(KEEPER_SCALE)
	root.Anchored = true
	local x, z = LobbyVoxel.stallPoint(id, 0, -1)
	local yaw = math.rad(stall.Yaw)
	stand(model, humanoid, root, x, LobbyVoxel.NpcFloor, z, Vector3.new(math.sin(yaw), 0, math.cos(yaw)))
	nameTag(root, stall.Npc)
	model.Parent = folder
	track(humanoid, IDLE):Play()
end

-- Spawns everyone under `map`. Each on its own thread: making a rig yields.
return function(map: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Npcs"
	folder.Parent = map
	for id in LobbyVoxel.Config.Stalls do
		task.spawn(keeper, folder, id)
	end
end
