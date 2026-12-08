local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local GemField = require(ReplicatedStorage.Shared.GemField)

-- XP gems. They never move, so clients hear about them through two reliable signals instead of a
-- snapshot stream.
local GemService = Owl.CreateService({
	Name = "GemService",
	Dependencies = { "RunDirectorService", "PartyService", "XpService", "LoadoutService" },
	Client = {
		Added = Owl.CreateSignal(), -- flat array: id, x, z, id, x, z, ...
		Collected = Owl.CreateSignal(), -- flat array: id, collector's userId, id, userId, ...
	},
})

function GemService:OwlInit()
	self.RunDirector = Owl.GetService("RunDirectorService")
	self.PartyService = Owl.GetService("PartyService")
	self.XpService = Owl.GetService("XpService")
	self.LoadoutService = Owl.GetService("LoadoutService")
	self._field = GemField.new(Config.Gem.Capacity)
	self._added = {}
	self._collected = {}
	self._collectedTotal = 0
	self._lastPrint = os.clock()
end

function GemService:OwlStart()
	Owl.Util.Scheduler:Every(1 / Config.Net.TickRate, function()
		self:_tick()
	end, { BudgetCost = 0.5 })
end

function GemService:Drop(x: number, z: number)
	local id = GemField.add(self._field, x, z, Config.Gem.Xp)
	if id == nil then
		self.XpService:Add(Config.Gem.Xp) -- field full: the XP must not be lost
		return
	end
	local added = self._added
	added[#added + 1], added[#added + 2], added[#added + 3] = id, x, z
end

function GemService:_tick()
	if not self.RunDirector:IsActive() then
		return
	end
	local collected = self._collected
	local xp = 0
	for _, plr in Players:GetPlayers() do
		local function onCollect(id: number)
			collected[#collected + 1], collected[#collected + 2] = id, plr.UserId
		end
		local char = plr.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and self.PartyService:IsAlive(plr) then
			local radius = Config.Gem.PickupRadius * self.LoadoutService:Mods(plr).pickup
			xp += GemField.collect(self._field, root.Position.X, root.Position.Z, radius, onCollect)
		end
	end
	if xp > 0 then
		self.XpService:Add(xp)
	end

	if #self._added > 0 then
		self.Client.Added:FireAll(self._added)
		self._added = {}
	end
	if #collected > 0 then
		self._collectedTotal += #collected / 2
		self.Client.Collected:FireAll(collected)
		self._collected = {}
	end

	local now = os.clock()
	if now - self._lastPrint >= 5 then
		self._lastPrint = now
		print(string.format("[GemService] gems=%d collected=%d", self._field.count, self._collectedTotal))
	end
end

return GemService
