-- The Gold coin effect, client only: a coin pops up where an enemy died, spins and glows, and is sucked into the local
-- player from any distance, like an XP orb. It never lies on the ground and nothing is picked up: it only shows what
-- the server already counts. Used by the run's CoinController and by the /coindemo command. Numbers: Config.CoinFx.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)

local BACK_DIP = 20 -- past this many studs the pull's step backwards stops growing with the distance

local CoinFx = { paused = false }

local flying: { any } = {}
local template: BasePart? = nil
local folder: Folder
local sound: Sound

-- The owner's coin model (Assets/Coin), one textured MeshPart with its face along Z, plus a light and a trail.
local function build(): BasePart
	local fx = Config.CoinFx
	local model = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Coin"):WaitForChild("Coin")
	local part = (model:FindFirstChildWhichIsA("MeshPart", true) :: MeshPart):Clone()
	part.Name = "Coin"
	part.Size *= fx.Size / part.Size.X
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false

	local light = Instance.new("PointLight")
	light.Color = fx.Color
	light.Brightness = fx.LightBrightness
	light.Range = fx.LightRange
	light.Shadows = false
	light.Parent = part

	-- Along Y, which the spin leaves upright, so the trail keeps its width.
	local top, bottom = Instance.new("Attachment"), Instance.new("Attachment")
	top.Position = Vector3.new(0, part.Size.Y * 0.35, 0)
	bottom.Position = -top.Position
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = top, bottom
	trail.Color = ColorSequence.new(fx.Color)
	trail.Transparency = NumberSequence.new(0.3, 1)
	trail.Lifetime = fx.TrailSeconds
	trail.LightEmission = 0.5
	trail.LightInfluence = 0
	trail.FaceCamera = true
	top.Parent, bottom.Parent, trail.Parent = part, part, part
	return part
end

local function step(dt: number)
	local fx = Config.CoinFx
	local char = Players.LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	for i = #flying, 1, -1 do
		local coin = flying[i]
		coin.t += dt
		-- The previous t, so the frame that reaches the player is drawn before the coin goes (MISTAKE.md 14).
		if root and coin.t - dt < fx.PopSeconds + fx.FlySeconds then
			local at
			if coin.t < fx.PopSeconds then
				local up =
					TweenService:GetValue(coin.t / fx.PopSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
				at = coin.from + Vector3.new(0, fx.Pop * up, 0)
			else
				local top = coin.from + Vector3.new(0, fx.Pop, 0)
				local progress = math.min((coin.t - fx.PopSeconds) / fx.FlySeconds, 1)
				-- Back/In, as the XP orbs: the coin pulls back a little and then rushes in.
				local alpha = TweenService:GetValue(progress, Enum.EasingStyle.Back, Enum.EasingDirection.In)
				if alpha < 0 then
					alpha *= math.min(1, BACK_DIP / math.max(1, (root.Position - top).Magnitude))
				end
				at = top:Lerp(root.Position, alpha)
			end
			coin.part.CFrame = CFrame.new(at) * CFrame.Angles(0, coin.t * fx.SpinSpeed, 0)
		else
			sound:Play()
			coin.part:Destroy()
			flying[i] = flying[#flying]
			flying[#flying] = nil
		end
	end
end

local function setup()
	template = build()
	folder = Instance.new("Folder")
	folder.Name = "Coins"
	folder.Parent = workspace

	-- One Sound, so coins that arrive together restart it instead of stacking up. In SoundService, so the Settings SFX
	-- switch mutes it with the rest (SettingsWindow).
	sound = Instance.new("Sound")
	sound.Name = "Coin"
	sound.SoundId = Config.Sound.Coin
	sound.Volume = Config.Sound.Volume
	sound.Parent = SoundService

	local last = os.clock()
	Owl.Util.Scheduler:OnRender(function()
		local now = os.clock()
		if not CoinFx.paused then
			step(now - last)
		end
		last = now
	end, { Interval = 0 })
end

-- One coin from `from`. Past Config.CoinFx.Max coins in the air it is skipped.
function CoinFx.spawn(from: Vector3)
	if template == nil then
		setup()
	end
	if #flying >= Config.CoinFx.Max then
		return
	end
	local part = (template :: BasePart):Clone()
	part.CFrame = CFrame.new(from)
	part.Parent = folder
	table.insert(flying, { part = part, from = from, t = 0 })
end

return CoinFx
