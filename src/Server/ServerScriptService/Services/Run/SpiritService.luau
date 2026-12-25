local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)

local SAMPLES = 12 -- enemies tried to find the thickest crowd
local BURN_TICK = 0.5 -- seconds between the hits of a burning lane
-- The two spirits a player can have, by the end of the names of their attributes: the crest's, and the second crest's.
local SLOTS = { "", "2" }

-- The moves of the companion spirits (Config.Spirits). PlayerDataService names each player's spirit in the attributes
-- Spirit and SpiritTier; this Service times the move and does it. Clients draw it from SpiritMove (where it starts and
-- which way) and SpiritMoves (a count, so two equal moves are still two). A client sends nothing.
local SpiritService = Owl.CreateService({
	Name = "SpiritService",
	Dependencies = {
		"RunDirectorService",
		"EnemyService",
		"LoadoutService",
		"PartyService",
		"GemService",
		"WeaponService",
		"RewardService",
	},
	Client = {},
})

function SpiritService:OwlInit()
	self.RunDirector = Owl.GetService("RunDirectorService")
	self.EnemyService = Owl.GetService("EnemyService")
	self.LoadoutService = Owl.GetService("LoadoutService")
	self.PartyService = Owl.GetService("PartyService")
	self.GemService = Owl.GetService("GemService")
	self.WeaponService = Owl.GetService("WeaponService")
	self.RewardService = Owl.GetService("RewardService")
	self._state = { [""] = {}, ["2"] = {} } -- slot -> player -> { left = seconds to the next move, windup = seconds to the strike, x, z, dx, dz }
	self._struck = {}
	self._deadXZ = {}
	self._burns = {} -- lanes left burning: { plr, x, z, dx, dz, def, damage, ticks, wait }
end

function SpiritService:OwlStart()
	Owl.Util.Scheduler:Every(1 / Config.Net.TickRate, function()
		-- By the run clock, which stands still while the run is paused.
		local elapsed = self.RunDirector:Elapsed()
		local dt = math.clamp(elapsed - (self._elapsed or elapsed), 0, 0.25)
		self._elapsed = elapsed
		for _, plr in Players:GetPlayers() do
			-- A pause can start inside this loop (gathered XP fills the bar), so it is checked for each player.
			if not self.RunDirector:IsActive() then
				break
			end
			local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
			local able = root and self.LoadoutService:Get(plr) and self.PartyService:IsAlive(plr)
			for _, slot in SLOTS do
				local def = Config.Spirits[plr:GetAttribute("Spirit" .. slot) or ""]
				if def and able then
					self:_step(plr, def, root, dt, slot)
				else
					self._state[slot][plr] = nil -- a downed player's spirit does nothing
				end
			end
		end
		self:_stepBurns(dt)
	end)
end

function SpiritService:OwlOnPlayerRemoving(plr: Player)
	for _, slot in SLOTS do
		self._state[slot][plr] = nil
	end
end

function SpiritService:_step(plr: Player, def, root: BasePart, dt: number, slot: string)
	local every = def.Every[plr:GetAttribute("SpiritTier" .. slot)] or def.Every.Basic
	local mine = self._state[slot][plr]
	if mine == nil then
		mine = { left = every }
		self._state[slot][plr] = mine
	end
	if mine.windup then
		mine.windup -= dt
		if def.Radius then
			-- Held on the spot; a row with Pull also swirls them in, as a Void Orb does.
			local pull = (def.Pull or 0) * dt
			self.EnemyService:Drag(mine.tx, mine.tz, def.Radius, pull, pull * 0.3, def.Hold, 0.2)
		end
		if mine.windup <= 0 then
			mine.windup = nil
			self:_strike(plr, def, mine, root)
		end
		return
	end
	mine.left -= dt
	if mine.left > 0 then
		return
	end
	local x, z = root.Position.X, root.Position.Z
	local way = Vector3.new(0, 0, -1)
	local at = root.Position -- where the move is drawn from
	if def.Gather then
		if not self.GemService:AnyWithin(x, z, def.Gather) then
			return -- ready, and waits for a gem
		end
	elseif def.Push or def.Strikes or def.Smoke or def.Hops or def.Drain or def.Ward then
		if not self.EnemyService:NearestSpot(x, z, def.Push or def.Smoke or def.Near or def.Range) then
			return -- ready, and waits for an enemy this near
		end
	elseif not def.Gold then -- a spirit that gives Gold waits for nothing
		local tx, tz
		if def.Ray then
			tx, tz = self.EnemyService:ToughestSpot(x, z, def.Range)
		else
			tx, tz = self.EnemyService:DensestSpot(x, z, def.Range, def.Radius or def.Width, SAMPLES)
		end
		if not tx then
			return -- ready, and waits for an enemy
		end
		local to = Vector3.new(tx - x, 0, tz - z)
		if to.Magnitude > 1e-3 then
			way = to.Unit
		end
		if def.Radius then
			mine.tx, mine.tz, at = tx, tz, Vector3.new(tx, at.Y, tz)
		end
	end
	mine.left, mine.windup = every, def.Windup
	mine.x, mine.z, mine.dx, mine.dz = x, z, way.X, way.Z
	plr:SetAttribute("SpiritMove" .. slot, CFrame.lookAlong(at, way))
	plr:SetAttribute("SpiritMoves" .. slot, (plr:GetAttribute("SpiritMoves" .. slot) or 0) + 1)
