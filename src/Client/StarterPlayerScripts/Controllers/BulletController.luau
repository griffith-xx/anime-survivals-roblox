local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)

local MAX_DT = 0.25

-- Draws enemy bullets. They fly straight, so the server sends each once and this moves them; only the
-- server decides hits.
-- shortcut: a client that joins mid-run does not see bullets already in the air (at most Life seconds).
local BulletController = Owl.CreateController({
	Name = "BulletController",
})

function BulletController:OwlInit()
	self.EnemyService = Owl.GetService("EnemyService")
	self.RunDirectorService = Owl.GetService("RunDirectorService")
	self._bullets = {} -- id -> { part, x, z, vx, vz, life }
	self._pool = {}
	self._paused = false
	self._last = os.clock()
end

function BulletController:_release(id: number)
	local b = self._bullets[id]
	if b then
		self._bullets[id] = nil
		b.part.Parent = nil
		table.insert(self._pool, b.part)
	end
end

function BulletController:_acquire(): Part
	local part = table.remove(self._pool)
	if part == nil then
		local cfg = Config.Shooter
		part = Instance.new("Part")
		part.Shape = Enum.PartType.Ball
		part.Size = Vector3.one * cfg.Size
		part.Color = cfg.Color
		part.Material = Enum.Material.Neon
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
	end
	return part
end

function BulletController:OwlStart()
	local folder = Instance.new("Folder")
	folder.Name = "Bullets"
	folder.Parent = workspace

	self.EnemyService.Bullets:Connect(function(flat: { number })
		for k = 1, #flat, 5 do
			local part = self:_acquire()
			local x, z = flat[k + 1], flat[k + 2]
			part.Position = Vector3.new(x, Config.Shooter.Y, z)
			part.Parent = folder
			self._bullets[flat[k]] =
				{ part = part, x = x, z = z, vx = flat[k + 3], vz = flat[k + 4], life = Config.Shooter.Life }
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
			table.insert(parts, b.part)
			table.insert(cframes, CFrame.new(b.x, Config.Shooter.Y, b.z))
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end, { Interval = 0 })
end

return BulletController
