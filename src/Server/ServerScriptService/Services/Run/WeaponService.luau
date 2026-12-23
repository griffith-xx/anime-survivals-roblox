local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Beam = require(ReplicatedStorage.Shared.Beam)
local Prism = require(ReplicatedStorage.Shared.Prism)
local Bounce = require(ReplicatedStorage.Shared.Bounce)
local Boomerang = require(ReplicatedStorage.Shared.Boomerang)
local Config = require(ReplicatedStorage.Shared.Config)
local Loadout = require(ReplicatedStorage.Shared.Loadout)

-- Every living player fires every weapon they hold by itself. The client only draws the result; it sends nothing.
local WeaponService = Owl.CreateService({
	Name = "WeaponService",
	Dependencies = { "RunDirectorService", "EnemyService", "PartyService", "GemService", "LoadoutService" },
	Client = {
		-- flat array: shooter UserId, px, pz, then id, x, z, damage of each target hit.
		-- A swing also sends { aim angle, range, arc in degrees }; a lane weapon sends { dx, dz, length } of its shot. Then the weapon id, the splash or pulse radius (nil without one)
		-- and true for a later round of a pulse.
		-- A weapon that leaves something behind sends it with no targets: { seconds } for a Seal or a fire patch at
		-- (px, pz), { dx, dz, length } for a thrown ring. Its hits then come as a Fired with no swing.
		Fired = Owl.CreateSignal(),
		-- A weapon with Charge starts its wind-up: (shooter UserId, seconds until the blast). The blast comes as a Fired of
		-- that weapon, with no swing, and is sent even when nothing was hit.
		Charge = Owl.CreateSignal(),
	},
})

function WeaponService:OwlInit()
	self.RunDirector = Owl.GetService("RunDirectorService")
	self.EnemyService = Owl.GetService("EnemyService")
	self.PartyService = Owl.GetService("PartyService")
	self.GemService = Owl.GetService("GemService")
	self.LoadoutService = Owl.GetService("LoadoutService")
	self._next = {} -- Player -> weapon id -> os.clock() time it may fire again
	self._struck = {}
	self._deadXZ = {}
	self._zones = {} -- Seals on the ground
	self._trails = {} -- UserId -> { x, z of the last patch, patches } of Fire Steps
	self._rings = {} -- Wind Rings in flight
	self._tags = {} -- Blast Tags waiting to blast
	self._shatters = {} -- Frost Novas whose ice waits to shatter
	self._spots = {} -- Prism Beam: where the enemies near its target stand (EnemyService:NearestSpots)
	self._whirls = {} -- UserId -> { x, z, full } of the last Shadow Dance throw
	self._bouncers = {} -- Shadow Dance's kunai in flight
end

function WeaponService:OwlStart()
	Owl.Util.Scheduler:Every(1 / Config.Net.TickRate, function()
		self:_tick()
	end, { BudgetCost = 0.5 })
end

-- Sends hits that another Service dealt (the Flame pickup) in the format of Fired, so the damage numbers and hit flashes
-- of the clients work for them too.
function WeaponService:Emit(flat: { number }, swing: { number }?, id: string, area: number?)
	self.Client.Fired:FireAll(flat, swing, id, area)
end

function WeaponService:OwlOnPlayerRemoving(plr: Player)
	self._next[plr] = nil
	self._trails[plr.UserId] = nil
	self._whirls[plr.UserId] = nil
end

function WeaponService:_tick()
	if not self.RunDirector:IsActive() then
		return
	end
	local now = os.clock()
	-- What is on the ground or in the air ages by the run clock, which stands still while the run is paused.
	local elapsed = self.RunDirector:Elapsed()
	local dt = math.clamp(elapsed - (self._elapsed or elapsed), 0, 0.25)
	self._elapsed = elapsed
	self:_stepZones(dt)
	self:_stepTrails(dt)
	self:_stepRings(dt)
	self:_stepTags(dt)
	self:_stepShatters(dt)
	self:_stepBouncers(dt)
	for _, plr in Players:GetPlayers() do
		local char = plr.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local loadout = self.LoadoutService:Get(plr)
		-- A pause can start inside this loop (a gem drop fills the XP bar), so it is checked for each player.
		if root and loadout and self.PartyService:IsAlive(plr) and self.RunDirector:IsActive() then
			local mods = self.LoadoutService:Mods(plr)
			local next = self._next[plr]
			if next == nil then
				next = {}
				self._next[plr] = next
			end
			for _, held in loadout.weapons do
				if Config.Weapons[held.id].Steps then
					self:_dropPatch(plr.UserId, root.Position, held, mods)
				end
				if Config.Weapons[held.id].Aura then
					-- Clients draw the circle round whoever has this attribute, as wide as what it hits.
					plr:SetAttribute(held.id, Loadout.weaponStats(Config.Weapons[held.id], held.level, mods).Radius)
				end
				if now >= (next[held.id] or 0) then
					self:_fire(plr.UserId, root.CFrame, held, mods, next, now)
				end
			end
		end
	end
