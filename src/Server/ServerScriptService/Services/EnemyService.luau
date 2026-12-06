local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local EnemyCodec = require(ReplicatedStorage.Shared.EnemyCodec)
local EnemySim = require(ReplicatedStorage.Shared.EnemySim)
local SpatialGrid = require(ReplicatedStorage.Shared.SpatialGrid)

local MAX_DT = 0.25 -- a stalled tick must not teleport enemies

local EnemyService = Owl.CreateService({
	Name = "EnemyService",
	Dependencies = { "RunDirectorService" },
	Client = {
		Snapshot = Owl.CreateSignal({ unreliable = true }),
		Killed = Owl.CreateSignal(), -- reliable: a flat array of enemy ids that just died
	},
})

local function newStats()
	return { ticks = 0, tickMsSum = 0, tickMsMax = 0, packets = 0, bytes = 0, since = os.clock() }
end

local function byIndexDescending(a: number, b: number): boolean
	return a > b
end

function EnemyService:OwlInit()
	self.RunDirector = Owl.GetService("RunDirectorService")
	self._sim = EnemySim.new(Config.Enemy.Capacity)
	self._grid = SpatialGrid.new(Config.Enemy.GridCell)
	self._rng = Random.new(1)
	self._lastTick = os.clock()
	self._tx = {}
	self._tz = {}
	self._hitIdx = {} -- scratch for HitNearest
	self._dead = {}
	self._kills = 0
	self._stats = newStats()
end

function EnemyService:OwlStart()
	Owl.Util.Scheduler:Every(1 / Config.Net.TickRate, function()
		self:_tick()
	end, { BudgetCost = 1 })
end

-- Enemies within radius of (x, z).
function EnemyService:CountNear(x: number, z: number, radius: number): number
	return EnemySim.countWithin(self._sim, x, z, radius)
end

-- Damages the `count` nearest enemies within `range`. Writes the position of each enemy hit into hitXZ
-- and of each kill into deadXZ as x, z pairs, and returns (hits, kills). Killed enemies are removed
-- here and their ids sent to clients. The caller owns and reuses both tables.
function EnemyService:HitNearest(
	x: number,
	z: number,
	range: number,
	count: number,
	damage: number,
	hitXZ: { number },
	deadXZ: { number }
): (number, number)
	local sim, idx, dead = self._sim, self._hitIdx, self._dead
	local hits = EnemySim.nearest(sim, x, z, range, count, idx)
	table.clear(dead)
	for k = 1, hits do
		local i = idx[k]
		hitXZ[2 * k - 1], hitXZ[2 * k] = sim.xs[i], sim.zs[i]
		if EnemySim.damage(sim, i, damage) then
			dead[#dead + 1] = i
		end
	end
	local kills = #dead
	if kills == 0 then
		return hits, 0
	end
	-- Highest index first: swap-remove moves the last enemy into the freed slot.
	table.sort(dead, byIndexDescending)
	local ids = table.create(kills)
	for k, i in dead do
		ids[k] = sim.ids[i]
		deadXZ[2 * k - 1], deadXZ[2 * k] = sim.xs[i], sim.zs[i]
		EnemySim.remove(sim, i)
	end
	self._kills += kills
	self.Client.Killed:FireAll(ids)
	return hits, kills
end

-- Prototype refill: keeps PrototypeCount enemies alive around the first target. The wave director
-- replaces this in M5.
function EnemyService:_topUp(ox: number, oz: number)
	local sim, rng, cfg = self._sim, self._rng, Config.Enemy
	for _ = 1, math.min(cfg.TopUpPerTick, cfg.PrototypeCount - sim.count) do
		local angle = rng:NextNumber(0, math.pi * 2)
		local radius = rng:NextNumber(cfg.SpawnRingMin, cfg.SpawnRingMax)
		EnemySim.spawn(sim, 1, ox + math.cos(angle) * radius, oz + math.sin(angle) * radius, cfg.Hp[1])
	end
end

function EnemyService:_tick()
	local t0 = os.clock()
	local dt = math.min(t0 - self._lastTick, MAX_DT)
	self._lastTick = t0 -- updated while paused too, so a pause never becomes one huge dt
	if not self.RunDirector:IsRunning() then
		return
	end
	local sim = self._sim

	-- Read every character fresh each tick so respawns and late joiners just work.
	local tx, tz, n = self._tx, self._tz, 0
	for _, plr in Players:GetPlayers() do
		local char = plr.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local humanoid = char and char:FindFirstChildOfClass("Humanoid")
		if root and humanoid and humanoid.Health > 0 then
			n += 1
			tx[n], tz[n] = root.Position.X, root.Position.Z
		end
	end

	-- Paused: nothing moves, but snapshots keep flowing so clients do not sweep every enemy as stale.
	if not self.RunDirector:IsPaused() then
		if n > 0 then
			self:_topUp(tx[1], tz[1])
		end
		EnemySim.step(
			sim,
			dt,
			tx,
			tz,
			n,
			Config.Enemy.Speeds,
			Config.Enemy.StopRadius,
			self._grid.crowd,
			Config.Enemy.CrowdLimit
		)
		SpatialGrid.rebuild(self._grid, sim.count, sim.xs, sim.zs)
		SpatialGrid.separate(
			self._grid,
			sim.count,
			sim.xs,
			sim.zs,
			Config.Enemy.SeparationRadius,
			Config.Enemy.SeparationMaxNeighbors
		)
	end

	local packets =
		EnemyCodec.encode(Config.Net, workspace:GetServerTimeNow(), sim.count, sim.ids, sim.kinds, sim.xs, sim.zs)
	local bytes = 0
	for _, b in packets do
		bytes += buffer.len(b)
		self.Client.Snapshot:FireAll(b)
	end

	local s = self._stats
	local ms = (os.clock() - t0) * 1000
	s.ticks += 1
	s.tickMsSum += ms
	s.tickMsMax = math.max(s.tickMsMax, ms)
	s.packets += #packets
	s.bytes += bytes
	if t0 - s.since >= 5 then
		local near = if n > 0 then EnemySim.countWithin(sim, tx[1], tz[1], Config.Player.ContactRadius) else 0
		print(
			string.format(
				"[EnemyService] enemies=%d near=%d kills=%d packets/tick=%.1f bytes/tick=%.0f tickMs avg=%.3f max=%.3f",
				sim.count,
				near,
				self._kills,
				s.packets / s.ticks,
				s.bytes / s.ticks,
				s.tickMsSum / s.ticks,
				s.tickMsMax
			)
		)
		self._stats = newStats()
	end
end

return EnemyService
