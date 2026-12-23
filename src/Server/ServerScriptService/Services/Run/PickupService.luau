local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local Pickups = require(ReplicatedStorage.Shared.Pickups)

-- Pickups lie on the ground: one now and then at a random spot of the map, and a very small chance from a killed enemy
-- (owner, 2026-12-18). A living player who walks into one gets its effect at once. Chicken heals, Flame breathes fire in
-- front of the player for a while, Hourglass freezes every enemy. The client sends nothing; it only draws. Design:
-- docs/superpowers/specs/2026-12-18-pickups-design.md
local PickupService = Owl.CreateService({
	Name = "PickupService",
	Dependencies = {
		"RunDirectorService",
		"EnemyService",
		"PartyService",
		"LoadoutService",
		"GemService",
		"WeaponService",
	},
	Client = {
		Pickups = Owl.CreateProperty({}), -- flat array: pickup id, kind index in Config.Pickups.Kinds, x, z, ...
		Taken = Owl.CreateSignal(), -- (userId, kind id, x, z) when a player takes one
		Flame = Owl.CreateSignal(), -- (userId, seconds): that player breathes fire for that long; 0 ends it
	},
})

function PickupService:OwlInit()
	self.RunDirector = Owl.GetService("RunDirectorService")
	self.EnemyService = Owl.GetService("EnemyService")
	self.PartyService = Owl.GetService("PartyService")
	self.LoadoutService = Owl.GetService("LoadoutService")
	self.GemService = Owl.GetService("GemService")
	self.WeaponService = Owl.GetService("WeaponService")
	local map = Config.Maps[Config.Run.Map]
	self._limitX, self._limitZ = map.HalfX - map.Margin, map.HalfZ - map.Margin -- where a player can walk
	self._index = {} -- kind id -> its place in Config.Pickups.Kinds
	for n, kind in Config.Pickups.Kinds do
		self._index[kind.Id] = n
	end
	self._ground = {} -- { id, kind, x, z }
	self._nextId = 1
	self._next = nil -- run time at which the next pickup lies down
	self._elapsed = nil -- run time at the last tick, to age the flames
	self._flames = {} -- UserId -> { left, wait }
	self._struck = {}
	self._deadXZ = {}
end

function PickupService:OwlStart()
	Owl.Util.Scheduler:Every(1 / Config.Net.TickRate, function()
		self:_tick()
	end, { BudgetCost = 0.2 })
end

function PickupService:_send()
	local flat = {}
	for _, p in self._ground do
		table.insert(flat, p.id)
		table.insert(flat, p.kind)
		table.insert(flat, p.x)
		table.insert(flat, p.z)
	end
	self.Client.Pickups:Set(flat)
end

-- A pickup of the kind `kindId` (a Config.Pickups.Kinds Id) on the ground at x, z. False for an unknown id.
function PickupService:Spawn(kindId: string, x: number, z: number): boolean
	local kind = self._index[kindId]
	if kind == nil then
		return false
	end
	table.insert(self._ground, { id = self._nextId, kind = kind, x = x, z = z })
	self._nextId += 1
	self:_send()
	return true
end

function PickupService:_spawnRandom(x: number, z: number)
	self:Spawn(Pickups.pick(Config.Pickups.Kinds, math.random()).Id, x, z)
end

-- The root of a player whose pickups still act: in the game, standing and not down.
function PickupService:_rootOf(plr: Player): BasePart?
	local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	return if root and self.PartyService:IsAlive(plr) then root else nil
end

-- The run is over: nothing lies on the ground or burns, and the next run starts its own timer.
function PickupService:_reset()
	if #self._ground > 0 then
		table.clear(self._ground)
		self:_send()
	end
	for userId in self._flames do
		self.Client.Flame:FireAll(userId, 0)
	end
	table.clear(self._flames)
	self._next, self._elapsed = nil, nil
end

function PickupService:_apply(plr: Player, kind, x: number, z: number)
	self.Client.Taken:FireAll(plr.UserId, kind.Id, x, z)
	if kind.Effect == "heal" then
		self.PartyService:Heal(plr, kind.Amount)
	elseif kind.Effect == "flame" then
		-- A second one while burning sets the time back, it does not add.
		self._flames[plr.UserId] = { left = kind.Seconds, wait = 0, kind = kind }
		self.Client.Flame:FireAll(plr.UserId, kind.Seconds)
	elseif kind.Effect == "freeze" then
		self.EnemyService:Freeze(kind.Seconds)
	elseif kind.Effect == "vacuum" then
		self.GemService:Vacuum(plr)
	elseif kind.Effect == "purge" then
		local deadXZ = self._deadXZ
		local kills = self.EnemyService:Purge(self._struck, deadXZ)
		for k = 1, kills do
			self.GemService:Drop(deadXZ[2 * k - 1], deadXZ[2 * k])
		end
	end
