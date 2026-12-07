local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)

local MAX_DT = 0.25

-- Roster, HP and contact damage for every player in the run. A solo run is a party of 1.
local PartyService = Owl.CreateService({
	Name = "PartyService",
	Dependencies = { "EnemyService", "RunDirectorService" },
	Client = {
		Hp = Owl.CreateProperty(0),
	},
})

function PartyService:OwlInit()
	self.EnemyService = Owl.GetService("EnemyService")
	self.RunDirector = Owl.GetService("RunDirectorService")
	self._hp = {} -- Player -> exact HP
	self._alive = {} -- Player -> boolean
	self._shown = {} -- Player -> last whole HP sent to the client
	self._order = {} -- Players in join order, for the level-up rotation
	self._lastTick = os.clock()
end

function PartyService:OwlStart()
	Owl.Util.Scheduler:Every(1 / Config.Net.TickRate, function()
		self:_tick()
	end, { BudgetCost = 0.5 })
end

function PartyService:OwlOnCharacterAdded(plr: Player, char: Model)
	-- HP is per run, not per character: a respawn (Reset, falling off the map) must not heal or revive.
	if self._hp[plr] == nil then
		self._hp[plr] = Config.Player.MaxHp
		self._alive[plr] = true
		self._shown[plr] = Config.Player.MaxHp
		table.insert(self._order, plr)
		self.Client.Hp:SetFor(plr, Config.Player.MaxHp)
	end
	local humanoid = char:WaitForChild("Humanoid")
	-- Space is reserved for Confirm; movement is the only run input.
	humanoid.UseJumpPower = true
	humanoid.JumpPower = 0
	if not self._alive[plr] then
		humanoid.WalkSpeed = 0
	end
	humanoid.Died:Connect(function()
		self:_kill(plr)
	end)
end

-- Players in the order they joined. The list is shared: do not change it.
function PartyService:Roster(): { Player }
	return self._order
end

function PartyService:IsAlive(plr: Player): boolean
	return self._alive[plr] == true
end

function PartyService:_kill(plr: Player)
	if not self._alive[plr] then
		return
	end
	self._hp[plr] = 0
	self._alive[plr] = false
	self._shown[plr] = 0
	self.Client.Hp:SetFor(plr, 0)
	local humanoid = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = 0 -- the coffin and revive come in M6
	end
	self:_checkWipe()
end

function PartyService:OwlOnPlayerRemoving(plr: Player)
	self._hp[plr], self._alive[plr], self._shown[plr] = nil, nil, nil
	local at = table.find(self._order, plr)
	if at then
		table.remove(self._order, at)
	end
	self:_checkWipe()
end

-- The run ends when at least one player is tracked and none is alive.
function PartyService:_checkWipe()
	local tracked = false
	for _, alive in self._alive do
		tracked = true
		if alive then
			return
		end
	end
	if tracked then
		self.RunDirector:EndRun("wiped")
	end
end

function PartyService:_tick()
	local now = os.clock()
	local dt = math.min(now - self._lastTick, MAX_DT)
	self._lastTick = now -- updated while paused too, so a pause never becomes one huge dt
	if not self.RunDirector:IsActive() then
		return
	end

	for plr in self._alive do
		local char = plr.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if self._alive[plr] and root then
			local pos = root.Position
			local dps = self.EnemyService:ContactDamage(pos.X, pos.Z, Config.Player.ContactRadius)
			local hits = self.EnemyService:TakeBulletHits(pos.X, pos.Z)
			local hp = math.max(0, self._hp[plr] - dps * dt - hits)
			self._hp[plr] = hp
			local shown = math.ceil(hp)
			if shown ~= self._shown[plr] then
				self._shown[plr] = shown
				self.Client.Hp:SetFor(plr, shown)
			end
			if hp <= 0 then
				self:_kill(plr)
			end
		end
	end
	self:_checkWipe()
end

return PartyService
