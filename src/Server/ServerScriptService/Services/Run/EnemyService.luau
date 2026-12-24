local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Arena = require(ReplicatedStorage.Shared.Arena)
local Config = require(ReplicatedStorage.Shared.Config)
local Difficulty = require(ReplicatedStorage.Shared.Difficulty)
local EnemyCodec = require(ReplicatedStorage.Shared.EnemyCodec)
local EnemySim = require(ReplicatedStorage.Shared.EnemySim)
local Projectiles = require(ReplicatedStorage.Shared.Projectiles)
local SpatialGrid = require(ReplicatedStorage.Shared.SpatialGrid)
local Timeline = require(ReplicatedStorage.Shared.Timeline)

local MAX_DT = 0.25 -- a stalled tick must not teleport enemies
local MINI_KIND = 6 -- the miniboss: a big bat every Config.Timeline.MiniEvery seconds, drops a chest
local SHOOTER_MINI_KIND = 7 -- a miniboss drawn as the map's shooter: it attacks like kind 3
local FINAL_KIND = 4 -- Death: nearly unkillable, no chest. Config.Enemy.Heavy lists the kinds that are never pushed
local GRAVE_KIND = 5 -- a downed player's grave: weapons hit it like an enemy, and it gives no XP, no kill and no corpse buff
-- a set piece's enemies (Config.Events): chasers to look at, tinted, that hurt more
local RING_KIND, RUSH_KIND = 8, 9
local RING_ONLY = { [RING_KIND] = true }
local FARTHEST_GO = { [1] = true, [3] = true } -- the kinds that may be taken away to make room for a set piece
local RANDOM = Random.new() -- which enemies a random weapon picks; no one needs to predict it
local function randomInt(low: number, high: number): number
	return RANDOM:NextInteger(low, high)
end
local SPAWN_TRIES = 8 -- spots tried for one enemy before it takes the last one

local EnemyService = Owl.CreateService({
	Name = "EnemyService",
	Dependencies = { "RunDirectorService" },
	Client = {
		Snapshot = Owl.CreateSignal({ unreliable = true }),
		Killed = Owl.CreateSignal(), -- reliable: a flat array of enemy ids that just died (or were taken away)
		Warning = Owl.CreateSignal(), -- a set piece begins: its name in Config.Events.Order
		Graves = Owl.CreateSignal(), -- reliable: flat array, grave enemy id and the damage it still needs, sent when that changes
		Shooting = Owl.CreateSignal(), -- flat array: enemy id, angle of each attack just started
		Bullets = Owl.CreateSignal(), -- flat array: id, x, z, vx, vz of each bullet just fired
		BulletsGone = Owl.CreateSignal(), -- ids of bullets that hit a player
		Frozen = Owl.CreateProperty(false), -- true while an Hourglass holds every enemy still (Freeze)
	},
})

local function newStats()
	return { ticks = 0, tickMsSum = 0, tickMsMax = 0, packets = 0, bytes = 0, since = os.clock() }
end

