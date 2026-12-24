local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local CrestEdge = require(ReplicatedStorage.Shared.CrestEdge)
local ModelAnimator = require(ReplicatedStorage.Shared.ModelAnimator)
local ModelBuild = require(ReplicatedStorage.Shared.ModelBuild)

local BESIDE = CFrame.new(2.8, -2.8, 2.6) -- from the owner: to the right, at the feet (the model's origin), behind
local RUSH = 0.2 -- seconds it takes to flash down the lane
local AFTER = 0.25 -- seconds it stands at the end
local CUTS = 4 -- slashes left down the lane
local ARC = 160 -- degrees each one sweeps
local SWEEP = 0.15 -- seconds of one sweep
local LINGER = 0.3 -- seconds its trail stays
local WAVE = 0.6 -- seconds a beckoning paw goes on waving once the gems come
local GOLD = Color3.fromRGB(255, 210, 60)

-- Draws every player's companion spirit, in the lobby and in a run: it floats behind the right shoulder and does its
-- move when the server says so (the attributes SpiritMove and SpiritMoves, SpiritService). What it does is the
-- server's alone. A pause does not stop a move already being drawn (it takes under a second).
local SpiritController = Owl.CreateController({
	Name = "SpiritController",
})

function SpiritController:OwlInit()
	self._spirits = {} -- player -> { key, def, tier, model, animator, at, move, seen, glow }
end

function SpiritController:_make(plr: Player, id: string, tier: string, def)
	local assets = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Spirits"):WaitForChild(id)
	local data = require(assets:WaitForChild(`{def.Model}Data`))
	local clips = require(assets:WaitForChild(`{def.Model}Clips`))
	local model = ModelBuild(data, CFrame.new(), `Spirit_{plr.UserId}`)
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			part.Transparency = def.SeeThrough
			part.CastShadow = false
		end
	end
	local size = def.Scale * (if tier == "Secret" then 1.15 else 1)
	model:ScaleTo(size)

	local glow = nil
	if tier ~= "Basic" then
		glow = Instance.new("Highlight")
		glow.FillTransparency = 1
		glow.OutlineColor = CrestEdge.TierColor[tier]
		glow.DepthMode = Enum.HighlightDepthMode.Occluded
		glow.Parent = model
	end
	if tier == "Rainbow" or tier == "Secret" then
		local root = model.PrimaryPart
		local low = Instance.new("Attachment")
		low.Position = Vector3.new(0, 1.5, 0)
		low.Parent = root
		local high = Instance.new("Attachment")
		high.Position = Vector3.new(0, 3.5, 0)
		high.Parent = root
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = low, high
		trail.Color = ColorSequence.new(CrestEdge.TierColor[tier])
		trail.Transparency = NumberSequence.new(0.5, 1)
		trail.Lifetime = 0.4
		trail.Parent = root
	end
	model.Parent = self._folder

	local animator = ModelAnimator.new(model, data, clips)
	animator:Play("Walk", true)
	return {
		key = id .. tier,
		def = def,
		tier = tier,
		model = model,
		animator = animator,
		seen = plr:GetAttribute("SpiritMoves"),
		glow = glow,
	}
end

-- The slashes left down the lane as it flashes through, turning left and right: the Katana's own trail (white at the
-- blade, fading to red), swept by an unseen blade (owner, 2026-12-24).
function SpiritController:_cut(from: CFrame, def)
	local fx = Config.Weapons.Katana.Fx
	local reach = def.Width * 0.7
	for i = 1, CUTS do
		local side = if i % 2 == 0 then -1 else 1
		local middle = from
			* CFrame.new(0, -1, -def.Length * (i - 0.5) / CUTS)
			* CFrame.Angles(0, 0, math.rad(side * 15))
		local blade = Instance.new("Part")
		blade.Anchored = true
		blade.CanCollide, blade.CanQuery, blade.CanTouch = false, false, false
		blade.Transparency = 1
		blade.Size = Vector3.one
		blade.CFrame = middle * CFrame.Angles(0, math.rad(side * ARC / 2), 0)
		local inner, tip = Instance.new("Attachment"), Instance.new("Attachment")
		inner.Position, tip.Position = Vector3.new(0, 0, -reach * 0.4), Vector3.new(0, 0, -reach)
		inner.Parent, tip.Parent = blade, blade
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = inner, tip
		trail.Lifetime = LINGER
		trail.Color = ColorSequence.new(fx.TrailColorStart, fx.TrailColorEnd)
		trail.Transparency = NumberSequence.new(0.35, 1)
		trail.LightEmission = fx.TrailEmission
		trail.Enabled = false
		trail.Parent = blade
		blade.Parent = self._folder
		local wait = (i - 1) / CUTS * RUSH -- each one as the spirit passes
		task.delay(wait, function()
			trail.Enabled = true
			local finish = middle * CFrame.Angles(0, math.rad(-side * ARC / 2), 0)
			TweenService:Create(blade, TweenInfo.new(SWEEP, Enum.EasingStyle.Linear), { CFrame = finish }):Play()
		end)
		task.delay(wait + SWEEP + LINGER, blade.Destroy, blade)
	end
