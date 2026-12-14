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
	local arrow = buildArrow()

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
