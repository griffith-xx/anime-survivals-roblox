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
	self._lastTick = os.clock()
end

function PartyService:OwlStart()
	Owl.Util.Scheduler:Every(1 / Config.Net.TickRate, function()
		self:_tick()
	end, { BudgetCost = 0.5 })
end

function PartyService:OwlOnCharacterAdded(plr: Player, char: Model)
	self._hp[plr] = Config.Player.MaxHp
	self._alive[plr] = true
	self._shown[plr] = Config.Player.MaxHp
	self.Client.Hp:SetFor(plr, Config.Player.MaxHp)
	-- Space is reserved for Confirm; movement is the only run input.
	local humanoid = char:WaitForChild("Humanoid")
	humanoid.UseJumpPower = true
	humanoid.JumpPower = 0
end

function PartyService:OwlOnPlayerRemoving(plr: Player)
	self._hp[plr], self._alive[plr], self._shown[plr] = nil, nil, nil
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
	if not self.RunDirector:IsRunning() then
		return
	end
	local now = os.clock()
	local dt = math.min(now - self._lastTick, MAX_DT)
	self._lastTick = now

	for plr in self._alive do
		local char = plr.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if self._alive[plr] and root then
			local pos = root.Position
			local touching = self.EnemyService:CountNear(pos.X, pos.Z, Config.Player.ContactRadius)
			local hp = math.max(0, self._hp[plr] - touching * Config.Enemy.ContactDps * dt)
			self._hp[plr] = hp
			local shown = math.ceil(hp)
			if shown ~= self._shown[plr] then
				self._shown[plr] = shown
				self.Client.Hp:SetFor(plr, shown)
			end
			if hp <= 0 then
				self._alive[plr] = false
				local humanoid = char:FindFirstChildOfClass("Humanoid")
				if humanoid then
					humanoid.WalkSpeed = 0 -- the coffin and revive come in M6
				end
			end
		end
	end
	self:_checkWipe()
end

return PartyService
