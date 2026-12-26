local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local CrestEdge = require(ReplicatedStorage.Shared.CrestEdge)
local ModelAnimator = require(ReplicatedStorage.Shared.ModelAnimator)
local ModelBuild = require(ReplicatedStorage.Shared.ModelBuild)

local BESIDE = CFrame.new(2.8, -2.8, 2.6) -- from the owner: to the right, at the feet (the model's origin), behind
-- A player's two spirits, by the end of the names of their attributes: the crest's, and the second crest's (the Second
-- Crest pass), which stands on the other side of its owner.
local SLOTS = { "", "2" }
local SIDE = { [""] = BESIDE, ["2"] = BESIDE - Vector3.new(2 * BESIDE.X, 0, 0) }
local RUSH = 0.2 -- seconds it takes to flash down the lane
local AFTER = 0.25 -- seconds it stands at the end
local CUTS = 4 -- slashes left down the lane
local ARC = 160 -- degrees each one sweeps
local SWEEP = 0.15 -- seconds of one sweep
local LINGER = 0.3 -- seconds its trail stays
local WAVE = 0.6 -- seconds a beckoning paw goes on waving once the gems come
local SPIN = 0.5 -- seconds a showdown takes to go once round its owner
local SHOTS = 12 -- tracers fired on the way
local ORBIT = 4 -- studs from its owner while it goes round
local HOP = 0.07 -- seconds a belly slide takes from one enemy to the next
local ICE = Color3.fromRGB(150, 220, 255)
local FLAMES = 6 -- pieces a burning lane is lit in
local RUNE = Color3.fromRGB(80, 255, 224) -- a totem's ward
local GOLD = Color3.fromRGB(255, 210, 60)
-- A singularity: the two colours of the Infinity crest's weapons, and what they make together.
local BLUE = Color3.fromRGB(48, 184, 255)
local RED = Color3.fromRGB(255, 40, 56)
local VIOLET = Color3.fromRGB(170, 60, 255)
local PAPER = Color3.fromRGB(255, 244, 205) -- a talisman
local FIRE = Color3.fromRGB(255, 130, 30)
local MIST = Color3.fromRGB(140, 134, 170) -- a smoke bomb; not darker, or it reads as black blobs
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

-- Draws every player's companion spirit, in the lobby and in a run: it floats behind the right shoulder and does its
-- move when the server says so (the attributes SpiritMove and SpiritMoves, SpiritService). What it does is the
-- server's alone. A pause does not stop a move already being drawn (it takes under a second).
local SpiritController = Owl.CreateController({
	Name = "SpiritController",
})

function SpiritController:OwlInit()
	self._spirits = { [""] = {}, ["2"] = {} } -- slot -> player -> { key, def, tier, model, animator, at, move, seen, glow, playing }
	self._ray = RaycastParams.new() -- for the floor under a spirit that walks
	self._ray.FilterType = Enum.RaycastFilterType.Exclude
	self._ray.RespectCanCollide = true
end

