local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local EnemyCodec = require(ReplicatedStorage.Shared.EnemyCodec)
local SnapshotInterpolator = require(ReplicatedStorage.Shared.SnapshotInterpolator)

local EnemyRenderController = Owl.CreateController({
	Name = "EnemyRenderController",
})

function EnemyRenderController:OwlInit()
	self.EnemyService = Owl.GetService("EnemyService")
	self._interp = SnapshotInterpolator.new(Config.Net.StaleSeconds)
	self._parts = {} -- id -> Part
	self._pool = {} -- released Parts, reused before creating new ones
	self._partList = {} -- reused every frame for BulkMoveTo
	self._cfList = {}
	self._listLen = 0
	self._latestT = 0 -- server time of the newest packet and the local time it arrived
	self._latestArrival = 0
	self._bytes = 0
	self._packets = 0
	local folder = Instance.new("Folder")
	folder.Name = "Enemies"
	folder.Parent = workspace
	self._folder = folder
end

function EnemyRenderController:OwlStart()
	local interp = self._interp
	local function onEntry(id: number, kind: number, x: number, z: number, time: number)
		local now = os.clock()
		if time > self._latestT then
			self._latestT, self._latestArrival = time, now
		end
		SnapshotInterpolator.set(interp, id, kind, x, z, time, now)
	end
	local function onStale(id: number)
		self:_release(id)
	end

	self.EnemyService.Snapshot:Connect(function(b: buffer)
		self._bytes += buffer.len(b)
		self._packets += 1
		EnemyCodec.decode(Config.Net, b, onEntry)
	end)

	self.EnemyService.Killed:Connect(function(ids: { number })
		local now = os.clock()
		for _, id in ids do
			SnapshotInterpolator.remove(interp, id, now)
			self:_release(id)
		end
	end)

	-- OnRender is one-shot unless it has an Interval; 0 runs it every frame.
	Owl.Util.Scheduler:OnRender(function()
		SnapshotInterpolator.sweep(interp, os.clock(), onStale)
		self:_render()
	end, { Interval = 0 })
end

function EnemyRenderController:_acquire(id: number, kind: number): Part
	local part = table.remove(self._pool)
	if part == nil then
		part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
	end
	part.Size = Config.Enemy.Sizes[kind] -- every acquire: a pooled Part may have been a boss
	part.Color = Config.Enemy.Colors[kind]
	part.Parent = self._folder
	self._parts[id] = part
	return part
end

function EnemyRenderController:_release(id: number)
	local part = self._parts[id]
	if part == nil then
		return -- a kill can arrive for an enemy that was never drawn
	end
	self._parts[id] = nil
	part.Parent = nil
	table.insert(self._pool, part)
end

function EnemyRenderController:_render()
	local interp = self._interp
	local renderTime =
		SnapshotInterpolator.renderTime(self._latestT, self._latestArrival, os.clock(), 1 / Config.Net.TickRate)
	local parts, cframes = self._partList, self._cfList
	local n = interp.count
	for k = 1, n do
		local id = interp.ids[k]
		local part = self._parts[id] or self:_acquire(id, SnapshotInterpolator.kindOf(interp, id))
		local x, z = SnapshotInterpolator.sample(interp, id, renderTime)
		parts[k] = part
		cframes[k] = CFrame.new(x, part.Size.Y / 2, z)
	end
	for k = self._listLen, n + 1, -1 do
		parts[k] = nil
		cframes[k] = nil
	end
	self._listLen = n
	if n > 0 then
		workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- Payload bytes and packets received since the last call, plus the active enemy count.
function EnemyRenderController:TakeStats(): (number, number, number)
	local bytes, packets = self._bytes, self._packets
	self._bytes, self._packets = 0, 0
	return bytes, packets, self._interp.count
end

return EnemyRenderController
