local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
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
end

function WeaponService:OwlStart()
	Owl.Util.Scheduler:Every(1 / Config.Net.TickRate, function()
		self:_tick()
	end, { BudgetCost = 0.5 })
end

function WeaponService:OwlOnPlayerRemoving(plr: Player)
	self._next[plr] = nil
end

function WeaponService:_tick()
	if not self.RunDirector:IsActive() then
		return
	end
	local now = os.clock()
	for _, plr in Players:GetPlayers() do
		local char = plr.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local loadout = self.LoadoutService:Get(plr)
		if root and loadout and self.PartyService:IsAlive(plr) then
			local mods = self.LoadoutService:Mods(plr)
			local next = self._next[plr]
			if next == nil then
				next = {}
				self._next[plr] = next
			end
			for _, held in loadout.weapons do
				if now >= (next[held.id] or 0) then
					self:_fire(plr.UserId, root.CFrame, held, mods, next, now)
				end
			end
		end
	end
end

-- A later round of a circle weapon, from where its player stands now. The client draws nothing new for it (the
-- last argument), but still shows the hit numbers and flashes.
function WeaponService:_again(userId: number, stats, id: string)
	local plr = Players:GetPlayerByUserId(userId)
	local root = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if not (root and self.RunDirector:IsActive() and self.PartyService:IsAlive(plr)) then
		return
	end
	local struck, deadXZ = self._struck, self._deadXZ
	local px, pz = root.Position.X, root.Position.Z
	local hits, kills =
		self.EnemyService:HitCircle(px, pz, stats.Radius, stats.Damage, stats.Knockback or 0, struck, deadXZ)
	for k = 1, kills do
		self.GemService:Drop(deadXZ[2 * k - 1], deadXZ[2 * k])
	end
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
	for k = 1, kills do
		self.GemService:Drop(deadXZ[2 * k - 1], deadXZ[2 * k])
	end
	self.Client.Fired:FireAll({ userId, px, pz, table.unpack(struck, 1, 4 * hits) }, nil, id, stats.Radius)
end

function WeaponService:_fire(userId: number, cf: CFrame, held, mods, next, now: number)
	local def = Config.Weapons[held.id]
	local stats = Loadout.weaponStats(def, held.level, mods)
	if def.Charge then
		-- It fires on every cooldown, whether or not anything is near.
		self:_charge(userId, stats, held.id, def.Charge)
		next[held.id] = now + stats.Cooldown
		return
	end
	local struck, deadXZ = self._struck, self._deadXZ
	local px, pz = cf.Position.X, cf.Position.Z
	local hits, kills, swing
	if stats.Arc then
		local angle
		hits, kills, angle = self.EnemyService:HitArc(px, pz, stats.Range, stats.Arc, stats.Damage, struck, deadXZ)
		swing = { angle, stats.Range, stats.Arc }
	elseif stats.Radius then
		hits, kills =
			self.EnemyService:HitCircle(px, pz, stats.Radius, stats.Damage, stats.Knockback or 0, struck, deadXZ)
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
			-- A weapon with Aim turns to the nearest enemy ahead of the way the player faces, never to one behind.
			if def.Aim then
				local ax, az = self.EnemyService:AimAhead(px, pz, stats.Range, lx, lz, def.Aim)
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
		else
			hits, kills = 0, 0
		end
	else
		local targets
		hits, kills, targets = self.EnemyService:HitNearest(
			px,
			pz,
			stats.Range,
			stats.Targets,
			stats.Damage,
			struck,
			deadXZ,
			if stats.Splash and stats.Splash > 0 then stats.Splash else nil, -- 0 hurts only the targets
			def.Random
		)
		-- A random weapon's client draws one strike for each of its own targets; the rest of what was hit is splash.
		swing = if def.Random then { targets } else nil
	end
	for k = 1, kills do
		self.GemService:Drop(deadXZ[2 * k - 1], deadXZ[2 * k])
	end
	-- A lane weapon (Red) fires whether or not anything stands in it, like the Knife of Vampire Survivors; with HitOnly
	-- (Lance) it fires only when it hits something, like the Katana.
	if hits > 0 or (stats.Width and swing and not def.HitOnly) then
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
