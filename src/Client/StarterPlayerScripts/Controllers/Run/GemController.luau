local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local GemField = require(ReplicatedStorage.Shared.GemField)

-- Draws XP gems. Gems that existed before this client joined are not replayed (M4 starts the party
-- before the run, so only a late joiner would miss them).
local GemController = Owl.CreateController({
	Name = "GemController",
})

local function ball(name: string, size: Vector3, transparency: number): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = Enum.PartType.Ball
	part.Material = Enum.Material.Neon
	part.Color = Config.Gem.Tiers[1].Color
	part.Size = size
	part.Transparency = transparency
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	return part
end

-- The orb and its halo take the colour of the gem's xp.
local function paint(orb: BasePart, xp: number)
	local color = Config.Gem.Tiers[GemField.tier(Config.Gem.Tiers, xp)].Color
	orb.Color = color
	local halo = orb:FindFirstChild("Halo")
	if halo then
		(halo :: BasePart).Color = color
	end
end

-- Only flying orbs get a trail: hundreds can lie on the ground.
local function addTrail(part: BasePart)
	local left, right = Instance.new("Attachment"), Instance.new("Attachment")
	left.Position = Vector3.new(-Config.Gem.Size.X / 2, 0, 0)
	right.Position = -left.Position
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = left, right
	trail.Color = ColorSequence.new(Config.Gem.TrailColor)
	trail.Transparency = NumberSequence.new(Config.Gem.TrailTransparency, 1)
	trail.Lifetime = Config.Gem.TrailSeconds
	trail.LightEmission = 0.5
	trail.LightInfluence = 0
	trail.FaceCamera = true
	left.Parent, right.Parent, trail.Parent = part, part, part
end

function GemController:OwlInit()
	self.GemService = Owl.GetService("GemService")
	self._parts = {} -- id -> Part
	self._flying = {} -- collected orbs on their way: { part, userId, from, t }
end

function GemController:OwlStart()
	local folder = Instance.new("Folder")
	folder.Name = "Gems"
	folder.Parent = workspace

	-- One Sound: orbs that arrive together restart it instead of stacking up.
	local pickupSound = Instance.new("Sound")
	pickupSound.SoundId = Config.Sound.XpPickup
	pickupSound.Volume = Config.Sound.Volume
	pickupSound.Parent = SoundService
	self._pickupSound = pickupSound

	local template = ball("Orb", Config.Gem.Size, 0)
	ball("Halo", Config.Gem.HaloSize, Config.Gem.HaloTransparency).Parent = template

	self.GemService.Added:Connect(function(flat: { number })
		for k = 1, #flat, 4 do
			local part = template:Clone()
			part:PivotTo(CFrame.new(flat[k + 1], Config.Gem.Y, flat[k + 2]))
			paint(part, flat[k + 3])
			part.Parent = folder
			self._parts[flat[k]] = part
		end
	end)
	self.GemService.Changed:Connect(function(flat: { number })
		for k = 1, #flat, 2 do
			local part = self._parts[flat[k]]
			if part then
				paint(part, flat[k + 1])
			end
		end
	end)
	self.GemService.Collected:Connect(function(flat: { number })
		for k = 1, #flat, 2 do
			local id = flat[k]
			local part = self._parts[id]
			if part then
				self._parts[id] = nil
				addTrail(part)
				table.insert(self._flying, { part = part, userId = flat[k + 1], from = part.Position, t = 0 })
			end
		end
	end)

	local last = os.clock()
	Owl.Util.Scheduler:OnRender(function()
		local now = os.clock()
		self:_fly(now - last)
		last = now
	end, { Interval = 0 })
end

function GemController:_fly(dt: number)
	local flying = self._flying
	for i = #flying, 1, -1 do
		local orb = flying[i]
		orb.t += dt
		local plr = Players:GetPlayerByUserId(orb.userId)
		local char = plr and plr.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		-- The previous t, so the frame that reaches the player is drawn before the orb goes.
		if root and orb.t - dt < Config.Gem.FlySeconds then
			-- Back/In dips below 0 first, so the orb pops away and then rushes in.
			local progress = math.min(orb.t / Config.Gem.FlySeconds, 1)
			local alpha = TweenService:GetValue(progress, Enum.EasingStyle.Back, Enum.EasingDirection.In)
			orb.part:PivotTo(CFrame.new(orb.from:Lerp(root.Position, alpha)))
		else
			if plr == Players.LocalPlayer then
				self._pickupSound.PlaybackSpeed = 1 + (math.random() * 2 - 1) * Config.Sound.XpPitchSpread
				self._pickupSound:Play()
			end
			orb.part:Destroy()
			flying[i] = flying[#flying]
			flying[#flying] = nil
		end
	end
end

return GemController
