local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Dev = require(ReplicatedStorage.Shared.Dev)
local DevConfig = require(ServerStorage.Config.Dev)
local Passes = require(ServerScriptService.Passes)

local COLORS = {
	Owner = Color3.fromRGB(255, 50, 50),
	Tester = Color3.fromRGB(170, 80, 255),
	VIP = Color3.fromRGB(255, 200, 40),
}
local NAME_HEIGHT, ROLE_HEIGHT = 20, 14 -- pixels: the username, and the smaller tag over it
local WIDTH = 180

-- Over every player's head (owner, 2026-12-12): the username in big white letters, and over it the tag of the owner
-- (red), a tester (purple) or a VIP pass (gold). It is made on the server so it replicates to everyone, in the lobby and in a run, and
-- it goes with the character. It replaces Roblox's own name, which is hidden.
local NamepadService = Owl.CreateService({
	Name = "NamepadService",
})

local function label(parent: Instance, text: string, color: Color3, y: number, height: number)
	local l = Instance.new("TextLabel")
	l.Position = UDim2.fromOffset(0, y)
	l.Size = UDim2.fromOffset(WIDTH, height)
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
	if role == nil and Passes.check(plr, "VIP") then -- yields
		role = "VIP"
	end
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
	gui.Size = UDim2.fromOffset(WIDTH, NAME_HEIGHT + if role then ROLE_HEIGHT else 0)
	gui.SizeOffset = Vector2.new(0, 0.5) -- the bottom edge sits at the offset below, so the username is the lowest line
	gui.StudsOffsetWorldSpace = Vector3.new(0, 1.8, 0)
	gui.MaxDistance = 150
	if role then
		label(gui, role, COLORS[role], 0, ROLE_HEIGHT)
	end
	label(gui, plr.Name, Color3.new(1, 1, 1), if role then ROLE_HEIGHT else 0, NAME_HEIGHT)
	gui.Parent = head
end

-- Makes the tag again, after a pass that changes it was bought.
function NamepadService:Tag(plr: Player)
	if plr.Character then
		self:OwlOnCharacterAdded(plr, plr.Character)
	end
end

return NamepadService