end

-- A gold ring that spreads out as far as the gems are pulled from.
function SpiritController:_ring(at: Vector3, radius: number)
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide, ring.CanQuery, ring.CanTouch = false, false, false
	ring.CastShadow = false
	ring.Material = Enum.Material.Neon
	ring.Color = GOLD
	ring.Transparency = 0.6
	ring.Size = Vector3.new(0.1, 4, 4)
	ring.CFrame = CFrame.new(at - Vector3.new(0, 2.8, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = self._folder
	TweenService:Create(ring, TweenInfo.new(0.5), { Transparency = 1, Size = Vector3.new(0.1, radius * 2, radius * 2) })
		:Play()
	task.delay(0.5, ring.Destroy, ring)
end

function SpiritController:_drop(plr: Player)
	local spirit = self._spirits[plr]
	if spirit then
		spirit.model:Destroy()
		self._spirits[plr] = nil
	end
end

function SpiritController:_draw(plr: Player, dt: number)
	local id = plr:GetAttribute("Spirit")
	local tier = plr:GetAttribute("SpiritTier")
	local def = Config.Spirits[id or ""]
	local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if not def or not tier or not root or plr:GetAttribute("Down") then
		self:_drop(plr)
		return
	end
	local spirit = self._spirits[plr]
	if spirit and spirit.key ~= id .. tier then
		self:_drop(plr)
		spirit = nil
	end
	if not spirit then
		spirit = self:_make(plr, id, tier, def)
		self._spirits[plr] = spirit
	end

	local moves = plr:GetAttribute("SpiritMoves")
	if moves ~= spirit.seen then
		spirit.seen = moves
		spirit.move = { from = plr:GetAttribute("SpiritMove"), t = 0, done = false }
	end

	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	local facing = CFrame.lookAlong(root.Position, if look.Magnitude > 1e-3 then look.Unit else Vector3.new(0, 0, -1))
	local target = facing * BESIDE * CFrame.new(0, math.sin(os.clock() * 2) * 0.3, 0)
	local arm = nil -- degrees the bone def.Arm is turned while it does its move

	local move = spirit.move
	local dashing = move ~= nil and not def.Gather
	if move then
		move.t += dt
	end
	if move and dashing then
		local along = math.clamp((move.t - def.Windup) / RUSH, 0, 1)
		spirit.at = move.from * CFrame.new(0, BESIDE.Y, -def.Length * along)
		arm = if along == 0 then 60 else -85 -- raised, then cut
		if along > 0 and not move.done then
			move.done = true
			self:_cut(move.from, def)
		end
		if move.t >= def.Windup + RUSH + AFTER then
			spirit.move = nil
		end
	else
		if not spirit.at or (spirit.at.Position - target.Position).Magnitude > 60 then
			spirit.at = target
		else
			spirit.at = spirit.at:Lerp(target, 1 - math.exp(-8 * dt))
		end
		if move then
			arm = -20 + 35 * math.sin(move.t * 18) -- the paw waves
			if move.t >= def.Windup and not move.done then
				move.done = true
				self:_ring(root.Position, def.Gather)
			end
			if move.t >= def.Windup + WAVE then
				spirit.move = nil
			end
		end
	end

	spirit.model:PivotTo(spirit.at)
	spirit.animator:Step(dt)
	if arm then
		spirit.animator.Motors[def.Arm].Transform = CFrame.Angles(math.rad(arm), 0, 0)
	end
	if spirit.glow and tier == "Rainbow" then
		spirit.glow.OutlineColor = Color3.fromHSV((os.clock() * 0.3) % 1, 0.8, 1)
	end
end

function SpiritController:OwlStart()
	self._folder = Instance.new("Folder")
	self._folder.Name = "Spirits"
	self._folder.Parent = workspace
	Players.PlayerRemoving:Connect(function(plr)
		self:_drop(plr)
	end)
	-- OnRender is one-shot unless it has an Interval; 0 runs it every frame.
	Owl.Util.Scheduler:OnRender(function()
		local now = os.clock()
		local step = math.min(now - (self._last or now), 0.1)
		self._last = now
		for _, plr in Players:GetPlayers() do
			self:_draw(plr, step)
		end
	end, { Interval = 0 })
end

return SpiritController
