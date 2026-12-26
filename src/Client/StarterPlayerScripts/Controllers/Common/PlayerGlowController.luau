local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)

-- Flat rings on the ground in the lobby and in a run: a blue one under the player's own character, so they can tell
-- which one is theirs (nobody else gets one), and a wider gold one under every VIP. In the chat the owner, the testers
-- and VIPs have their tag, in its colour, before their name. Looks only.
local PlayerGlowController = Owl.CreateController({
	Name = "PlayerGlowController",
})

-- `lower` sinks it a little, so two rings under one character do not fight for the same face; `fill` is how see-through
-- the disc inside the edge is.
local function addRing(character: Model, name: string, size: number, color: Color3, fill: number, lower: number)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root or character:FindFirstChild(name) then
		return
	end
	-- A thin invisible block with a round frame on its top face, glowing (no lighting).
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local drop = (humanoid and humanoid.HipHeight or 2) + root.Size.Y / 2 - 0.08 -- from the root down to just over the floor
	local ring = Instance.new("Part")
	ring.Name = name
	ring.Size = Vector3.new(size, 0.1, size)
	ring.Transparency = 1
	ring.CanCollide, ring.CanQuery, ring.CanTouch, ring.CastShadow, ring.Massless = false, false, false, false, true
	ring.CFrame = root.CFrame * CFrame.new(0, -drop - lower, 0)
	ring.Parent = character
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = root, ring
	weld.Parent = ring
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.LightInfluence = 0
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(200, 200)
	gui.Parent = ring
	local disc = Instance.new("Frame")
	disc.AnchorPoint = Vector2.new(0.5, 0.5) -- the edge is drawn outside the frame, so the frame leaves room for it
	disc.Position = UDim2.fromScale(0.5, 0.5)
	disc.Size = UDim2.fromScale(1 - 2 * Config.PlayerGlow.RingEdge, 1 - 2 * Config.PlayerGlow.RingEdge)
	disc.BackgroundColor3 = color
	disc.BackgroundTransparency = fill
	disc.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = disc
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = 200 * Config.PlayerGlow.RingEdge
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = disc
end

local function watch(plr: Player)
	local function draw()
		local character, glow = plr.Character, Config.PlayerGlow
		if character == nil then
			return
		end
		if plr == Players.LocalPlayer then
			addRing(character, "PlayerRing", glow.RingSize, glow.Color, glow.RingFillTransparency, 0)
		end
		if plr:GetAttribute("VIP") and plr.Character == character then
			addRing(character, "VipRing", glow.VipRingSize, glow.VipColor, 1, 0.02)
		end
	end
	plr.CharacterAdded:Connect(draw)
	plr:GetAttributeChangedSignal("VIP"):Connect(draw)
	task.spawn(draw)
end

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function PlayerGlowController:OwlStart()
	Players.PlayerAdded:Connect(watch)
	for _, plr in Players:GetPlayers() do
		watch(plr)
	end

	TextChatService.OnIncomingMessage = function(message: TextChatMessage)
		local source = message.TextSource
		local sender = source and Players:GetPlayerByUserId(source.UserId)
		local role = sender and sender:GetAttribute("Role")
		local color = role and Config.Namepad.Colors[role]
		if not color then
			return nil
		end
		local look = Instance.new("TextChatMessageProperties")
		look.PrefixText = `<font color="#{color:ToHex()}">[{role}]</font> {message.PrefixText}`
		return look
	end
end

return PlayerGlowController
