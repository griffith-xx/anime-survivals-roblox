local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)

local SAMPLES = 12 -- enemies tried to find the thickest crowd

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
	self._state = {} -- player -> { left = seconds to the next move, windup = seconds to the strike, x, z, dx, dz }
	self._struck = {}
	self._deadXZ = {}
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
			local def = Config.Spirits[plr:GetAttribute("Spirit") or ""]
			local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
			if def and root and self.LoadoutService:Get(plr) and self.PartyService:IsAlive(plr) then
				self:_step(plr, def, root, dt)
			else
				self._state[plr] = nil -- a downed player's spirit does nothing
			end
		end
	end)
end

function SpiritService:OwlOnPlayerRemoving(plr: Player)
	self._state[plr] = nil
end

function SpiritService:_step(plr: Player, def, root: BasePart, dt: number)
	local every = def.Every[plr:GetAttribute("SpiritTier")] or def.Every.Basic
	local mine = self._state[plr]
	if mine == nil then
		mine = { left = every }
		self._state[plr] = mine
	end
	if mine.windup then
		mine.windup -= dt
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
	if def.Gather then
		if not self.GemService:AnyWithin(x, z, def.Gather) then
			return -- ready, and waits for a gem
		end
	elseif def.Push then
		if not self.EnemyService:NearestSpot(x, z, def.Push) then
			return -- ready, and waits to be crowded
		end
	else
		local tx, tz = self.EnemyService:DensestSpot(x, z, def.Range, def.Width, SAMPLES)
		if not tx then
			return -- ready, and waits for an enemy
		end
		local to = Vector3.new(tx - x, 0, tz - z)
		if to.Magnitude > 1e-3 then
			way = to.Unit
		end
	end
	mine.left, mine.windup = every, def.Windup
	mine.x, mine.z, mine.dx, mine.dz = x, z, way.X, way.Z
	plr:SetAttribute("SpiritMove", CFrame.lookAlong(root.Position, way))
	plr:SetAttribute("SpiritMoves", (plr:GetAttribute("SpiritMoves") or 0) + 1)
end

function SpiritService:_strike(plr: Player, def, mine, root: BasePart)
	if def.Gather then
		self.GemService:Vacuum(plr, root.Position.X, root.Position.Z, def.Gather)
		return
	end
	if def.Push then
		self.EnemyService:PushAway(root.Position.X, root.Position.Z, def.Push, def.PushBy)
		return
	end
	local struck, deadXZ = self._struck, self._deadXZ
	local damage = def.DamageHp * self.EnemyService:ChaserHp() * self.LoadoutService:Mods(plr).damage
	local hits, kills = self.EnemyService:HitLane(
		mine.x,
		mine.z,
		mine.dx,
		mine.dz,
		def.Length,
		def.Width / 2,
		damage,
		0,
		struck,
		deadXZ
	)
	for k = 1, kills do
		self.GemService:Drop(deadXZ[2 * k - 1], deadXZ[2 * k])
	end
	if hits > 0 then
		self.WeaponService:Emit({ plr.UserId, mine.x, mine.z, table.unpack(struck, 1, 4 * hits) }, nil, "Spirit", nil)
	end
end

return SpiritService