end

-- The root of a player whose weapons still act: in the game, standing and not down.
function WeaponService:_rootOf(userId: number): BasePart?
	local plr = Players:GetPlayerByUserId(userId)
	local root = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	return if root and self.PartyService:IsAlive(plr) then root else nil
end

-- Everything that follows a hit by a player's weapon: drops the gems of the `kills` it made (their places are in
-- self._deadXZ), then the Frost Amulet slow of the player who hit. It reads self._struck, which holds the hit just made, and the Soul Vial heal for the kills.
function WeaponService:_after(userId: number, hits: number, kills: number)
	local deadXZ = self._deadXZ
	for k = 1, kills do
		self.GemService:Drop(deadXZ[2 * k - 1], deadXZ[2 * k])
	end
	if hits <= 0 then
		return
	end
	local plr = Players:GetPlayerByUserId(userId)
	local mods = plr and self.LoadoutService:Mods(plr)
	if mods and mods.chill > 0 then
		local chill = Config.Chill
		self.EnemyService:SlowStruck(self._struck, hits, mods.chill, chill.Slow, chill.Seconds * mods.duration)
	end
	if plr and mods and kills > 0 and mods.leech > 0 then
		self.PartyService:Leech(plr, kills) -- Soul Vial
	end
end

-- Drops the gems of what a Seal, a patch or a ring killed and sends its hits, if any.
function WeaponService:_report(userId: number, x: number, z: number, hits: number, kills: number, id: string, area)
	local struck = self._struck
	self:_after(userId, hits, kills)
	if hits > 0 then
		self.Client.Fired:FireAll({ userId, x, z, table.unpack(struck, 1, 4 * hits) }, nil, id, area)
	end
end

function WeaponService:_stepZones(dt: number)
	for n = #self._zones, 1, -1 do
		local zone = self._zones[n]
		local alive = self:_rootOf(zone.userId) ~= nil
		zone.left -= dt
		zone.wait -= dt
		if alive and zone.pull then
			-- A Void Orb sucks on every tick, faster than enemies walk, and holds what it caught until a little after it ends.
			local def = Config.Weapons[zone.id]
			self.EnemyService:Drag(
				zone.x,
				zone.z,
				zone.stats.Radius,
				def.Pull * dt,
				def.Spin * dt,
				def.HoldSlow,
				def.HoldSeconds
			)
		end
		if alive and zone.wait <= 0 then
			zone.wait += zone.tick
			local hits, kills = self.EnemyService:HitSpots(
				{ zone.x, zone.z },
				zone.stats.Radius,
				zone.stats.Damage,
				self._struck,
				self._deadXZ
			)
			self:_report(zone.userId, zone.x, zone.z, hits, kills, zone.id, zone.stats.Radius)
		end
		if alive and zone.left <= 0 and zone.blast then
			-- A Void Orb ends in a burst, sent with `true` in the last slot so clients draw it big (even with no hits).
			local hits, kills = self.EnemyService:HitCircle(
				zone.x,
				zone.z,
				zone.stats.Radius,
				zone.blast,
				0,
				self._struck,
				self._deadXZ
			)
			self:_after(zone.userId, hits, kills)
			self.Client.Fired:FireAll(
				{ zone.userId, zone.x, zone.z, table.unpack(self._struck, 1, 4 * hits) },
				nil,
				zone.id,
				zone.stats.Radius,
				true
			)
		end
		if not alive or zone.left <= 0 then
			table.remove(self._zones, n)
		end
	end
end

