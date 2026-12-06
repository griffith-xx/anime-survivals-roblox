local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)

-- Every living player fires the Bolt by itself. The client only draws the result; it sends nothing.
local WeaponService = Owl.CreateService({
	Name = "WeaponService",
	Dependencies = { "RunDirectorService", "EnemyService", "PartyService", "GemService" },
	Client = {
		Fired = Owl.CreateSignal(), -- flat array: px, pz, then x, z of each target hit
	},
})

function WeaponService:OwlInit()
	self.RunDirector = Owl.GetService("RunDirectorService")
	self.EnemyService = Owl.GetService("EnemyService")
	self.PartyService = Owl.GetService("PartyService")
	self.GemService = Owl.GetService("GemService")
	self._next = {} -- Player -> os.clock() time the weapon may fire again
	self._hitXZ = {}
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
	if not self.RunDirector:IsRunning() then
		return
	end
	local bolt = Config.Weapon.Bolt
	local now = os.clock()
	for _, plr in Players:GetPlayers() do
		local char = plr.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and self.PartyService:IsAlive(plr) and now >= (self._next[plr] or 0) then
			local px, pz = root.Position.X, root.Position.Z
			local hitXZ, deadXZ = self._hitXZ, self._deadXZ
			local hits, kills =
				self.EnemyService:HitNearest(px, pz, bolt.Range, bolt.Targets, bolt.Damage, hitXZ, deadXZ)
			for k = 1, kills do
				self.GemService:Drop(deadXZ[2 * k - 1], deadXZ[2 * k])
			end
			if hits > 0 then
				self.Client.Fired:FireAll({ px, pz, table.unpack(hitXZ, 1, 2 * hits) })
				-- shortcut: the cooldown is counted from this tick, so the real rate is rounded up to a whole tick.
				self._next[plr] = now + bolt.Cooldown
			end
		end
	end
end

return WeaponService
