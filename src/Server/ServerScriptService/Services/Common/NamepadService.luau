local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local Dev = require(ReplicatedStorage.Shared.Dev)
local DevConfig = require(ServerStorage.Config.Dev)
local Passes = require(ServerScriptService.Passes)

-- Over every player's head (owner, 2026-12-12): the username in big white letters, and over it the tag of the owner
-- (red), a tester (purple) or a VIP pass (gold). It is made on the server so it replicates to everyone, in the lobby and in a run, and
-- it goes with the character. It replaces Roblox's own name, which is hidden.
-- A VIP pass also gets a gold aura round the body, off while the player is down.
local NamepadService = Owl.CreateService({
	Name = "NamepadService",
})

-- y and height are shares of the whole tag.
local function label(parent: Instance, text: string, color: Color3, y: number, height: number)
	local l = Instance.new("TextLabel")
	l.Position = UDim2.fromScale(0, y)
	l.Size = UDim2.fromScale(1, height)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.Text = text
	l.TextColor3 = color
	l.TextStrokeTransparency = 0
	l.Parent = parent
end

-- Which parts of a character get a limb's particles, and the share of its rate: R15 splits each R6 limb in two.
local LIMBS = {
	Torso = 1,
	["Left Arm"] = 1,
	["Right Arm"] = 1,
	["Left Leg"] = 1,
	["Right Leg"] = 1,
	UpperTorso = 0.5,
	LowerTorso = 0.5,
	LeftUpperArm = 0.5,
	LeftLowerArm = 0.5,
	RightUpperArm = 0.5,
	RightLowerArm = 0.5,
	LeftUpperLeg = 0.5,
	LeftLowerLeg = 0.5,
	RightUpperLeg = 0.5,
	RightLowerLeg = 0.5,
}

-- Off while the player is down.
local function showAura(plr: Player, char: Model)
	local on = not plr:GetAttribute("Down")
	for _, d in char:GetDescendants() do
		if d.Name == "VipAura" and (d:IsA("ParticleEmitter") or d:IsA("Beam")) then
			local effect = d :: any
			effect.Enabled = on
		end
	end
end

local function removeAura(char: Model)
	for _, d in char:GetDescendants() do
		if d.Name == "VipAura" then
			d:Destroy()
		end
	end
end

-- A copy of Assets/Aura/VipAura on the character: the Head and Limb emitters on its own parts, so they follow the
-- animation, and the beams between the ends B and T on the root. Every copy is named VipAura.
local function addAura(plr: Player, char: Model)
	local root = char:WaitForChild("HumanoidRootPart")
	local template = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Aura"):WaitForChild("VipAura")
	removeAura(char)
	local rate = Config.VipAura.Rate[ReplicatedStorage:GetAttribute("Mode")]
	for _, part in char:GetChildren() do
		local set = if part.Name == "Head" then "Head" elseif LIMBS[part.Name] then "Limb" else nil
		if set then
			for _, source in template[set]:GetChildren() do
				local emitter = source:Clone()
				emitter.Name = "VipAura"
				emitter.Rate *= rate * (LIMBS[part.Name] or 1)
				emitter.Parent = part
			end
		end
	end
	local bottom, top = template.B:Clone(), template.T:Clone()
	bottom.Name, top.Name = "VipAura", "VipAura"
	for _, beam in bottom:GetChildren() do
		if beam:IsA("Beam") then
			beam.Name = "VipAura"
			beam.Attachment0, beam.Attachment1 = bottom, top
		end
	end
	top.Parent, bottom.Parent = root, root
	showAura(plr, char)
end

function NamepadService:OwlOnPlayerAdded(plr: Player)
	plr:GetAttributeChangedSignal("Down"):Connect(function()
		if plr.Character then
			showAura(plr, plr.Character)
		end
	end)
end

function NamepadService:OwlOnCharacterAdded(plr: Player, char: Model)
	local humanoid = char:WaitForChild("Humanoid")
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	local head = char:WaitForChild("Head")
	local role = Dev.role(plr.UserId, DevConfig.Owner, DevConfig.Testers)
	local vip = Passes.check(plr, "VIP") -- yields
	if role == nil and vip then
		role = "VIP"
	end
	plr:SetAttribute("Role", role) -- the chat tag (PlayerGlowController); who is a tester only the server knows
	if plr.Character ~= char then
		return
	end
	local old = head:FindFirstChild("Namepad")
	if old then
		old:Destroy()
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Namepad"
	gui.Adornee = head
	local look = Config.Namepad
	local top = if role then look.RoleHeight else 0
	local height = look.NameHeight + top
	gui.Size = UDim2.fromScale(look.Width, height) -- studs
	gui.DistanceLowerLimit = look.Near
	gui.SizeOffset = Vector2.new(0, 0.5) -- the bottom edge sits at the offset below, so the username is the lowest line
	gui.StudsOffsetWorldSpace = Vector3.new(0, 1.8, 0)
	gui.MaxDistance = 150
	if role then
		label(gui, role, look.Colors[role], 0, top / height)
	end
	label(gui, plr.Name, Color3.new(1, 1, 1), top / height, look.NameHeight / height)
	gui.Parent = head
	if vip then
		addAura(plr, char)
	else
		removeAura(char)
	end
end

-- Makes the tag again, after a pass that changes it was bought.
function NamepadService:Tag(plr: Player)
	if plr.Character then
		self:OwlOnCharacterAdded(plr, plr.Character)
	end
end

return NamepadService
