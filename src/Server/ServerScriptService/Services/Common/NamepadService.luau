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

function NamepadService:OwlOnCharacterAdded(plr: Player, char: Model)
	local humanoid = char:WaitForChild("Humanoid")
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	local head = char:WaitForChild("Head")
	local role = Dev.role(plr.UserId, DevConfig.Owner, DevConfig.Testers)
	local vip = Passes.check(plr, "VIP") -- yields
	plr:SetAttribute("VIP", vip) -- every client draws the gold ring from it (PlayerGlowController)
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
end

-- Makes the tag again, after a pass that changes it was bought.
function NamepadService:Tag(plr: Player)
	if plr.Character then
		self:OwlOnCharacterAdded(plr, plr.Character)
	end
end

return NamepadService