-- The enemies' Hp grows with the number of players in the run (owner, 2026-12-24).
local function partyHp(): number
	return 1 + math.max(0, #Players:GetPlayers() - 1) * Config.Party.HpPerExtraPlayer
end

local function byIndexDescending(a: number, b: number): boolean
	return a > b
end

function EnemyService:OwlInit()
	self.RunDirector = Owl.GetService("RunDirectorService")
	self._sim = EnemySim.new(Config.Enemy.Capacity)
	local map = Config.Maps[Config.Run.Map]
	-- Players stop at the limit. Enemies appear in the trees, up to SpawnDepthMax past it, and stay within that.
	self._limitX, self._limitZ = map.HalfX - map.Margin, map.HalfZ - map.Margin
	self._reachX, self._reachZ = self._limitX + Config.Enemy.SpawnDepthMax, self._limitZ + Config.Enemy.SpawnDepthMax
	self._hasShooter = map.Enemies.Shooter ~= nil -- a map with no Shooter spawns none
	self._miniPool = Config.miniPool(map.Enemies) -- a miniboss is one of these; the shooter, last, is kind 7
	self._difficulty = Difficulty.of(map.Power, Config.Enemy.HpShare)
	self._grid = SpatialGrid.new(Config.Enemy.GridCell)
	self._rng = Random.new(1)
	self._random = function(): number
		return self._rng:NextNumber()
	end
	self._lastTick = os.clock()
	self._speeds = table.clone(Config.Enemy.Speeds) -- Speeds grown by run time each tick (Timeline.speed), Death's as it is
	self._tx = {}
	self._tz = {}
	self._hitIdx = {} -- scratch for HitNearest
	self._primary = {} -- scratch: the targets a splash is centred on
	self._seen = {} -- scratch: enemy index -> already hit by this splash
	self._dead = {}
	self._kills = 0
	self._coinSpots = {} -- x, z pairs of the kills that paid a coin, not yet taken by RewardService
	self._pickupSpots = {} -- x, z pairs of the kills that dropped a pickup, not yet taken by PickupService
	self._frozenLeft = 0 -- seconds of run time the enemies still stand frozen
	self._minis = 0 -- spawned so far
	self._finalSpawned = false
	self._waveStarted = false
	self._eventCount = 0 -- set pieces so far
	self._ringEnds = 0 -- run seconds at which the ring's enemies leave; 0 with no ring
	self._targetCount = 0 -- living players in self._tx and self._tz
	self._bossDeaths = {} -- x, z pairs not yet taken by ChestService
	self._graveDeaths = {} -- ids of graves destroyed, not yet taken by PartyService
	self._graveShown = {} -- grave id -> the damage left that clients were last told
	self._graveCount = 0
	self._corpses = {} -- x, z pairs of downed players
	self._bullets = Projectiles.new(Config.Shooter.Capacity)
	self._bulletHits = {} -- scratch for TakeBulletHits
	self._stats = newStats()
end

function EnemyService:OwlStart()
	Owl.Util.Scheduler:Every(1 / Config.Net.TickRate, function()
		self:_tick()
	end, { BudgetCost = 1 })
end

-- Damage per second from the enemies within radius of (x, z), grown by run time.
function EnemyService:ContactDamage(x: number, z: number, radius: number): number
	if self._frozenLeft > 0 then
		return 0
	end
	local _, _, damageMul = Timeline.at(Config.Timeline, self.RunDirector:Elapsed())
	local party = Config.Party
	local dps = EnemySim.sumWithin(
		self._sim,
		x,
		z,
		radius,
		Config.Enemy.ContactDps,
		self._corpses,
		party.CorpseRadius,
		party.CorpseBuff
	)
	return dps * damageMul * self._difficulty.Damage
end

-- An Hourglass: every enemy stands still, starts no shot and hurts no one for `seconds` of run time (a pause holds it).
-- A second call sets the time back to `seconds`, it does not add. Arrows already in the air keep flying.
function EnemyService:Freeze(seconds: number)
	if not self.RunDirector:IsRunning() then
		return
	end
	self._frozenLeft = seconds
	self.Client.Frozen:Set(true)
end

-- Where the downed players lie: enemies near a corpse are stronger.
function EnemyService:SetCorpses(flat: { number })
	self._corpses = flat
end

-- x, z pairs of the bosses killed since the last call.
function EnemyService:TakeBossDeaths(): { number }
	local out = self._bossDeaths
	if #out > 0 then
		self._bossDeaths = {}
	end
	return out
end

-- A grave at (x, z) that needs `hp` damage; returns its enemy id (nil when the sim is full).
function EnemyService:SpawnGrave(x: number, z: number, hp: number): number?
	local id = EnemySim.spawn(self._sim, GRAVE_KIND, x, z, hp)
	if id then
		self._graveCount += 1
	end
	return id
end

-- Takes a grave away without it being destroyed (its player left). Nothing happens for an id that is already gone.
function EnemyService:RemoveGrave(id: number)
	local sim = self._sim
	for i = 1, sim.count do
		if sim.ids[i] == id then
			EnemySim.remove(sim, i)
			self._graveCount -= 1
			self._graveShown[id] = nil
			self.Client.Killed:FireAll({ id })
			return
		end
	end
end

-- Ids of the graves destroyed since the last call.
function EnemyService:TakeGraveDeaths(): { number }
	local out = self._graveDeaths
	if #out > 0 then
		self._graveDeaths = {}
	end
	return out
end

-- Removes the bullets touching a player at (x, z) and returns the damage they deal.
function EnemyService:TakeBulletHits(x: number, z: number): number
	local out = self._bulletHits
	local n = Projectiles.take(self._bullets, x, z, Config.Shooter.HitRadius, out)
	if n == 0 then
		return 0
	end
	self.Client.BulletsGone:FireAll(table.move(out, 1, n, 1, {}))
	local _, _, damageMul = Timeline.at(Config.Timeline, self.RunDirector:Elapsed())
	return n * Config.Shooter.Damage * damageMul * self._difficulty.Damage
end

-- Damages the `count` nearest enemies within `range` (with `random`, `count` enemies chosen at random within it), and
-- with `splash` also everyone within that radius of them. See _strike for what is written and returned; the targets come
-- first in `struck`. The third result is how many targets there were, the rest of what was struck is splash.
-- With `farthest` the targets are the farthest ones within `range` instead of the nearest (a Spirit Owl).
function EnemyService:HitNearest(
	x: number,
	z: number,
	range: number,
	count: number,
	damage: number,
	struck: { number },
	deadXZ: { number },
	splash: number?,
	random: boolean?,
	farthest: boolean?
): (number, number, number)
	local sim = self._sim
	local pick = if farthest then EnemySim.farthest else EnemySim.nearest
	if not splash and not random then
		local found = pick(sim, x, z, range, count, self._hitIdx)
		local hits, kills = self:_strike(found, damage, struck, deadXZ)
		return hits, kills, found
	end
	-- The targets come first, then everyone else within `splash` of one of them, so the first `found` entries
	-- of what is struck are the shot's own targets.
	local primary, seen, idx = self._primary, self._seen, self._hitIdx
	local found
	if random then
		table.clear(seen)
		found = EnemySim.pickRandom(primary, EnemySim.addInCircle(sim, x, z, range, primary, 0, seen), count, randomInt)
	else
		found = pick(sim, x, z, range, count, primary)
	end
	table.clear(seen)
	for k = 1, found do
		seen[primary[k]] = true
		idx[k] = primary[k]
	end
	local hits = found
	for k = 1, found do
		if splash then
			hits = EnemySim.addInCircle(sim, sim.xs[primary[k]], sim.zs[primary[k]], splash, idx, hits, seen)
		end
	end
	local total, kills = self:_strike(hits, damage, struck, deadXZ)
	return total, kills, found
end

-- Chain Storm: `count` bolts strike random enemies within `range`, and each jumps on to the nearest enemy not yet hit,
-- within `jumpRange`, up to `jumps` times. Writes how many enemies each bolt hit into `lengths` (cleared first); struck
-- holds them in that order. Returns (hits, kills).
function EnemyService:HitChain(
	x: number,
	z: number,
	range: number,
	count: number,
	jumps: number,
	jumpRange: number,
	damage: number,
	struck: { number },
	deadXZ: { number },
	lengths: { number }
): (number, number)
	local sim, primary, seen, idx = self._sim, self._primary, self._seen, self._hitIdx
	table.clear(seen)
	local found =
		EnemySim.pickRandom(primary, EnemySim.addInCircle(sim, x, z, range, primary, 0, seen), count, randomInt)
	-- addInCircle marked everyone in range; only the bolts' first targets are taken before the jumps.
	table.clear(seen)
	for k = 1, found do
		seen[primary[k]] = true
	end
	table.clear(lengths)
	local n = 0
	for k = 1, found do
		local first = n + 1
		n = first
		idx[n] = primary[k]
		n = EnemySim.addChain(sim, primary[k], jumps, jumpRange, idx, n, seen)
		lengths[k] = n - first + 1
	end
	return self:_strike(n, damage, struck, deadXZ)
end

-- Damages and freezes the nearest enemy within `range` of (x, z), then the nearest one not yet taken within `jumpRange`
-- of it, and so on, `hops` at most. Bosses and graves are hurt but not frozen. Each is added to `path` as x, z, iced in
-- that order (iced is 1 for one that is frozen and lives). Returns (hits, kills).
function EnemyService:HitFreezeHops(
	x: number,
	z: number,
	range: number,
	hops: number,
	jumpRange: number,
	seconds: number,
	damage: number,
	struck: { number },
	deadXZ: { number },
	path: { number }
): (number, number)
	local sim, seen, idx = self._sim, self._seen, self._hitIdx
	if EnemySim.nearest(sim, x, z, range, 1, idx) == 0 then
		return 0, 0
	end
	table.clear(seen)
	seen[idx[1]] = true
	local n = EnemySim.addChain(sim, idx[1], hops - 1, jumpRange, idx, 1, seen)
	-- The freeze and the path come first: _strike removes the dead by swap, which would leave the indices stale.
	EnemySim.slowAll(sim, idx, n, 1, seconds, Config.Enemy.Heavy)
	for k = 1, n do
		local i = idx[k]
		local kind = sim.kinds[i]
		local iced = kind ~= GRAVE_KIND and not Config.Enemy.Heavy[kind] and sim.hps[i] > damage
		table.insert(path, sim.xs[i])
		table.insert(path, sim.zs[i])
		table.insert(path, if iced then 1 else 0)
	end
	return self:_strike(n, damage, struck, deadXZ)
end

-- Damages everyone within `radius` of (x, z) and pushes each one that is not a boss `knockback` studs away from it.
-- The push comes first: _strike removes the dead by swap, which would leave the indices stale.
function EnemyService:HitCircle(
	x: number,
	z: number,
	radius: number,
	damage: number,
	knockback: number,
	struck: { number },
	deadXZ: { number }
): (number, number)
	local sim, idx, seen = self._sim, self._hitIdx, self._seen
	table.clear(seen)
	local n = EnemySim.addInCircle(sim, x, z, radius, idx, 0, seen)
	EnemySim.knockAway(sim, idx, n, x, z, knockback, Config.Knockback.Seconds, Config.Enemy.Heavy)
	return self:_strike(n, damage, struck, deadXZ)
end

-- Damages everyone within `radius` of (x, z) and slows each one that is not a boss to (1 - strength) of its speed for
-- `seconds` (Frost Nova). The slow comes first: _strike removes the dead by swap, which would leave the indices stale.
function EnemyService:HitChill(
	x: number,
	z: number,
	radius: number,
	damage: number,
	strength: number,
	seconds: number,
	struck: { number },
	deadXZ: { number }
): (number, number)
	local sim, idx, seen = self._sim, self._hitIdx, self._seen
	table.clear(seen)
	local n = EnemySim.addInCircle(sim, x, z, radius, idx, 0, seen)
	EnemySim.slowAll(sim, idx, n, strength, seconds, Config.Enemy.Heavy)
	return self:_strike(n, damage, struck, deadXZ)
end

-- Drags everyone within `radius` of (x, z) that is not a boss `pull` studs toward it and `spin` studs round it, and slows
-- them to (1 - slow) of their walking speed for `seconds`, so they cannot walk out (a Void Orb, once a tick). No damage.
function EnemyService:Drag(
	x: number,
	z: number,
	radius: number,
	pull: number,
	spin: number,
	slow: number,
	seconds: number
)
	local sim, idx, seen = self._sim, self._hitIdx, self._seen
	table.clear(seen)
	local n = EnemySim.addInCircle(sim, x, z, radius, idx, 0, seen)
	EnemySim.slowAll(sim, idx, n, slow, seconds, Config.Enemy.Heavy)
	EnemySim.drag(sim, idx, n, x, z, pull, spin, Config.Enemy.Heavy)
end

-- Where the thickest group of enemies stands: of `samples` random enemies within `range` of (x, z), the one with the most
-- enemies within `radius` of it, away from the spots in `avoid` when it can be. Nil, nil when none is in range (a Meteor Staff).
function EnemyService:DensestSpot(
	x: number,
	z: number,
	range: number,
	radius: number,
	samples: number,
	avoid: { number }?
): (number?, number?)
	return EnemySim.densest(self._sim, x, z, range, radius, samples, randomInt, avoid)
end

-- Slows, with `chance` each, the enemies whose ids are written in the first `hits` entries of `struck` (id, x, z, damage
-- groups, as _strike wrote them) and are still alive and not a boss (a Frost Amulet). Call it right after the hit.
function EnemyService:SlowStruck(struck: { number }, hits: number, chance: number, strength: number, seconds: number)
	local sim = self._sim
	local chosen = self._seen
	table.clear(chosen)
	for k = 1, hits do
		chosen[struck[4 * (k - 1) + 1]] = true
	end
	for i = 1, sim.count do
		if chosen[sim.ids[i]] and not Config.Enemy.Heavy[sim.kinds[i]] and RANDOM:NextNumber() < chance then
			EnemySim.slow(sim, i, strength, seconds)
		end
	end
	table.clear(chosen)
end

-- Pushes everyone within `radius` of (x, z) that is not a boss `distance` studs away from it, with no damage
-- (a level-up chooser's release).
function EnemyService:PushAway(x: number, z: number, radius: number, distance: number)
	local sim, idx, seen = self._sim, self._hitIdx, self._seen
	table.clear(seen)
	local n = EnemySim.addInCircle(sim, x, z, radius, idx, 0, seen)
	EnemySim.knockAway(sim, idx, n, x, z, distance, Config.Knockback.Seconds, Config.Enemy.Heavy)
end

-- Damages once everyone within `radius` of any of the (x, z) pairs in `spots`: overlapping circles do not add up.
-- Enemies whose id is in `skip` are left out and those hit are put in it, for a weapon that hits each only once.
function EnemyService:HitSpots(
	spots: { number },
	radius: number,
	damage: number,
	struck: { number },
	deadXZ: { number },
	skip: { [number]: boolean }?
): (number, number)
	local sim, idx, seen = self._sim, self._hitIdx, self._seen
	table.clear(seen)
	local n = 0
	for k = 1, #spots, 2 do
		n = EnemySim.addInCircle(sim, spots[k], spots[k + 1], radius, idx, n, seen)
	end
	if skip then
		local kept = 0
		for k = 1, n do
			local id = sim.ids[idx[k]]
			if not skip[id] then
				skip[id] = true
				kept += 1
				idx[kept] = idx[k]
			end
		end
		n = kept
	end
	return self:_strike(n, damage, struck, deadXZ)
end

-- Damages every enemy in a lane from (x, z) along the unit vector (dx, dz), `length` long and 2 * halfWidth wide,
-- and carries the ones that are not bosses along it to the end of the lane in `carrySeconds` (0 carries nothing).
-- With `knockback` they are instead slid that many studs along the lane (over Config.Knockback.Seconds); bosses are
-- never pushed. Returns (hits, kills).
function EnemyService:HitLane(
	x: number,
	z: number,
	dx: number,
	dz: number,
	length: number,
	halfWidth: number,
	damage: number,
	carrySeconds: number,
	struck: { number },
	deadXZ: { number },
	knockback: number?
): (number, number)
	local sim, idx, seen = self._sim, self._hitIdx, self._seen
	table.clear(seen)
	local n = EnemySim.addInLane(sim, x, z, dx, dz, length, halfWidth, idx, 0, seen)
	if carrySeconds > 0 then
		EnemySim.carryAlong(sim, idx, n, x, z, dx, dz, length, carrySeconds, Config.Enemy.Heavy)
	elseif knockback then
		-- The push comes first: _strike removes the dead by swap, which would leave the indices stale.
		for k = 1, n do
			if not Config.Enemy.Heavy[sim.kinds[idx[k]]] then
				EnemySim.knock(sim, idx[k], dx, dz, knockback, Config.Knockback.Seconds)
			end
		end
	end
	return self:_strike(n, damage, struck, deadXZ)
end

-- The unit direction (dx, dz) to the nearest enemy within `range` that is ahead of the way the player faces (the unit
-- vector (fx, fz)), within `halfAngle` degrees of it. Nil when there is none: nothing behind that cone is locked on.
function EnemyService:AimAhead(x: number, z: number, range: number, fx: number, fz: number, halfAngle: number)
	return EnemySim.aimAhead(self._sim, x, z, range, fx, fz, math.rad(halfAngle))
end

-- Where the nearest enemy within `range` of (x, z) stands, or nil when there is none.
function EnemyService:NearestSpot(x: number, z: number, range: number): (number?, number?)
	local sim = self._sim
	if EnemySim.nearest(sim, x, z, range, 1, self._hitIdx) == 0 then
		return nil, nil
	end
	local i = self._hitIdx[1]
	return sim.xs[i], sim.zs[i]
end

-- Where the enemy with the most Hp within `range` of (x, z) stands, graves left out, or nil when there is none.
function EnemyService:ToughestSpot(x: number, z: number, range: number): (number?, number?)
	local sim = self._sim
	local i = EnemySim.toughest(sim, x, z, range, GRAVE_KIND)
	if not i then
		return nil, nil
	end
	return sim.xs[i], sim.zs[i]
end

-- Damages only the enemy with the most Hp within `range` of (x, z), graves left out. Returns (hits, kills).
function EnemyService:HitToughest(
	x: number,
	z: number,
	range: number,
	damage: number,
	struck: { number },
	deadXZ: { number }
): (number, number)
	local i = EnemySim.toughest(self._sim, x, z, range, GRAVE_KIND)
	if not i then
		return 0, 0
	end
	self._hitIdx[1] = i
	return self:_strike(1, damage, struck, deadXZ)
end

-- Where the `count` nearest enemies within `range` of (x, z) stand, nearest first, written into `out` as a flat
-- { x1, z1, x2, z2, ... } list (cleared first). Returns how many.
function EnemyService:NearestSpots(x: number, z: number, range: number, count: number, out: { number }): number
	local sim = self._sim
	local n = EnemySim.nearest(sim, x, z, range, count, self._hitIdx)
	table.clear(out)
	for k = 1, n do
		local i = self._hitIdx[k]
		out[2 * k - 1], out[2 * k] = sim.xs[i], sim.zs[i]
	end
	return n
end

-- Where the living enemies whose ids are keys of `ids` stand, leaving out bosses and graves, written into `out` as a
-- flat { x1, z1, ... } list (cleared first). Returns how many (the ice blocks of a Frost Nova).
function EnemyService:SpotsOf(ids: { [number]: boolean }, out: { number }): number
	local sim = self._sim
	table.clear(out)
	local n = 0
	for i = 1, sim.count do
		local kind = sim.kinds[i]
		if ids[sim.ids[i]] and kind ~= GRAVE_KIND and not Config.Enemy.Heavy[kind] then
			n += 1
			out[2 * n - 1], out[2 * n] = sim.xs[i], sim.zs[i]
		end
	end
	return n
end

-- Damages every enemy within `range` inside an arc of `arc` degrees aimed at the nearest one. With `knockback` each one that is not a boss is also pushed
-- that many studs away from (x, z). Returns (hits, kills, aim angle in radians).
function EnemyService:HitArc(
	x: number,
	z: number,
	range: number,
	arc: number,
	damage: number,
	struck: { number },
	deadXZ: { number },
	knockback: number?
): (number, number, number)
	local sim, idx = self._sim, self._hitIdx
	if EnemySim.nearest(sim, x, z, range, 1, idx) == 0 then
		return 0, 0, 0
	end
	local angle = math.atan2(sim.zs[idx[1]] - z, sim.xs[idx[1]] - x)
	local count = EnemySim.inArc(sim, x, z, range, angle, math.rad(arc) / 2, idx)
	if knockback then
		-- The push comes first: _strike removes the dead by swap, which would leave the indices stale.
		EnemySim.knockAway(sim, idx, count, x, z, knockback, Config.Knockback.Seconds, Config.Enemy.Heavy)
	end
	local hits, kills = self:_strike(count, damage, struck, deadXZ)
	return hits, kills, angle
end

-- Damages the first `hits` enemies indexed in _hitIdx. Writes each target into struck and the position of each
-- kill into deadXZ as x, z pairs, and returns (hits, kills). Killed enemies are removed here and their ids
-- sent to clients. The caller owns and reuses both tables.
function EnemyService:_strike(
	hits: number,
	damage: number,
	struck: { number }, -- filled with id, x, z, damage dealt of each target (negative when the hit was critical)
	deadXZ: { number }
): (number, number)
	local sim, idx, dead = self._sim, self._hitIdx, self._dead
	table.clear(dead)
	local crit = damage < 0 -- WeaponService marks a critical hit with a negative damage
	damage = math.abs(damage)
	for k = 1, hits do
		local i = idx[k]
		local dealt = damage
		if
			sim.kinds[i] ~= GRAVE_KIND
			and EnemySim.nearAny(sim.xs[i], sim.zs[i], self._corpses, Config.Party.CorpseRadius)
		then
			dealt /= Config.Party.CorpseBuff
		end
		local at = 4 * (k - 1)
		struck[at + 1], struck[at + 2], struck[at + 3], struck[at + 4] =
			sim.ids[i], sim.xs[i], sim.zs[i], if crit then -dealt else dealt
		if EnemySim.damage(sim, i, dealt) then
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
	local drops = 0 -- kills that drop XP: a destroyed grave is not one
	for k, i in dead do
		ids[k] = sim.ids[i]
		if sim.kinds[i] == GRAVE_KIND then
			table.insert(self._graveDeaths, sim.ids[i])
			self._graveCount -= 1
			self._graveShown[sim.ids[i]] = nil
		else
			drops += 1
			if (self._kills + drops) % Config.Gold.KillsPer == 0 then
				table.insert(self._coinSpots, sim.xs[i])
				table.insert(self._coinSpots, sim.zs[i])
			end
			deadXZ[2 * drops - 1], deadXZ[2 * drops] = sim.xs[i], sim.zs[i]
			if RANDOM:NextNumber() < Config.Pickups.EnemyChance then
				table.insert(self._pickupSpots, sim.xs[i])
				table.insert(self._pickupSpots, sim.zs[i])
			end
			if sim.kinds[i] == MINI_KIND or sim.kinds[i] == SHOOTER_MINI_KIND then
				table.insert(self._bossDeaths, sim.xs[i])
				table.insert(self._bossDeaths, sim.zs[i])
			end
		end
		EnemySim.remove(sim, i)
	end
	self._kills += drops
	self.Client.Killed:FireAll(ids)
	return hits, drops
end

-- Kills every normal enemy (the Purge Bell): not minibosses, Death or graves. Returns the kills, their positions in
-- deadXZ. No damage numbers, since struck is not sent to anyone.
function EnemyService:Purge(struck: { number }, deadXZ: { number }): number
	local sim, idx = self._sim, self._hitIdx
	local n = 0
	for i = 1, sim.count do
		if not Config.Enemy.Heavy[sim.kinds[i]] then
			n += 1
			idx[n] = i
		end
	end
	local _, kills = self:_strike(n, 1e9, struck, deadXZ)
	return kills
end

-- The party's kills in this run. A destroyed grave is not one.
-- The Hp of a chaser that appears now (a companion spirit's damage follows it).
function EnemyService:ChaserHp(): number
	local _, hpMul = Timeline.at(Config.Timeline, self.RunDirector:Elapsed())
	return Config.Enemy.Hp[1] * hpMul * self._difficulty.Hp * partyHp()
end

function EnemyService:Kills(): number
	return self._kills
end

-- Where the kills that paid a coin happened (x, z pairs) since the last call.
function EnemyService:TakeCoinSpots(): { number }
	local spots = self._coinSpots
	self._coinSpots = {}
	return spots
end

-- Where the kills that dropped a pickup happened (x, z pairs) since the last call.
function EnemyService:TakePickupSpots(): { number }
	local spots = self._pickupSpots
	self._pickupSpots = {}
	return spots
end

-- A spot on the edge of the arena, in the trees, at least `minDistance` from (ox, oz). It tries a few spots and takes
-- the last one if none is far enough (a player in a corner of a small arena).
function EnemyService:_spawnAt(kind: number, ox: number, oz: number, minDistance: number, hpMul: number)
	local cfg = Config.Enemy
	local x, z = 0, 0
	for _ = 1, SPAWN_TRIES do
		local depth = self._rng:NextNumber(cfg.SpawnDepthMin, cfg.SpawnDepthMax)
		x, z = Arena.edgeSpawn(self._limitX, self._limitZ, self._rng:NextNumber(), depth)
		if (x - ox) ^ 2 + (z - oz) ^ 2 >= minDistance ^ 2 then
			break
		end
	end
	return EnemySim.spawn(self._sim, kind, x, z, cfg.Hp[kind] * hpMul)
end

-- Dev only (/mini): a miniboss drawn as `name`, one of Config.miniPool. The shooter is kind 7; a chaser is kind 6 and the
-- client picks its model by id % chaser count, so the id ring is stepped to an id that gives it. Returns false when the
-- name is not in the pool or the sim is full.
function EnemyService:SpawnMini(name: string, x: number, z: number): boolean
	local sim, enemies = self._sim, Config.Maps[Config.Run.Map].Enemies
	local kind = MINI_KIND
	if name == enemies.Shooter then
		kind = SHOOTER_MINI_KIND
	else
		local want = table.find(enemies.Chasers, name)
		if want == nil then
			return false
		end
		local id, n = sim.nextId, #enemies.Chasers
		while id % n ~= want - 1 or sim.used[id] do
			id = id % 65535 + 1
		end
		sim.nextId = id
	end
	return EnemySim.spawn(sim, kind, x, z, Config.Enemy.Hp[kind] * self._difficulty.Hp) ~= nil
end

-- Fills toward the wave size around the first target and spawns any miniboss, or Death, that is due.
function EnemyService:_spawnWave(ox: number, oz: number)
	local cfg, elapsed = Config.Enemy, self.RunDirector:Elapsed()
	local count, hpMul = Timeline.at(Config.Timeline, elapsed)
	hpMul *= self._difficulty.Hp * partyHp()
	if not self._waveStarted then
		-- A run that starts late (the Studio attribute StudioStartAt) skips the minibosses it has already passed.
		self._waveStarted = true
		self._minis = Timeline.minisDue(Config.Timeline, elapsed)
		self._eventCount = Timeline.eventsDue(Config.Timeline, elapsed)
	end
	-- A ring's enemies are extra: the others keep coming while it stands, up to the most enemies at once.
	local sim, rings = self._sim, 0
	for i = 1, sim.count do
		if sim.kinds[i] == RING_KIND then
			rings += 1
		end
	end
	-- shortcut: a living boss takes one chaser slot; count by kind if that ever matters.
	local room = math.min(count - (sim.count - rings), Config.Timeline.PeakCount - sim.count)
	for _ = 1, math.min(Config.Timeline.SpawnPerTick, room) do
		local shooter = self._hasShooter
			and elapsed >= Config.Shooter.From
			and self._rng:NextNumber() < Config.Shooter.Share
		self:_spawnAt(if shooter then 3 else 1, ox, oz, cfg.SpawnMinDistance, hpMul)
	end
	while self._minis < Timeline.minisDue(Config.Timeline, elapsed) do
		self._minis += 1
		-- one model of the pool at random; the shooter (last) is its own kind, since it shoots
		local pick = self._rng:NextInteger(1, #self._miniPool)
		self:_spawnAt(
			if pick > #Config.Maps[Config.Run.Map].Enemies.Chasers then SHOOTER_MINI_KIND else MINI_KIND,
			ox,
			oz,
			cfg.BossSpawnMinDistance,
			hpMul
		)
		print("[EnemyService] miniboss", self._minis)
	end
	if not self._finalSpawned and Timeline.finalDue(Config.Timeline, elapsed) then
		self._finalSpawned = true
		self:_spawnAt(FINAL_KIND, ox, oz, cfg.BossSpawnMinDistance, 1)
		print("[EnemyService] final boss")
	end
end

-- Sends the ids of enemies that left the field without dying, so clients drop them at once.
function EnemyService:_vanish(ids: { number })
	if #ids > 0 then
		self.Client.Killed:FireAll(ids)
	end
end

-- The set piece `name` ("rush" or "ring", Config.Events) round or through (x, z). Its enemies count in the most at once,
-- so the farthest ordinary ones are taken away when there is no room.
function EnemyService:StartSetPiece(name: string, x: number, z: number)
	local sim, rush = self._sim, name == "rush"
	local def = if rush then Config.Events.Rush else Config.Events.Ring
	local spots, ux, uz = nil, 0, 0
	if rush then
		spots, ux, uz = Arena.rushSpots(
			x,
			z,
			self._rng:NextNumber() * 2 * math.pi,
			def.Distance,
			def.Count,
			def.Across,
			def.Spacing,
			self._reachX,
			self._reachZ
		)
	else
		spots = Arena.ringSpots(x, z, def.Radius, def.Count, self._reachX, self._reachZ)
	end
	local peak = Config.Timeline.PeakCount
	local over = sim.count + #spots // 2 - peak
	if over > 0 then
		self:_vanish(EnemySim.removeFarthest(sim, self._tx, self._tz, self._targetCount, over, FARTHEST_GO))
	end
	local _, hpMul = Timeline.at(Config.Timeline, self.RunDirector:Elapsed())
	local kind = if rush then RUSH_KIND else RING_KIND
	local hp = Config.Enemy.Hp[kind] * hpMul * self._difficulty.Hp * partyHp() * def.HpMul
	for k = 1, math.min(#spots // 2, peak - sim.count) do
		if not EnemySim.spawn(sim, kind, spots[2 * k - 1], spots[2 * k], hp) then
			break
		end
		if rush then
			local depth = (math.ceil(def.Count / def.Across) - 1) * def.Spacing
			EnemySim.rush(sim, sim.count, ux * def.Speed, uz * def.Speed, (2 * def.Distance + depth) / def.Speed)
		end
	end
	if not rush then
		self._ringEnds = self.RunDirector:Elapsed() + def.Life
	end
	self.Client.Warning:FireAll(name)
	print("[EnemyService] set piece", name)
end

-- Starts the set piece that is due, at a living player picked at random.
function EnemyService:_stepEvents()
	local due = Timeline.eventsDue(Config.Timeline, self.RunDirector:Elapsed())
	if due <= self._eventCount then
		return
	end
	self._eventCount = due
	local order = Config.Events.Order
	local pick = randomInt(1, self._targetCount)
	self:StartSetPiece(order[(due - 1) % #order + 1], self._tx[pick], self._tz[pick])
end

-- Bullets fly, then the shooters move their attacks on. One that attacks stands, and its arrow leaves partway
-- through along the line to the player it aimed at when the attack began; clients hear of the start to play it.
function EnemyService:_stepBullets(dt: number, targetCount: number)
	local bullets, cfg = self._bullets, Config.Shooter
	Projectiles.step(bullets, dt)
	-- FireEvery counts from shot to shot, so the wait for the next attack is what the attack leaves of it.
	local chance = dt / math.max(cfg.FireEvery - cfg.AttackSeconds, dt)
	local started, shots = {}, {}
	for _, kind in { 3, SHOOTER_MINI_KIND } do
		local s, sh = EnemySim.attack(
			self._sim,
			kind,
			dt,
			chance,
			cfg.AttackSeconds,
			cfg.ReleaseSeconds,
			self._random,
			self._tx,
			self._tz,
			targetCount,
			cfg.Range -- it walks on at every distance; it only starts an attack once a player is this near
		)
		table.move(s, 1, #s, #started + 1, started)
		table.move(sh, 1, #sh, #shots + 1, shots)
	end
	if #started > 0 then
		self.Client.Shooting:FireAll(started)
	end
	local fired = {}
	for k = 1, #shots, 3 do
		local x, z, angle = shots[k], shots[k + 1], shots[k + 2]
		local vx, vz = math.cos(angle) * cfg.Speed, math.sin(angle) * cfg.Speed
		local id = Projectiles.fire(bullets, x, z, vx, vz, cfg.Life)
		if id then
			table.move({ id, x, z, vx, vz }, 1, 5, #fired + 1, fired)
		end
	end
	if #fired > 0 then
		self.Client.Bullets:FireAll(fired)
	end
end

function EnemyService:_tick()
	local t0 = os.clock()
	local dt = math.min(t0 - self._lastTick, MAX_DT)
	self._lastTick = t0 -- updated while paused too, so a pause never becomes one huge dt
	if not self.RunDirector:IsRunning() then
		if self._frozenLeft > 0 then
			self._frozenLeft = 0 -- a freeze does not carry into the next run
			self.Client.Frozen:Set(false)
		end
		return
	end
	local sim = self._sim

	-- Read every character fresh each tick so respawns and late joiners just work.
	local tx, tz, n = self._tx, self._tz, 0
	for _, plr in Players:GetPlayers() do
		local char = plr.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local humanoid = char and char:FindFirstChildOfClass("Humanoid")
		if root and humanoid and humanoid.Health > 0 and not plr:GetAttribute("Down") then
			n += 1
			tx[n], tz[n] = root.Position.X, root.Position.Z
		end
	end

	self._targetCount = n

	-- Paused: nothing moves, but snapshots keep flowing so clients do not sweep every enemy as stale.
	if not self.RunDirector:IsPaused() then
		if self._frozenLeft > 0 then
			self._frozenLeft = math.max(0, self._frozenLeft - dt)
			if self._frozenLeft == 0 then
				self.Client.Frozen:Set(false)
			end
		end
		if self._ringEnds > 0 and self.RunDirector:Elapsed() >= self._ringEnds then
			self._ringEnds = 0 -- no XP and no kill for what is left of it
			self:_vanish(EnemySim.removeFarthest(sim, tx, tz, n, sim.count, RING_ONLY))
		end
		if n > 0 then
			self:_spawnWave(tx[1], tz[1])
			if self._frozenLeft == 0 then
				self:_stepEvents()
			end
		end
		if self._frozenLeft > 0 then
			-- Frozen: nobody walks, is pushed or starts a shot, but the arrows already flying go on.
			Projectiles.step(self._bullets, dt)
		else
			local grow = Timeline.speed(Config.Timeline, self.RunDirector:Elapsed())
			for kind, speed in Config.Enemy.Speeds do
				self._speeds[kind] = if kind == FINAL_KIND then speed else speed * grow
			end
			EnemySim.step(
				sim,
				dt,
				tx,
				tz,
				n,
				self._speeds,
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
				Config.Enemy.SeparationMaxNeighbors,
				sim.kinds,
				Config.Enemy.Heavy
			)
			-- Last, after the walk, the push and the separation, which are all that move an enemy.
			EnemySim.clamp(sim, self._reachX, self._reachZ)
			self:_vanish(EnemySim.removeSpent(sim, self._reachX, self._reachZ))
			self:_stepBullets(dt, n)
		end
	end

	if self._graveCount > 0 then
		local told, shown = {}, self._graveShown
		for i = 1, sim.count do
			if sim.kinds[i] == GRAVE_KIND then
				local left = math.ceil(sim.hps[i])
				if shown[sim.ids[i]] ~= left then
					shown[sim.ids[i]] = left
					table.insert(told, sim.ids[i])
					table.insert(told, left)
				end
			end
		end
		if #told > 0 then
			self.Client.Graves:FireAll(told)
		end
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
				"[EnemyService] elapsed=%.0f bullets=%d enemies=%d near=%d kills=%d packets/tick=%.1f bytes/tick=%.0f tickMs avg=%.3f max=%.3f",
				self.RunDirector:Elapsed(),
				self._bullets.count,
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
