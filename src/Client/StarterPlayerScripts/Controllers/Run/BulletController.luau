local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local ModelBuild = require(ReplicatedStorage.Shared.ModelBuild)

local MAX_DT = 0.25

-- A bullet is the map's ShotBone of its shooter model (an arrow, a stone), moved so its first box (an arrow's shaft)
-- is at the origin and its front at -Z.
local function buildArrow(): Model
	local enemies = Config.Maps[Config.pickMap(ReplicatedStorage:GetAttribute("Map"))].Enemies
	local name, shot = enemies.Shooter, enemies.ShotBone
	local folder =
		ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Enemies"):WaitForChild("Minions"):WaitForChild(name)
	local data = require(folder:WaitForChild(name .. "Data"))
	local boxes, shaft = {}, nil
	for _, box in data.Boxes do
		if box[1] == shot then
			shaft = shaft or box[4]
			local copy = table.clone(box)
			copy[4] -= shaft
			table.insert(boxes, copy)
		end
	end
	local template = ModelBuild(
		{ Bones = { { shot, nil, Vector3.zero } }, Boxes = boxes, Colors = data.Colors, Glow = {} },
		CFrame.identity,
		"Arrow"
	)
	template:ScaleTo(enemies.ShotScale)
	for _, part in template:GetDescendants() do
		if part:IsA("BasePart") then
			part.CastShadow = false
		end
	end
	return template
end

local SOFT = "rbxasset://textures/particles/smoke_main.dds" -- Roblox's own soft round puff
local SPARK = "rbxasset://textures/particles/sparkles_main.dds" -- its soft star

local function emitter(parent: Instance, props: { [string]: any })
	local e = Instance.new("ParticleEmitter")
	for name, value in props do
		(e :: any)[name] = value
	end
	e.Parent = parent
end

-- A round Neon ball with a soft glow that moves with it, a short trail left behind in the world and a few sparks.
-- `look` is the map's ShotOrb: { Color, Size } (Size in studs). A look only; ParticleEmitter.Size is half the drawn width.
local function buildOrb(look): Model
	local model = Instance.new("Model")
	model.Name = "Orb"
	local core = Instance.new("Part")
	core.Name = "Core"
	core.Shape = Enum.PartType.Ball
	core.Material = Enum.Material.Neon
	core.Color = look.Color
	core.Size = Vector3.one * look.Size
	core.Anchored = true
	core.CanCollide, core.CanQuery, core.CanTouch, core.CastShadow = false, false, false, false
	core.Parent = model
	model.PrimaryPart = core
	emitter(core, {
		Texture = SOFT,
		Color = ColorSequence.new(look.Color),
		Size = NumberSequence.new(look.Size * 0.9),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(0.2),
		Rate = 30,
		Speed = NumberRange.new(0),
		Rotation = NumberRange.new(0, 360),
		LightEmission = 0.6,
		LightInfluence = 0,
		LockedToPart = true,
	})
	emitter(core, {
		Texture = SOFT,
		Color = ColorSequence.new(look.Color, look.Color:Lerp(Color3.new(0, 0, 0), 0.5)),
		Size = NumberSequence.new(look.Size * 0.7, 0),
		Transparency = NumberSequence.new(0.35, 1),
		Lifetime = NumberRange.new(0.45, 0.6),
		Rate = 45,
		Speed = NumberRange.new(0),
		Rotation = NumberRange.new(0, 360),
		LightEmission = 0.4,
		LightInfluence = 0,
	})
	emitter(core, {
		Texture = SPARK,
		Color = ColorSequence.new(Color3.fromRGB(235, 215, 255)),
		Size = NumberSequence.new(0.35, 0),
		Transparency = NumberSequence.new(0, 1),
		Lifetime = NumberRange.new(0.4, 0.7),
		Rate = 14,
		Speed = NumberRange.new(2, 5),
		SpreadAngle = Vector2.new(180, 180),
		LightEmission = 1,
		LightInfluence = 0,
	})
	return model
end

local function heading(x: number, z: number, vx: number, vz: number): CFrame
	local at = Vector3.new(x, Config.Shooter.Y, z)
	return CFrame.lookAt(at, at + Vector3.new(vx, 0, vz))
end

-- Draws enemy bullets. They fly straight, so the server sends each once and this moves them; only the
-- server decides hits.
-- shortcut: a client that joins mid-run does not see bullets already in the air (at most Life seconds).
local BulletController = Owl.CreateController({
	Name = "BulletController",
})

function BulletController:OwlInit()
	self.EnemyService = Owl.GetService("EnemyService")
	self.RunDirectorService = Owl.GetService("RunDirectorService")
	self._bullets = {} -- id -> { model, x, z, vx, vz, life }
	self._pool = {}
	self._paused = false
	self._last = os.clock()
end

function BulletController:_release(id: number)
	local b = self._bullets[id]
	if b then
		self._bullets[id] = nil
		b.model.Parent = nil
		table.insert(self._pool, b.model)
	end
end

function BulletController:OwlStart()
	local folder = Instance.new("Folder")
	folder.Name = "Bullets"
	folder.Parent = workspace
	-- A map can draw its shooter's shot as a glowing orb (Enemies.ShotOrb) instead of the model's ShotBone.
	local enemies = Config.Maps[Config.pickMap(ReplicatedStorage:GetAttribute("Map"))].Enemies
	local arrow = if enemies.ShotOrb then buildOrb(enemies.ShotOrb) elseif enemies.Shooter then buildArrow() else nil -- no Shooter on this map: no bullet is ever fired

	self.EnemyService.Bullets:Connect(function(flat: { number })
		for k = 1, #flat, 5 do
			local model = table.remove(self._pool) or arrow:Clone()
			local x, z, vx, vz = flat[k + 1], flat[k + 2], flat[k + 3], flat[k + 4]
			model:PivotTo(heading(x, z, vx, vz))
			model.Parent = folder
			self._bullets[flat[k]] = { model = model, x = x, z = z, vx = vx, vz = vz, life = Config.Shooter.Life }
		end
	end)
	self.EnemyService.BulletsGone:Connect(function(ids: { number })
		for _, id in ids do
			self:_release(id)
		end
	end)
	self.RunDirectorService.Paused:Observe(function(paused: boolean)
		self._paused = paused
	end)
	self.RunDirectorService.State:Observe(function(state: string)
		if state ~= "Running" then
			for id in self._bullets do
				self:_release(id)
			end
		end
	end)

	local parts, cframes = {}, {}
	Owl.Util.Scheduler:OnRender(function()
		local now = os.clock()
		local dt = math.min(now - self._last, MAX_DT)
		self._last = now
		if self._paused then
			return
		end
		table.clear(parts)
		table.clear(cframes)
		for id, b in self._bullets do
			b.life -= dt
			if b.life <= 0 then
				self:_release(id)
				continue
			end
			b.x += b.vx * dt
			b.z += b.vz * dt
			table.insert(parts, b.model.PrimaryPart)
			table.insert(cframes, heading(b.x, b.z, b.vx, b.vz))
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end, { Interval = 0 })
end

return BulletController