function SpiritController:_make(plr: Player, id: string, tier: string, def, slot: string)
	local assets = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Spirits"):WaitForChild(id)
	local data = require(assets:WaitForChild(`{def.Model}Data`))
	local clips = require(assets:WaitForChild(`{def.Model}Clips`))
	local model = ModelBuild(data, CFrame.new(), `Spirit_{plr.UserId}{slot}`)
	-- The model stays solid: a Highlight draws no outline round see-through parts (the owner saw none, 2026-12-24).
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			part.CastShadow = false
		end
	end
	local size = def.Scale * (if tier == "Secret" then 1.15 else 1)
	model:ScaleTo(size)

	-- What tells the tiers apart (owner, 2026-12-24): an outline in the tier's colour, the body left as it is. Not in a
	-- run, where it stands out too much.
	local glow = Instance.new("Highlight")
	glow.FillTransparency = 1
	glow.OutlineColor = CrestEdge.TierColor[tier]
	glow.DepthMode = Enum.HighlightDepthMode.Occluded
	glow.Enabled = ReplicatedStorage:GetAttribute("Mode") ~= "Run"
	glow.Parent = model
	model.Parent = self._folder

	local animator = ModelAnimator.new(model, data, clips)
	animator:Play("Walk", true)
	return {
		key = id .. tier,
		def = def,
		tier = tier,
		model = model,
		animator = animator,
		playing = "Walk",
		seen = plr:GetAttribute("SpiritMoves" .. slot),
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

-- The lane a phoenix leaves burning: flames (the Fire Steps' own) and a glow on the ground, lit a piece at a time as it
-- flies over. shortcut: it burns on real time, so a pause lets the flames out early; hold them if that is noticed.
function SpiritController:_fire(from: CFrame, def)
	local fx = Config.Weapons.FireSteps.Fx
	local piece = def.Length / FLAMES
	for i = 1, FLAMES do
		task.delay((i - 1) / FLAMES * RUSH, function()
			local middle = from * CFrame.new(0, -2.7, -piece * (i - 0.5))
			local glow = self:_glowPart(Enum.PartType.Block, FIRE, middle, Vector3.new(def.Width, 0.1, piece))
			glow.Transparency = 0.7
			local flames = Instance.new("ParticleEmitter")
			flames.Texture = fx.Fire
			flames.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
			flames.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
			flames.LightEmission = 0.3
			flames.LightInfluence = 0
			flames.Size = NumberSequence.new(1.8, 1.2)
			flames.Lifetime = NumberRange.new(0.5, 0.8)
			flames.Speed = NumberRange.new(1, 3)
			flames.Shape = Enum.ParticleEmitterShape.Box
			flames.Rate = 30
			flames.Parent = glow
			task.delay(def.Burn, function()
				flames.Enabled = false
				TweenService:Create(glow, TweenInfo.new(0.6), { Transparency = 1 }):Play()
				task.delay(0.8, glow.Destroy, glow)
			end)
		end)
	end
end

-- The ward round one player for as long as it holds: a see-through bubble that goes where they go.
function SpiritController:_bubble(plr: Player, seconds: number)
	local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if not root or plr:GetAttribute("Down") then
		return
	end
	local bubble = self:_glowPart(Enum.PartType.Ball, RUNE, root.CFrame, Vector3.one * 8)
	bubble.Material = Enum.Material.ForceField
	bubble.Anchored = false
	bubble.Massless = true
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = bubble, root
	weld.Parent = bubble
	task.delay(seconds, bubble.Destroy, bubble)
end

-- A ring that spreads out as far as a move reaches, gold unless told.
function SpiritController:_ring(at: Vector3, radius: number, color: Color3?)
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide, ring.CanQuery, ring.CanTouch = false, false, false
	ring.CastShadow = false
	ring.Material = Enum.Material.Neon
	ring.Color = color or GOLD
	ring.Transparency = 0.6
	ring.Size = Vector3.new(0.1, 4, 4)
	ring.CFrame = CFrame.new(at - Vector3.new(0, 2.8, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = self._folder
	TweenService:Create(ring, TweenInfo.new(0.5), { Transparency = 1, Size = Vector3.new(0.1, radius * 2, radius * 2) })
		:Play()
	task.delay(0.5, ring.Destroy, ring)
end

-- A neon ball or disc that is only seen.
function SpiritController:_glowPart(shape: Enum.PartType, color: Color3, at: CFrame, size: Vector3): Part
	local part = Instance.new("Part")
	part.Shape = shape
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Size = size
	part.CFrame = at
	part.Parent = self._folder
	return part
end

-- A smoke bomb going off: see-through puffs over the whole ground it slows, for as long as the slow lasts.
function SpiritController:_smoke(at: Vector3, radius: number, seconds: number)
	local bed = Instance.new("Part")
	bed.Anchored = true
	bed.CanCollide, bed.CanQuery, bed.CanTouch = false, false, false
	bed.Transparency = 1
	bed.Size = Vector3.new(radius * 1.4, 1, radius * 1.4)
	bed.CFrame = CFrame.new(at - Vector3.new(0, 2, 0))
	local puffs = Instance.new("ParticleEmitter")
	puffs.Texture = SMOKE
	puffs.Color = ColorSequence.new(MIST)
	puffs.LightEmission = 0
	puffs.Size = NumberSequence.new(3, 4.5)
	puffs.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(0.7, 0.65),
		NumberSequenceKeypoint.new(1, 1),
	})
	puffs.Lifetime = NumberRange.new(seconds * 0.6, seconds)
	puffs.Speed = NumberRange.new(0.3, 1.5)
	puffs.SpreadAngle = Vector2.new(70, 70)
	puffs.Rotation = NumberRange.new(0, 360)
	puffs.RotSpeed = NumberRange.new(-30, 30)
	puffs.Shape = Enum.ParticleEmitterShape.Box
	puffs.Rate = 0
	puffs.Parent = bed
	bed.Parent = self._folder
	puffs:Emit(45)
	task.delay(seconds, bed.Destroy, bed)
end

-- A ball of light that swells as far as a move hurts and fades.
function SpiritController:_blast(at: Vector3, color: Color3, radius: number)
	local blast = self:_glowPart(Enum.PartType.Ball, color, CFrame.new(at), Vector3.one * 4)
	blast.Transparency = 0.25
	TweenService:Create(blast, TweenInfo.new(0.45, Enum.EasingStyle.Quart), {
		Size = Vector3.one * radius * 2,
		Transparency = 1,
	}):Play()
	task.delay(0.45, blast.Destroy, blast)
end

-- Paper talismans fly from the spirit to the points of a star round the spot, the star is drawn between them while the
-- enemies are held, then it goes up in fire.
function SpiritController:_seal(from: Vector3, at: Vector3, def)
	local seconds, flight = def.Windup, 0.25
	local points = {}
	for i = 1, def.Seals do
		local angle = (i - 1) / def.Seals * math.pi * 2
		points[i] = at + Vector3.new(math.sin(angle) * def.Radius * 0.85, -2.6, math.cos(angle) * def.Radius * 0.85)
	end
	local flying = TweenInfo.new(flight)
	for i, point in points do
		local stand = CFrame.lookAt(point + Vector3.new(0, 1.4, 0), Vector3.new(at.X, point.Y + 1.4, at.Z))
		local paper = self:_glowPart(Enum.PartType.Block, PAPER, CFrame.new(from), Vector3.new(1.4, 2.4, 0.15))
		paper.Material = Enum.Material.SmoothPlastic
		local mark = self:_glowPart(Enum.PartType.Block, RED, CFrame.new(from), Vector3.new(0.35, 1.7, 0.25))
		for _, part in { paper, mark } do
			TweenService:Create(part, flying, { CFrame = stand }):Play()
			task.delay(seconds, part.Destroy, part)
		end
		-- To the point two on, which draws a five-pointed star.
		local other = points[(i + 1) % def.Seals + 1]
		task.delay(flight, function()
			local line = self:_glowPart(
				Enum.PartType.Block,
				RED,
				CFrame.lookAt((point + other) / 2, other),
				Vector3.new(0.25, 0.15, (other - point).Magnitude)
			)
			task.delay(seconds - flight, line.Destroy, line)
		end)
	end
	task.delay(seconds, function()
		self:_blast(at, FIRE, def.Radius)
		self:_ring(at, def.Radius, RED)
	end)
end

-- A blue orb and a red one fall into each other while the enemies are pulled, rings closing round them, then the violet
-- blast as far as it hurts.
function SpiritController:_singularity(at: Vector3, def)
	local seconds = def.Windup
	local falling = TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	for i, color in { BLUE, RED } do
		local side = if i == 1 then 7 else -7
		local orb = self:_glowPart(Enum.PartType.Ball, color, CFrame.new(at + Vector3.new(side, 0, 0)), Vector3.one * 2)
		TweenService:Create(orb, falling, { Position = at, Size = Vector3.one * 4 }):Play()
		task.delay(seconds, orb.Destroy, orb)
	end
	local flat = CFrame.new(at - Vector3.new(0, 2.8, 0)) * CFrame.Angles(0, 0, math.rad(90))
	local each = seconds / 3
	for i = 0, 2 do
		task.delay(i * each, function()
			local across = Vector3.new(0.1, def.Radius * 2, def.Radius * 2)
			local ring = self:_glowPart(Enum.PartType.Cylinder, VIOLET, flat, across)
			ring.Transparency = 0.85
			TweenService:Create(ring, TweenInfo.new(each), { Size = Vector3.new(0.1, 2, 2), Transparency = 0.4 }):Play()
			task.delay(each, ring.Destroy, ring)
		end)
	end
	task.delay(seconds, function()
		self:_blast(at, VIOLET, def.Radius)
		self:_ring(at, def.Radius, RED)
		self:_ring(at, def.Radius * 0.7, BLUE)
	end)
end

-- One tracer out from the guns.
function SpiritController:_shot(from: Vector3, way: Vector3, reach: number)
	local tracer = Instance.new("Part")
	tracer.Anchored = true
	tracer.CanCollide, tracer.CanQuery, tracer.CanTouch = false, false, false
	tracer.CastShadow = false
	tracer.Material = Enum.Material.Neon
	tracer.Color = GOLD
	tracer.Size = Vector3.new(0.25, 0.25, 2.5)
	tracer.CFrame = CFrame.lookAlong(from, way)
	tracer.Parent = self._folder
	TweenService:Create(tracer, TweenInfo.new(0.15, Enum.EasingStyle.Linear), {
		CFrame = tracer.CFrame + way * reach,
		Transparency = 0.6,
	}):Play()
	task.delay(0.15, tracer.Destroy, tracer)
end

-- A belly slide through the ones the server struck (swing: the seconds of the freeze, then x, z, iced of each in turn).
function SpiritController:Slide(userId: number, swing: { number })
	local plr = Players:GetPlayerByUserId(userId)
	-- Only one of a player's two spirits can be the one that slides: two crests are never the same.
	local spirit = nil
	for _, slot in SLOTS do
		local mine = plr and self._spirits[slot][plr]
		if mine and mine.def.Hops then
			spirit = mine
		end
	end
	if not spirit then
		return
	end
	local points, iced = { spirit.at.Position }, {}
	for k = 2, #swing, 3 do
		table.insert(points, Vector3.new(swing[k], spirit.at.Y, swing[k + 1]))
		iced[#points] = swing[k + 2] == 1
	end
	spirit.slide = { points = points, iced = iced, seconds = swing[1], t = 0, passed = 1 }
end

-- The ice block over one it passes, the Frost Nova's own, for as long as that one stays frozen.
function SpiritController:_iceBlock(spot: Vector3, seconds: number)
	local fx = Config.Weapons.FrostNova.Fx
	local size = Vector3.one * fx.BlockSize
	local at = CFrame.new(spot.X, fx.BlockSize / 2, spot.Z) * CFrame.Angles(0, math.random() * math.pi, 0)
	local block = self:_glowPart(Enum.PartType.Block, fx.BlockColor, at, size * 0.5)
	block.Material = Enum.Material.Ice
	block.Transparency = fx.BlockAlpha
	TweenService:Create(block, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = size })
		:Play()
	task.delay(seconds, block.Destroy, block)
end

-- Takes a sliding spirit on, leaving an icy track, and ice round each one it passes that lives (a burst on the others). Returns how it lies on its belly, or
-- nothing once it is through; it then goes back to its owner as it always follows.
function SpiritController:_slide(spirit, dt: number): CFrame?
	local slide = spirit.slide
	local points = slide.points
	slide.t += dt
	local done = math.min(math.floor(slide.t / HOP), #points - 1)
	while slide.passed <= done do
		local from, to = points[slide.passed], points[slide.passed + 1]
		slide.passed += 1
		local length = (to - from).Magnitude
		if length > 0.1 then
			local low = Vector3.new(0, 0.2, 0)
			local track = self:_glowPart(
				Enum.PartType.Block,
				ICE,
				CFrame.lookAt((from + to) / 2 + low, to + low),
				Vector3.new(1.4, 0.2, length)
			)
			track.Transparency = 0.3
			TweenService:Create(track, TweenInfo.new(0.5), { Transparency = 1, Size = Vector3.new(0.2, 0.1, length) })
				:Play()
			task.delay(0.5, track.Destroy, track)
		end
		if slide.iced[slide.passed] then
			self:_iceBlock(to, slide.seconds - slide.t)
		else
			self:_blast(to + Vector3.new(0, 1, 0), ICE, 3)
		end
	end
	if done >= #points - 1 then
		spirit.slide = nil
		return nil
	end
	local from, to = points[done + 1], points[done + 2]
	local way = (to - from) * Vector3.new(1, 0, 1)
	local position = from:Lerp(to, slide.t / HOP - done)
	spirit.at = CFrame.lookAlong(position, if way.Magnitude > 1e-3 then way.Unit else spirit.at.LookVector)
	-- Head first, belly down; the model's origin is at its feet.
	return spirit.at * CFrame.new(0, 0.8, 1.5) * CFrame.Angles(math.rad(-90), 0, 0)
end

-- The same spot beside the owner, put on whatever is under it, so a spirit that walks stays down when its owner jumps.
function SpiritController:_onGround(at: CFrame, root: BasePart): CFrame
	local skip = { self._folder }
	for _, plr in Players:GetPlayers() do
		if plr.Character then
			table.insert(skip, plr.Character)
		end
	end
	self._ray.FilterDescendantsInstances = skip
	local hit = workspace:Raycast(Vector3.new(at.X, root.Position.Y + 2, at.Z), Vector3.new(0, -60, 0), self._ray)
	return at.Rotation + Vector3.new(at.X, if hit then hit.Position.Y else at.Y, at.Z)
end

function SpiritController:_drop(plr: Player, slot: string)
	local spirit = self._spirits[slot][plr]
	if spirit then
		spirit.model:Destroy()
		self._spirits[slot][plr] = nil
	end
end

function SpiritController:_draw(plr: Player, dt: number, slot: string)
	local id = plr:GetAttribute("Spirit" .. slot)
	local tier = plr:GetAttribute("SpiritTier" .. slot)
	local beside = SIDE[slot]
	local def = Config.Spirits[id or ""]
	local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if not def or not tier or not root or plr:GetAttribute("Down") then
		self:_drop(plr, slot)
		return
	end
	local spirit = self._spirits[slot][plr]
	if spirit and spirit.key ~= id .. tier then
		self:_drop(plr, slot)
		spirit = nil
	end
	if not spirit then
		spirit = self:_make(plr, id, tier, def, slot)
		self._spirits[slot][plr] = spirit
	end

	local moves = plr:GetAttribute("SpiritMoves" .. slot)
	if moves ~= spirit.seen then
		spirit.seen = moves
		spirit.move = { from = plr:GetAttribute("SpiritMove" .. slot), t = 0, done = false }
	end

	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	local facing = CFrame.lookAlong(root.Position, if look.Magnitude > 1e-3 then look.Unit else Vector3.new(0, 0, -1))
	local target = if def.Ground
		then self:_onGround(facing * beside, root)
		else facing * beside * CFrame.new(0, math.sin(os.clock() * 2) * 0.3, 0)
	local last = spirit.at
	local arm = nil -- degrees the bone def.Arm is turned while it does its move

	local move = spirit.move
	local dashing = move ~= nil and def.Length ~= nil -- only a lane is run down
	if move then
		move.t += dt
	end
	if move and dashing then
		local along = math.clamp((move.t - def.Windup) / RUSH, 0, 1)
		spirit.at = move.from * CFrame.new(0, beside.Y, -def.Length * along)
		if not def.Burn then
			arm = if along == 0 then 60 else -85 -- raised, then cut
		end
		if along > 0 and not move.done then
			move.done = true
			if def.Burn then
				self:_fire(move.from, def)
			else
				self:_cut(move.from, def)
			end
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
		if move and def.Smoke then
			arm = if move.t < def.Windup then 100 else -30 -- raised, then thrown down
			if move.t >= def.Windup and not move.done then
				move.done = true
				self:_smoke(root.Position, def.Smoke, def.SlowSeconds)
				self:_ring(root.Position, def.Smoke, VIOLET)
			end
			if move.t >= def.Windup + WAVE then
				spirit.move = nil
			end
		elseif move and (def.Strikes or def.Drain) then
			arm = -30 -- the jaw open; the bolts, or the drained soul, are drawn by WeaponFxController
			if move.t >= def.Windup + WAVE then
				spirit.move = nil
			end
		elseif move and def.Hops then
			arm = 160 -- the sword held out ahead; Slide takes it off when the server has struck
			if move.t >= def.Windup + WAVE then
				spirit.move = nil
			end
		elseif move and def.Ward then
			arm = 15 * math.sin(move.t * 25) -- the totem shakes
			if move.t >= def.Windup and not move.done then
				move.done = true
				for _, other in Players:GetPlayers() do
					self:_bubble(other, def.Ward)
				end
				self:_ring(root.Position, def.Near, RUNE)
			end
			if move.t >= def.Windup + WAVE then
				spirit.move = nil
			end
		elseif move and def.Gold then
			arm = 55 + 25 * math.sin(move.t * 22) -- pats its belly; CoinController draws the coins
			if move.t >= def.Windup + WAVE then
				spirit.move = nil
			end
		elseif move and def.Ray then
			arm = if move.t < def.Windup then 70 else -30 -- the wand raised, then flicked; WeaponFxController draws the ray
			spirit.at = CFrame.lookAlong(spirit.at.Position, move.from.LookVector) -- it faces the one it shoots
			if move.t >= def.Windup + WAVE then
				spirit.move = nil
			end
		elseif move and def.Radius then
			arm = if def.Seals then 18 else -25 + 12 * math.sin(move.t * 20) -- a lifted head, or lashing tails
			if not move.done then
				move.done = true
				if def.Seals then
					self:_seal(spirit.at.Position + Vector3.new(0, 2, 0), move.from.Position, def)
				else
					self:_singularity(move.from.Position, def)
				end
			end
			if move.t >= def.Windup then
				spirit.move = nil
			end
		elseif move and def.Push then
			arm = 30 -- both guns levelled
			if move.t >= def.Windup then
				-- Once round its owner, facing out and firing.
				local along = math.min((move.t - def.Windup) / SPIN, 1)
				local out = CFrame.new(root.Position.X, spirit.at.Y, root.Position.Z)
					* CFrame.Angles(0, along * math.pi * 2, 0)
					* CFrame.new(0, 0, -ORBIT)
				spirit.at = out
				if not move.done then
					move.done, move.shots = true, 0
					self:_ring(root.Position, def.Push)
				end
				while move.shots < math.floor(along * SHOTS) do
					move.shots += 1
					local way = CFrame.Angles(0, move.shots / SHOTS * math.pi * 2, 0).LookVector
					self:_shot(out.Position + Vector3.new(0, 1.5, 0), way, def.Push)
				end
				if along >= 1 then
					spirit.move = nil
				end
			end
		elseif move then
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

	local lying = if spirit.slide then self:_slide(spirit, dt) else nil
	spirit.model:PivotTo(lying or spirit.at)
	if def.Ground then
		-- Walks while it gets somewhere, stands when it does not.
		local playing = if last and (spirit.at.Position - last.Position).Magnitude > dt * 1.5 then "Walk" else "Idle"
		if playing ~= spirit.playing then
			spirit.playing = playing
			spirit.animator:Play(playing, true)
		end
	end
	spirit.animator:Step(dt)
	if arm then
		spirit.animator.Motors[def.Arm].Transform = CFrame.Angles(math.rad(arm), 0, 0)
		if def.OtherArm then
			spirit.animator.Motors[def.OtherArm].Transform = CFrame.Angles(math.rad(arm), 0, 0)
		end
	end
	if tier == "Rainbow" then
		spirit.glow.OutlineColor = Color3.fromHSV((os.clock() * 0.3) % 1, 0.8, 1)
	end
end

function SpiritController:OwlStart()
	self._folder = Instance.new("Folder")
	self._folder.Name = "Spirits"
	self._folder.Parent = workspace
	Players.PlayerRemoving:Connect(function(plr)
		for _, slot in SLOTS do
			self:_drop(plr, slot)
		end
	end)
	-- OnRender is one-shot unless it has an Interval; 0 runs it every frame.
	Owl.Util.Scheduler:OnRender(function()
		local now = os.clock()
		local step = math.min(now - (self._last or now), 0.1)
		self._last = now
		for _, plr in Players:GetPlayers() do
			for _, slot in SLOTS do
				self:_draw(plr, step, slot)
			end
		end
	end, { Interval = 0 })
end

return SpiritController