-- Prism Beam: a lane from the player to the nearest enemy in reach, which breaks there into stats.Count rays (Shared/Prism)
-- at the enemies nearest to it, each a lane of Split studs starting Gap past the target and doing SplitShare of the
-- damage. The first Fired carries the shape for clients to draw, { tx, tz, gap, split, ray dx, ray dz, ... } in the swing
-- slot; each ray's hits follow without one. Returns false when nothing is in reach.
function WeaponService:_prism(userId: number, cf: CFrame, held, stats): boolean
	local def = Config.Weapons[held.id]
	local px, pz = cf.Position.X, cf.Position.Z
	local tx, tz = self.EnemyService:NearestSpot(px, pz, stats.Range)
	if not tx then
		return false
	end
	local dx, dz = tx - px, tz - pz
	local len = math.sqrt(dx * dx + dz * dz)
	if len > 1e-3 then
		dx, dz = dx / len, dz / len
	else
		-- the target stands on the player: the rays fan out the way the player faces
		local lx, lz = cf.LookVector.X, cf.LookVector.Z
		local look = math.sqrt(lx * lx + lz * lz)
		dx, dz = if look > 1e-3 then lx / look else 1, if look > 1e-3 then lz / look else 0
	end
	local struck, deadXZ = self._struck, self._deadXZ
	local half = stats.Width / 2
	local hits, kills = self.EnemyService:HitLane(px, pz, dx, dz, len, half, stats.Damage, 0, struck, deadXZ)
	self:_after(userId, hits, kills)
	-- the enemies nearest the target, the target itself among them while it lives (Prism.rays skips it)
	local spots = self._spots
	self.EnemyService:NearestSpots(tx, tz, def.Split, stats.Count + 1, spots)
	local rays = Prism.rays(tx, tz, dx, dz, spots, stats.Count, math.rad(def.RayFan), def.Gap)
	local swing = { tx, tz, def.Gap, def.Split }
	table.move(rays, 1, #rays, 5, swing)
	self.Client.Fired:FireAll({ userId, px, pz, table.unpack(struck, 1, 4 * hits) }, swing, held.id, nil)
	for k = 1, #rays // 2 do
		local rx, rz = rays[2 * k - 1], rays[2 * k]
		local ox, oz = tx + rx * def.Gap, tz + rz * def.Gap
		local rayHits, rayKills =
			self.EnemyService:HitLane(ox, oz, rx, rz, def.Split, half, stats.Damage * def.SplitShare, 0, struck, deadXZ)
		self:_after(userId, rayHits, rayKills)
		if rayHits > 0 then
			self.Client.Fired:FireAll({ userId, ox, oz, table.unpack(struck, 1, 4 * rayHits) }, nil, held.id, nil)
		end
	end
	return true
end

-- Fire Steps: a new patch once the player has walked Spacing studs from the last one.
function WeaponService:_dropPatch(userId: number, at: Vector3, held, mods)
	local def = Config.Weapons[held.id]
	local trail = self._trails[userId]
	if trail == nil then
		self._trails[userId] = { x = at.X, z = at.Z, patches = {} }
		return
	end
	if (at.X - trail.x) ^ 2 + (at.Z - trail.z) ^ 2 < def.Spacing ^ 2 then
		return
	end
	local stats = Loadout.weaponStats(def, held.level, mods)
	trail.x, trail.z = at.X, at.Z
	table.insert(trail.patches, { x = at.X, z = at.Z, left = stats.Duration })
	self.Client.Fired:FireAll({ userId, at.X, at.Z }, { stats.Duration }, held.id, stats.Radius)
end

function WeaponService:_stepTrails(dt: number)
	for userId, trail in self._trails do
		if not self:_rootOf(userId) then
			self._trails[userId] = nil
			continue
		end
		for n = #trail.patches, 1, -1 do
			trail.patches[n].left -= dt
			if trail.patches[n].left <= 0 then
				table.remove(trail.patches, n)
			end
		end
	end
end

function WeaponService:_stepRings(dt: number)
	for n = #self._rings, 1, -1 do
		local ring = self._rings[n]
		local root = self:_rootOf(ring.userId)
		if not root then
			table.remove(self._rings, n)
			continue
		end
		local flight = ring.flight
		local leg = flight.leg
		-- shortcut: hits are tested where the ring ends each tick (4 studs apart at 15 Hz, inside its width); test
		-- the path between if Speed grows past twice HitRadius a tick.
		local done = Boomerang.step(flight, dt)
		local hits, kills = self.EnemyService:HitSpots(
			{ flight.x, flight.z },
			ring.stats.HitRadius,
			ring.stats.Damage,
			self._struck,
			self._deadXZ,
			ring.skip
		)
		self:_report(ring.userId, flight.x, flight.z, hits, kills, ring.id, ring.stats.HitRadius)
		if flight.leg ~= leg then
			table.clear(ring.skip) -- it cuts everyone once more after each turn
		end
		if done then
			table.remove(self._rings, n)
		end
	end
end

-- Blast Tags: each one blasts a circle where it was put once its Delay of run time has passed. A player who is gone or
-- down loses their tags, like a Seal.
function WeaponService:_stepTags(dt: number)
	for n = #self._tags, 1, -1 do
		local tag = self._tags[n]
		tag.left -= dt
		if not self:_rootOf(tag.userId) then
			table.remove(self._tags, n)
		elseif tag.left <= 0 then
			table.remove(self._tags, n)
			local radius = tag.radius or tag.stats.Radius
			local hits, kills =
				self.EnemyService:HitSpots({ tag.x, tag.z }, radius, tag.stats.Damage, self._struck, self._deadXZ)
			-- Sent even when it hit nothing, so clients draw the blast.
			self:_after(tag.userId, hits, kills)
			self.Client.Fired:FireAll(
				{ tag.userId, tag.x, tag.z, table.unpack(self._struck, 1, 4 * hits) },
				nil,
				tag.id,
				radius
			)
			if Config.Weapons[tag.id].ChainDelay then
				self:_chainOn(tag, kills)
			end
		end
	end
end

-- Chain Talisman: every enemy the blast of `tag` killed (self._deadXZ) blows up in turn, until the throw's allowance of
-- ChainCap chained blasts is used. A talisman's Fired carries { delay, x, z of the blast that set it off } as the swing.
function WeaponService:_chainOn(tag, kills: number)
	local def = Config.Weapons[tag.id]
	local chain = tag.chain or { left = def.ChainCap }
	local radius = tag.stats.Radius * def.ChainScale
	local deadXZ = self._deadXZ
	for k = 1, math.min(kills, chain.left) do
		local x, z = deadXZ[2 * k - 1], deadXZ[2 * k]
		chain.left -= 1
		table.insert(self._tags, {
			userId = tag.userId,
			id = tag.id,
			x = x,
			z = z,
			left = def.ChainDelay,
			stats = tag.stats,
			radius = radius,
			chain = chain,
		})
		self.Client.Fired:FireAll({ tag.userId, x, z }, { def.ChainDelay, tag.x, tag.z }, tag.id, radius)
	end
end

-- Frost Nova's ice: once the freeze is over, every enemy within ShardRadius of each frozen enemy still alive takes
-- Shatter times the damage, once. Sent as a Fired with { 0, x1, z1, ... } (the frozen spots) in the swing slot, so
-- clients break the ice blocks. A player who is gone or down loses it, like a Blast Tag.
function WeaponService:_stepShatters(dt: number)
	for n = #self._shatters, 1, -1 do
		local ice = self._shatters[n]
		ice.left -= dt
		if not self:_rootOf(ice.userId) then
			table.remove(self._shatters, n)
		elseif ice.left <= 0 then
			table.remove(self._shatters, n)
			local spots = self._spots
			local count = self.EnemyService:SpotsOf(ice.ids, spots)
			if count > 0 then
				local def = Config.Weapons[ice.id]
				local hits, kills = self.EnemyService:HitSpots(
					spots,
					def.ShardRadius,
					ice.stats.Damage * def.Shatter,
					self._struck,
					self._deadXZ
				)
				self:_after(ice.userId, hits, kills)
				self.Client.Fired:FireAll(
					{ ice.userId, spots[1], spots[2], table.unpack(self._struck, 1, 4 * hits) },
					{ 0, table.unpack(spots, 1, 2 * count) },
					ice.id,
					def.ShardRadius
				)
			end
		end
	end
end

-- One kunai: a lane shot like Red's, along the unit direction (dx, dz) from (px, pz). Like Red it flies whether or not
-- anything stands in the lane.
function WeaponService:_kunai(userId: number, px: number, pz: number, dx: number, dz: number, held, stats)
	local struck, deadXZ = self._struck, self._deadXZ
	local hits, kills = self.EnemyService:HitLane(
		px,
		pz,
		dx,
		dz,
		stats.Range,
		stats.Width / 2,
		stats.Damage,
		0,
		struck,
		deadXZ,
		stats.Knockback
	)
	self:_after(userId, hits, kills)
	self.Client.Fired:FireAll(
		{ userId, px, pz, table.unpack(struck, 1, 4 * hits) },
		{ dx, dz, stats.Range },
		held.id,
		nil
	)
end

-- Kunai Fan: Count kunai thrown at once, Fan radians apart and centred on the way the player faces, each a lane shot
-- like Red's. Lanes overlap near the player, so a close enemy can be hit by several.
function WeaponService:_fan(userId: number, cf: CFrame, held, stats)
	local lx, lz = cf.LookVector.X, cf.LookVector.Z
	if lx * lx + lz * lz <= 1e-6 then
		return false
	end
	local pos = cf.Position
	for _, angle in Beam.angles(math.atan2(lz, lx), stats.Count, Config.Weapons[held.id].Fan) do
		self:_kunai(userId, pos.X, pos.Z, math.cos(angle), math.sin(angle), held, stats)
	end
	return true
end

-- Cannon: a volley of stats.Count lane shots along the unit direction (dx, dz), side by side Gap studs apart and centred
-- on the player, each hit like a kunai (every lane hits whoever stands in it, so an enemy in two lanes is hit twice).
function WeaponService:_cannon(userId: number, px: number, pz: number, dx: number, dz: number, held, stats)
	local gap = Config.Weapons[held.id].Gap
	for i = 1, stats.Count do
		local side = (i - (stats.Count + 1) / 2) * gap
		self:_kunai(userId, px - dz * side, pz + dx * side, dx, dz, held, stats)
	end
end

-- Shadow Dance: stats.Count kunai thrown from (px, pz) at random, each to bounce about the circle of stats.Range (see
-- Shared/Bounce); _stepBouncers cuts along the way. A player who has not walked `def.WalkStuds` from where they last threw
-- waits the whole cooldown; one who has waits only `def.WalkCooldown` of it. Where they stood is the server's own view,
-- never the client's word. The swing is how many numbers each kunai's path takes, then the paths without their start.
function WeaponService:_whirl(userId: number, px: number, pz: number, held, stats, next, now: number)
	local def = Config.Weapons[held.id]
	local last = self._whirls[userId]
	if last and now < last.full and (px - last.x) ^ 2 + (pz - last.z) ^ 2 < def.WalkStuds ^ 2 then
		return
	end
	self._whirls[userId] = { x = px, z = pz, full = now + stats.Cooldown }
	next[held.id] = now + stats.Cooldown * def.WalkCooldown
	local swing = { 2 * (def.Bounces + 1) }
	for _ = 1, stats.Count do
		local path = Bounce.path(px, pz, stats.Range, def.Bounces, math.random)
		table.insert(self._bouncers, { userId = userId, id = held.id, stats = stats, path = path, travelled = 0 })
		table.move(path, 3, #path, #swing + 1, swing)
	end
	self.Client.Fired:FireAll({ userId, px, pz }, swing, held.id)
end

-- Moves Shadow Dance's kunai on and hits along what each one crossed this tick; one Fired a player with all the hits.
function WeaponService:_stepBouncers(dt: number)
	if dt <= 0 then
		return
	end
	local struck, deadXZ = self._struck, self._deadXZ
	local sent = {} -- UserId -> { id, flat }
	for n = #self._bouncers, 1, -1 do
		local kunai = self._bouncers[n]
		local userId, stats = kunai.userId, kunai.stats
		if not self:_rootOf(userId) then
			table.remove(self._bouncers, n)
			continue
		end
		local from = kunai.travelled
		kunai.travelled += Config.Weapons[kunai.id].Speed * dt
		local flying = Bounce.walk(kunai.path, from, kunai.travelled, function(x, z, dx, dz, length)
			local hits, kills =
				self.EnemyService:HitLane(x, z, dx, dz, length, stats.Width / 2, stats.Damage, 0, struck, deadXZ)
			self:_after(userId, hits, kills)
			if hits > 0 then
				local out = sent[userId]
				if not out then
					out = { id = kunai.id, flat = { userId, x, z } }
					sent[userId] = out
				end
				table.move(struck, 1, 4 * hits, #out.flat + 1, out.flat)
			end
		end)
		if not flying then
			table.remove(self._bouncers, n)
		end
	end
	for _, out in sent do
		self.Client.Fired:FireAll(out.flat, nil, out.id)
	end
end

-- A later round of a circle weapon, from where its player stands now. The client draws nothing new for it (the
-- last argument), but still shows the hit numbers and flashes.
function WeaponService:_again(userId: number, stats, id: string)
	-- A pause holds the round until the run goes on, as _blast does.
	while self.RunDirector:IsRunning() and not self.RunDirector:IsActive() do
		task.wait(0.1)
	end
	local plr = Players:GetPlayerByUserId(userId)
	local root = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if not (root and self.RunDirector:IsActive() and self.PartyService:IsAlive(plr)) then
		return
	end
	local struck, deadXZ = self._struck, self._deadXZ
	local px, pz = root.Position.X, root.Position.Z
	local hits, kills =
		self.EnemyService:HitCircle(px, pz, stats.Radius, stats.Damage, stats.Knockback or 0, struck, deadXZ)
	self:_after(userId, hits, kills)
	if hits > 0 then
		self.Client.Fired:FireAll({ userId, px, pz, table.unpack(struck, 1, 4 * hits) }, nil, id, stats.Radius, true)
	end
end

-- Purple's wind-up: clients draw it for `seconds`, then the circle is hit where the player stands by then.
function WeaponService:_charge(userId: number, stats, id: string, seconds: number)
	self.Client.Charge:FireAll(userId, seconds)
	task.delay(seconds, function()
		self:_blast(userId, stats, id)
	end)
end

-- The hit of a weapon with Charge. A pause (level-up, chest) holds it until the run goes on; the end of the run, a
-- player who has left or who is down drops it. The blast is sent even when nothing was hit, so clients draw it.
function WeaponService:_blast(userId: number, stats, id: string)
	while self.RunDirector:IsRunning() and not self.RunDirector:IsActive() do
		task.wait(0.1)
	end
	local plr = Players:GetPlayerByUserId(userId)
	local root = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if not (plr and root and self.RunDirector:IsActive() and self.PartyService:IsAlive(plr)) then
		return
	end
	local struck, deadXZ = self._struck, self._deadXZ
	local px, pz = root.Position.X, root.Position.Z
	local hits, kills = self.EnemyService:HitCircle(px, pz, stats.Radius, stats.Damage, 0, struck, deadXZ)
	self:_after(userId, hits, kills)
	self.Client.Fired:FireAll({ userId, px, pz, table.unpack(struck, 1, 4 * hits) }, nil, id, stats.Radius)
end

-- The blast at the end of a Red bolt: a circle of stats.Splash at (x, z). A pause holds it; the end of the run drops it.
-- Sent only when it hit something: the client draws the blast itself when the bolt arrives.
function WeaponService:_burst(userId: number, id: string, x: number, z: number, stats)
	while self.RunDirector:IsRunning() and not self.RunDirector:IsActive() do
		task.wait(0.1)
	end
	if not self.RunDirector:IsActive() then
		return
	end
	local struck, deadXZ = self._struck, self._deadXZ
	local hits, kills = self.EnemyService:HitCircle(x, z, stats.Splash, stats.Damage, 0, struck, deadXZ)
	self:_after(userId, hits, kills)
	if hits > 0 then
		self.Client.Fired:FireAll({ userId, x, z, table.unpack(struck, 1, 4 * hits) }, nil, id, stats.Splash)
	end
end

function WeaponService:_fire(userId: number, cf: CFrame, held, mods, next, now: number)
	local def = Config.Weapons[held.id]
	local stats = Loadout.weaponStats(def, held.level, mods)
	-- SpiritMask: one roll for each time a weapon fires; a critical hit does Config.Crit.Multiplier times the damage.
	-- A negative Damage marks it as critical: EnemyService._strike deals the absolute value and sends the sign on.
	if mods.crit > 0 and math.random() < mods.crit then
		stats.Damage *= -Config.Crit.Multiplier
	end
	if def.Charge then
		-- It fires on every cooldown, whether or not anything is near.
		self:_charge(userId, stats, held.id, def.Charge)
		next[held.id] = now + stats.Cooldown
		return
	end
	local struck, deadXZ = self._struck, self._deadXZ
	local px, pz = cf.Position.X, cf.Position.Z
	if def.Tag then
		-- Put where the nearest enemy in reach stands (a Meteor Staff: where the thickest group stands); nothing in reach,
		-- nothing is thrown. A Meteor Staff drops stats.Count meteors (levels and Clone Scroll add some), each on another
		-- crowd when it can, landing Stagger seconds apart. The swing is { delay, which meteor }.
		local chosen = {}
		for k = 1, if def.Dense then stats.Count or 1 else 1 do
			local tx, tz
			if def.Dense then
				tx, tz = self.EnemyService:DensestSpot(px, pz, stats.Range, stats.Radius, def.Dense, chosen)
			else
				tx, tz = self.EnemyService:NearestSpot(px, pz, stats.Range)
			end
			if not tx then
				break
			end
			table.insert(chosen, tx)
			table.insert(chosen, tz)
			local delay = def.Delay + (k - 1) * (def.Stagger or 0)
			table.insert(self._tags, { userId = userId, id = held.id, x = tx, z = tz, left = delay, stats = stats })
			self.Client.Fired:FireAll({ userId, tx, tz }, { delay, k }, held.id, stats.Radius)
		end
		if #chosen > 0 then
			next[held.id] = now + stats.Cooldown
		end
		return
	elseif def.Fan then
		if self:_fan(userId, cf, held, stats) then
			next[held.id] = now + stats.Cooldown
		end
		return
	elseif def.Prism then
		-- Fires only with an enemy in reach; nothing in reach, no cooldown.
		if self:_prism(userId, cf, held, stats) then
			next[held.id] = now + stats.Cooldown
		end
		return
	elseif def.Whirl then
		self:_whirl(userId, px, pz, held, stats, next, now)
		return
	elseif def.Jumps then
		-- A Chain Storm: nothing in reach, nothing is struck and the cooldown does not start. The swing is how many
		-- enemies each bolt hit, in the order they are struck.
		local lengths = {}
		local hits, kills = self.EnemyService:HitChain(
			px,
			pz,
			stats.Range,
			stats.Targets,
			def.Jumps,
			stats.Splash,
			stats.Damage,
			struck,
			deadXZ,
			lengths
		)
		if hits > 0 then
			self:_after(userId, hits, kills)
			self.Client.Fired:FireAll({ userId, px, pz, table.unpack(struck, 1, 4 * hits) }, lengths, held.id)
			next[held.id] = now + stats.Cooldown
		end
		return
	elseif def.Pull then
		-- A Void Orb lands on the nearest enemy in reach; nothing in reach, nothing is dropped and the cooldown does not start.
		local ox, oz = self.EnemyService:NearestSpot(px, pz, stats.Range)
		if ox then
			table.insert(self._zones, {
				userId = userId,
				id = held.id,
				x = ox,
				z = oz,
				stats = stats,
				tick = def.Tick,
				wait = def.Tick,
				left = stats.Duration,
				pull = true,
				blast = stats.Damage * def.BlastMult,
			})
			self.Client.Fired:FireAll({ userId, ox, oz }, { stats.Duration }, held.id, stats.Radius)
			next[held.id] = now + stats.Cooldown
		end
		return
	elseif def.Zone then
		table.insert(self._zones, {
			userId = userId,
			id = held.id,
			x = px,
			z = pz,
			stats = stats,
			tick = def.Tick,
			wait = def.Tick,
			left = stats.Duration,
		})
		self.Client.Fired:FireAll({ userId, px, pz }, { stats.Duration }, held.id, stats.Radius)
		next[held.id] = now + stats.Cooldown
		return
	elseif def.Steps then
		-- All of the player's patches burn together, so an enemy standing on two is hurt once. The cooldown runs only
		-- after a burn that hit something.
		local trail = self._trails[userId]
		local spots = {}
		for _, patch in if trail then trail.patches else {} do
			table.insert(spots, patch.x)
			table.insert(spots, patch.z)
		end
		local hits, kills = self.EnemyService:HitSpots(spots, stats.Radius, stats.Damage, struck, deadXZ)
		self:_report(userId, px, pz, hits, kills, held.id, stats.Radius)
		if hits > 0 then
			next[held.id] = now + stats.Cooldown
		end
		return
	elseif def.Boomerang then
		-- Thrown only when an enemy is in reach, at the nearest one all round: one ring (Clone Scroll adds none) that
		-- swings to and fro stats.Turns times (levels add some) before it flies off.
		local dx, dz = self.EnemyService:AimAhead(px, pz, stats.Range, 1, 0, 180)
		if dx then
			table.insert(self._rings, {
				userId = userId,
				id = held.id,
				stats = stats,
				flight = Boomerang.new(px, pz, dx, dz, stats.Range, def.Back, def.Speed, stats.Turns),
				skip = {},
			})
			self.Client.Fired:FireAll(
				{ userId, px, pz },
				{ dx, dz, stats.Range, stats.Turns },
				held.id,
				stats.HitRadius
			)
			next[held.id] = now + stats.Cooldown
		end
		return
	elseif def.Volley then
		-- Shot at the nearest enemy all round; nothing in reach, nothing is fired and the cooldown does not start.
		local dx, dz = self.EnemyService:AimAhead(px, pz, stats.Range, 1, 0, 180)
		if dx then
			self:_cannon(userId, px, pz, dx, dz, held, stats)
			next[held.id] = now + stats.Cooldown
		end
		return
	end
	local hits, kills, swing
	if stats.Arc then
		local angle
		-- An arc weapon with a Knockback (the Whip) blows what it hits away.
		hits, kills, angle =
			self.EnemyService:HitArc(px, pz, stats.Range, stats.Arc, stats.Damage, struck, deadXZ, stats.Knockback)
		if def.Always and hits == 0 then
			angle = math.atan2(cf.LookVector.Z, cf.LookVector.X)
		end
		swing = { angle, stats.Range, stats.Arc }
	elseif stats.Radius then
		if stats.Slow then
			-- Frost Nova: the circle also slows what it hits (Slow 1 freezes it).
			hits, kills = self.EnemyService:HitChill(
				px,
				pz,
				stats.Radius,
				stats.Damage,
				stats.Slow,
				stats.SlowSeconds,
				struck,
				deadXZ
			)
			if hits > 0 and def.Shatter then
				-- The ice shatters when the freeze ends; clients draw a block on each frozen enemy: { seconds, x1, z1, ... }.
				local ids = {}
				for k = 1, hits do
					ids[struck[4 * k - 3]] = true
				end
				local count = self.EnemyService:SpotsOf(ids, self._spots)
				if count > 0 then
					table.insert(
						self._shatters,
						{ userId = userId, id = held.id, ids = ids, left = stats.SlowSeconds, stats = stats }
					)
					swing = { stats.SlowSeconds, table.unpack(self._spots, 1, 2 * count) }
				end
			end
		else
			hits, kills =
				self.EnemyService:HitCircle(px, pz, stats.Radius, stats.Damage, stats.Knockback or 0, struck, deadXZ)
		end
		if hits > 0 and def.Rounds then
			for round = 1, def.Rounds - 1 do
				task.delay(round * def.RoundGap, function()
					self:_again(userId, stats, held.id)
				end)
			end
		end
	elseif stats.Width then
		-- A lane in front: the way the character faces now (flat), sent as { dx, dz, length } in the swing slot.
		local lx, lz = cf.LookVector.X, cf.LookVector.Z
		local len = math.sqrt(lx * lx + lz * lz)
		if len > 1e-3 then
			lx, lz = lx / len, lz / len
			if def.LockAngle then
				-- Locks on the nearest enemy within LockAngle either side of the facing; none there, it goes straight ahead.
				local ax, az = self.EnemyService:AimAhead(px, pz, stats.Range, lx, lz, def.LockAngle)
				if ax then
					lx, lz = ax, az
				end
			end
			hits, kills = self.EnemyService:HitLane(
				px,
				pz,
				lx,
				lz,
				stats.Range,
				stats.Width / 2,
				stats.Damage,
				if def.NoCarry then 0 else stats.Range / def.Fx.Speed, -- they arrive when the bolt does
				struck,
				deadXZ,
				stats.Knockback
			)
			swing = { lx, lz, stats.Range }
			if stats.Splash then
				-- The blast where the bolt ends, when it gets there (the carried enemies arrive with it).
				task.delay(stats.Range / def.Fx.Speed, function()
					self:_burst(userId, held.id, px + lx * stats.Range, pz + lz * stats.Range, stats)
				end)
			end
		else
			hits, kills = 0, 0
		end
	else
		local targets
		hits, kills, targets = self.EnemyService:HitNearest(
			px,
			pz,
			stats.Range,
			stats.Owls or stats.Targets, -- an owl is a target, Clone Scroll adds none
			stats.Damage,
			struck,
			deadXZ,
			if stats.Splash and stats.Splash > 0 then stats.Splash else nil, -- 0 hurts only the targets
			def.Random,
			def.Farthest
		)
		-- The client draws one strike or bullet for each of the weapon's own targets (CloneScroll adds some); the rest of
		-- what was hit is splash.
		swing = { targets, stats.Owls } -- Spirit Owl also sends how many owls it holds
	end
	self:_after(userId, hits, kills)
	-- A lane weapon (Red) fires whether or not anything stands in it, like the Knife of Vampire Survivors.
	if hits > 0 or (stats.Width and swing) or def.Always then
		self.Client.Fired:FireAll(
			{ userId, px, pz, table.unpack(struck, 1, 4 * hits) },
			swing,
			held.id,
			stats.Splash or stats.Radius
		)
		-- shortcut: the cooldown is counted from this tick, so the real rate is rounded up to a whole tick.
		next[held.id] = now + stats.Cooldown
	end
end

return WeaponService
