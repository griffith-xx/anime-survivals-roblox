local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local EnemyCodec = require(ReplicatedStorage.Shared.EnemyCodec)
local EnemySim = require(ReplicatedStorage.Shared.EnemySim)

local MAX_DT = 0.25 -- a stalled tick must not teleport enemies

local EnemyService = Owl.CreateService({
	Name = "EnemyService",
	Dependencies = { "RunDirectorService" },
	Client = {
		Snapshot = Owl.CreateSignal({ unreliable = true }),
	},
})

local function newStats()
	return { ticks = 0, tickMsSum = 0, tickMsMax = 0, packets = 0, bytes = 0, since = os.clock() }
end

function EnemyService:OwlInit()
	self.RunDirector = Owl.GetService("RunDirectorService")
	self._sim = EnemySim.new(Config.Enemy.Capacity)
	self._spawned = false
	self._lastTick = os.clock()
	self._tx = {}
	self._tz = {}
	self._stats = newStats()
end

function EnemyService:OwlStart()
	Owl.Util.Scheduler:Every(1 / Config.Net.TickRate, function()
		self:_tick()
	end, { BudgetCost = 1 })
end

-- Prototype spawn: one horde around the first character. The wave director replaces this in M5.
function EnemyService:OwlOnCharacterAdded(_plr: Player, char: Model)
	if self._spawned then
		return
	end
	self._spawned = true
	local origin = char:WaitForChild("HumanoidRootPart").Position
	local rng = Random.new(1)
	for _ = 1, Config.Enemy.PrototypeCount do
		local angle = rng:NextNumber(0, math.pi * 2)
		local radius = rng:NextNumber(Config.Enemy.SpawnRingMin, Config.Enemy.SpawnRingMax)
		EnemySim.spawn(self._sim, 1, origin.X + math.cos(angle) * radius, origin.Z + math.sin(angle) * radius)
	end
end

-- Enemies within radius of (x, z).
function EnemyService:CountNear(x: number, z: number, radius: number): number
	return EnemySim.countWithin(self._sim, x, z, radius)
end

function EnemyService:_tick()
	if not self.RunDirector:IsRunning() then
		return
	end
	local t0 = os.clock()
	local dt = math.min(t0 - self._lastTick, MAX_DT)
	self._lastTick = t0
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

	EnemySim.step(sim, dt, tx, tz, n, Config.Enemy.Speeds, Config.Enemy.StopRadius)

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
		print(
			string.format(
				"[EnemyService] enemies=%d packets/tick=%.1f bytes/tick=%.0f tickMs avg=%.3f max=%.3f",
				sim.count,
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