end

-- Every living player within reach of a pickup: the first one on the roster takes it. The reach is TakeRadius times the
-- player's pickup range (the Magnet item and crest bonuses), like for gems.
function PickupService:_take()
	local roster = self.PartyService:Roster()
	local changed = false
	for n = #self._ground, 1, -1 do
		local p = self._ground[n]
		for _, plr in roster do
			local root = self:_rootOf(plr)
			local reach = Config.Pickups.TakeRadius * self.LoadoutService:Mods(plr).pickup
			if root and (root.Position.X - p.x) ^ 2 + (root.Position.Z - p.z) ^ 2 <= reach ^ 2 then
				table.remove(self._ground, n) -- gone before the effect, so nobody else can take it
				changed = true
				self:_apply(plr, Config.Pickups.Kinds[p.kind], p.x, p.z)
				break
			end
		end
	end
	if changed then
		self:_send()
	end
end

-- One pulse of a flame: a lane in front of the player, hit for the kind's damage times the player's damage mod.
function PickupService:_burn(plr: Player, root: BasePart, kind)
	local look = root.CFrame.LookVector
	local len = math.sqrt(look.X * look.X + look.Z * look.Z)
	if len <= 1e-3 then
		return
	end
	local struck, deadXZ = self._struck, self._deadXZ
	local px, pz = root.Position.X, root.Position.Z
	local damage = kind.Damage * self.LoadoutService:Mods(plr).damage
	local hits, kills = self.EnemyService:HitLane(
		px,
		pz,
		look.X / len,
		look.Z / len,
		kind.Length,
		kind.Width / 2,
		damage,
		0,
		struck,
		deadXZ
	)
	for k = 1, kills do
		self.GemService:Drop(deadXZ[2 * k - 1], deadXZ[2 * k])
	end
	if hits > 0 then
		self.WeaponService:Emit({ plr.UserId, px, pz, table.unpack(struck, 1, 4 * hits) }, nil, "Flame", nil)
	end
end

function PickupService:_stepFlames(dt: number)
	for userId, flame in self._flames do
		local plr = Players:GetPlayerByUserId(userId)
		local root = plr and self:_rootOf(plr)
		flame.left -= dt
		if not root or flame.left <= 0 then
			self._flames[userId] = nil
			self.Client.Flame:FireAll(userId, 0)
			continue
		end
		flame.wait -= dt
		if flame.wait <= 0 then
			flame.wait += flame.kind.Every
			self:_burn(plr, root, flame.kind)
		end
	end
end

function PickupService:_tick()
	if not self.RunDirector:IsRunning() then
		self:_reset()
		return
	end
	-- A kill that dropped one, anywhere in the run (like a boss death for the chest).
	local spots = self.EnemyService:TakePickupSpots()
	for k = 1, #spots, 2 do
		-- An enemy can die in the trees just past the edge; the pickup lies where a player can reach it.
		self:_spawnRandom(
			math.clamp(spots[k], -self._limitX, self._limitX),
			math.clamp(spots[k + 1], -self._limitZ, self._limitZ)
		)
	end
	if not self.RunDirector:IsActive() then
		return
	end

	-- Everything below ages by the run clock, which stands still while a level-up or chest pauses the run.
	local elapsed = self.RunDirector:Elapsed()
	local dt = math.clamp(elapsed - (self._elapsed or elapsed), 0, 0.25)
	self._elapsed = elapsed

	local cfg = Config.Pickups
	if self._next == nil then
		self._next = elapsed + Pickups.nextDelay(cfg.GroundEvery, math.random())
	elseif elapsed >= self._next then
		self._next = elapsed + Pickups.nextDelay(cfg.GroundEvery, math.random())
		self:_spawnRandom(Pickups.spot(self._limitX, self._limitZ, math.random(), math.random()))
	end

	self:_take()
	self:_stepFlames(dt)
end

function PickupService:OwlOnPlayerRemoving(plr: Player)
	if self._flames[plr.UserId] then
		self._flames[plr.UserId] = nil
		self.Client.Flame:FireAll(plr.UserId, 0)
	end
end

return PickupService
