local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)

-- A flat ring on the ground under the player's own character in the lobby and in a run, so they can tell which one is
-- theirs. Looks only, local to this client: other players do not get one. In the chat the owner, the testers and VIPs
-- have their tag, in its colour, before their name.
local PlayerGlowController = Owl.CreateController({
	Name = "PlayerGlowController",
})

local function addGlow(character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root or character:FindFirstChild("PlayerRing") then
		return
	end
	-- A thin invisible block with a round frame on its top face, glowing (no lighting).
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local drop = (humanoid and humanoid.HipHeight or 2) + root.Size.Y / 2 - 0.08 -- from the root down to just over the floor
	local ring = Instance.new("Part")
	ring.Name = "PlayerRing"
	ring.Size = Vector3.new(Config.PlayerGlow.RingSize, 0.1, Config.PlayerGlow.RingSize)
	ring.Transparency = 1
	ring.CanCollide, ring.CanQuery, ring.CanTouch, ring.CastShadow, ring.Massless = false, false, false, false, true
	ring.CFrame = root.CFrame * CFrame.new(0, -drop, 0)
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
	disc.BackgroundColor3 = Config.PlayerGlow.Color
	disc.BackgroundTransparency = Config.PlayerGlow.RingFillTransparency
	disc.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = disc
	local stroke = Instance.new("UIStroke")
	stroke.Color = Config.PlayerGlow.Color
	stroke.Thickness = 200 * Config.PlayerGlow.RingEdge
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = disc
end

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function PlayerGlowController:OwlStart()
	local plr = Players.LocalPlayer
	plr.CharacterAdded:Connect(addGlow)
	if plr.Character then
		task.spawn(addGlow, plr.Character)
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