end

function SpiritService:_strike(plr: Player, def, mine, root: BasePart)
	if def.Gold then
		self.RewardService:Shower(plr, def.Gold, root.Position.X, root.Position.Z)
		return
	end
	if def.Gather then
		self.GemService:Vacuum(plr, root.Position.X, root.Position.Z, def.Gather)
		return
	end
	if def.Push then
		self.EnemyService:PushAway(root.Position.X, root.Position.Z, def.Push, def.PushBy)
		return
	end
	if def.Smoke then
		-- A drag that pulls nothing only slows.
		self.EnemyService:Drag(root.Position.X, root.Position.Z, def.Smoke, 0, 0, def.Slow, def.SlowSeconds)
		return
	end
	if def.Ward then
		self.PartyService:Shield(def.Ward)
		return
	end
	if def.Drain then
		local x, z = root.Position.X, root.Position.Z
		local tx, tz = self.EnemyService:NearestSpot(x, z, def.Range)
		if tx then
			self.PartyService:Heal(plr, def.Heal)
			self.WeaponService:Emit({ plr.UserId, x, z }, { tx, tz }, "SpiritDrain", nil)
		end
		return
	end
	local struck, deadXZ = self._struck, self._deadXZ
	local damage = def.DamageHp * self.EnemyService:ChaserHp() * self.LoadoutService:Mods(plr).damage
	if def.Burn then
		table.insert(self._burns, {
			plr = plr,
			x = mine.x,
			z = mine.z,
			dx = mine.dx,
			dz = mine.dz,
			def = def,
			damage = damage,
			ticks = math.floor(def.Burn / BURN_TICK),
			wait = 0,
		})
		return
	end
	local x, z = mine.x, mine.z
	local hits, kills
	local bolts = nil -- what else the clients draw it with: where lightning falls, or a slide's path
	if def.Hops then
		x, z = root.Position.X, root.Position.Z
		local seconds = def.FreezeSeconds * self.LoadoutService:Mods(plr).duration
		bolts = { seconds }
		hits, kills =
			self.EnemyService:HitFreezeHops(x, z, def.Range, def.Hops, def.Jump, seconds, damage, struck, deadXZ, bolts)
	elseif def.Strikes then
		x, z, bolts = root.Position.X, root.Position.Z, {}
		if self.EnemyService:NearestSpots(x, z, def.Range, def.Strikes, bolts) == 0 then
			return -- they are all gone
		end
		hits, kills = self.EnemyService:HitSpots(bolts, def.Splash, damage, struck, deadXZ)
	elseif def.Ray then
		x, z = root.Position.X, root.Position.Z
		hits, kills = self.EnemyService:HitToughest(x, z, def.Range, damage, struck, deadXZ)
	elseif def.Radius then
		x, z = mine.tx, mine.tz
		hits, kills = self.EnemyService:HitCircle(x, z, def.Radius, damage, def.PushBy, struck, deadXZ)
	else
		hits, kills =
			self.EnemyService:HitLane(x, z, mine.dx, mine.dz, def.Length, def.Width / 2, damage, 0, struck, deadXZ)
	end
	local id = if def.Ray then "SpiritRay" elseif def.Hops then "SpiritSlide" else "Spirit"
	self:_after(plr, x, z, hits, kills, id, bolts)
end

-- What follows a hit: a gem where each one died, and the hit sent to the clients.
function SpiritService:_after(plr: Player, x: number, z: number, hits: number, kills: number, id: string, extra)
	for k = 1, kills do
		self.GemService:Drop(self._deadXZ[2 * k - 1], self._deadXZ[2 * k])
	end
	if hits > 0 then
		self.WeaponService:Emit({ plr.UserId, x, z, table.unpack(self._struck, 1, 4 * hits) }, extra, id, nil)
	end
end

-- The lanes left burning hurt what stands in them. By the run clock, so a pause holds them.
function SpiritService:_stepBurns(dt: number)
	for i = #self._burns, 1, -1 do
		-- A pause can start inside this loop (gathered XP fills the bar), so it is checked for each lane.
		if not self.RunDirector:IsActive() then
			return
		end
		local burn = self._burns[i]
		burn.wait -= dt
		if burn.wait <= 0 then
			burn.wait += BURN_TICK
			burn.ticks -= 1
			local def = burn.def
			local hits, kills = self.EnemyService:HitLane(
				burn.x,
				burn.z,
				burn.dx,
				burn.dz,
				def.Length,
				def.Width / 2,
				burn.damage,
				0,
				self._struck,
				self._deadXZ
			)
			self:_after(burn.plr, burn.x, burn.z, hits, kills, "Spirit", nil)
			if burn.ticks <= 0 then
				table.remove(self._burns, i)
			end
		end
	end
end

return SpiritService
