local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local GemField = require(ReplicatedStorage.Shared.GemField)

-- XP gems. They never move, so clients hear about them through two reliable signals instead of a
-- snapshot stream.
local GemService = Owl.CreateService({
	Name = "GemService",
	Dependencies = { "RunDirectorService", "PartyService", "XpService", "LoadoutService", "PlayerDataService" },
	Client = {
		Added = Owl.CreateSignal(), -- flat array: id, x, z, xp, id, x, z, xp, ...
		Changed = Owl.CreateSignal(), -- flat array: id, xp of each consolidated gem that changed colour
		Collected = Owl.CreateSignal(), -- flat array: id, collector's userId, id, userId, ...
	},
})

function GemService:OwlInit()
	self.RunDirector = Owl.GetService("RunDirectorService")
	self.PartyService = Owl.GetService("PartyService")
	self.XpService = Owl.GetService("XpService")
	self.LoadoutService = Owl.GetService("LoadoutService")
	self.PlayerDataService = Owl.GetService("PlayerDataService")
	self._picked = {} -- Player -> gems collected and not yet added to their saved Stats
	self._field = GemField.new(Config.Gem.Capacity + 1) -- one more place for the consolidated gem
	self._red = nil -- id of the consolidated gem, while it lies on the ground
	self._added = {}
	self._changed = {}
	self._collected = {}
	self._collectedTotal = 0
	self._lastPrint = os.clock()
end

-- Gems a player collected count towards unlocking Insight (Shared/ItemUnlocks). They are added to the saved count every
-- few seconds and when the run pays out, not on every pickup. A player whose data has not loaded is tried again later.
function GemService:_flush(plr: Player)
	local n = self._picked[plr]
	if n and n > 0 and self.PlayerDataService:AddStat(plr, "gems", n) then
		self._picked[plr] = 0
	end
end

function GemService:OwlStart()
	Owl.Util.Scheduler:Every(1 / Config.Net.TickRate, function()
		self:_tick()
	end, { BudgetCost = 0.5 })
	Owl.Util.Scheduler:Every(10, function()
		for _, plr in Players:GetPlayers() do
			self:_flush(plr)
		end
	end)
	self.RunDirector:OnPayout(function(plr: Player)
		self:_flush(plr)
	end)
end

function GemService:OwlOnPlayerRemoving(plr: Player)
	self:_flush(plr)
	self._picked[plr] = nil
end

-- Up to Config.Gem.Capacity gems lie around; past it the xp grows one consolidated gem (GemField.drop), which
-- changes colour with its xp (Config.Gem.Tiers).
function GemService:Drop(x: number, z: number)
	local xp = Config.Gem.Xp
	local what, id, total = GemField.drop(self._field, x, z, xp, Config.Gem.Capacity, self._red)
	if what == "lost" or id == nil then
		self.XpService:Add(xp) -- field full: the XP must not be lost
		return
	end
	if what == "merged" then
		local tiers = Config.Gem.Tiers
		if GemField.tier(tiers, total) ~= GemField.tier(tiers, total - xp) then
			local changed = self._changed
			changed[#changed + 1], changed[#changed + 2] = id, total
		end
		return
	end
	if what == "red" then
		self._red = id
	end
	local added = self._added
	added[#added + 1], added[#added + 2], added[#added + 3], added[#added + 4] = id, x, z, total
end

-- The player takes every gem within `radius` of (x, z); returns the XP it is worth to them. The XP bar is the party's,
-- but Insight raises only what its holder collects.
function GemService:_collect(plr: Player, x: number, z: number, radius: number): number
	local collected = self._collected
	local function onCollect(id: number)
		if id == self._red then
			self._red = nil
		end
		collected[#collected + 1], collected[#collected + 2] = id, plr.UserId
		self._picked[plr] = (self._picked[plr] or 0) + 1
	end
	return GemField.collect(self._field, x, z, radius, onCollect) * self.LoadoutService:Mods(plr).xp
end

-- Whether a gem lies within `radius` of (x, z).
function GemService:AnyWithin(x: number, z: number, radius: number): boolean
	local field = self._field
	for i = 1, field.count do
		if (field.xs[i] - x) ^ 2 + (field.zs[i] - z) ^ 2 <= radius * radius then
			return true
		end
	end
	return false
end

-- Every gem on the ground flies to this player (the Vortex pickup), or with a spot and a radius only the gems that near
-- it (a companion spirit). The next tick tells the clients.
function GemService:Vacuum(plr: Player, x: number?, z: number?, radius: number?)
	local xp = self:_collect(plr, x or 0, z or 0, radius or math.huge)
	if xp > 0 then
		self.XpService:Add(xp)
	end
end

function GemService:_tick()
	if not self.RunDirector:IsActive() then
		return
	end
	local xp = 0
	for _, plr in Players:GetPlayers() do
		local char = plr.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and self.PartyService:IsAlive(plr) then
			local radius = Config.Gem.PickupRadius * self.LoadoutService:Mods(plr).pickup
			xp += self:_collect(plr, root.Position.X, root.Position.Z, radius)
		end
	end
	local collected = self._collected
	if xp > 0 then
		self.XpService:Add(xp)
	end

	if #self._added > 0 then
		self.Client.Added:FireAll(self._added)
		self._added = {}
	end
	if #self._changed > 0 then
		self.Client.Changed:FireAll(self._changed)
		self._changed = {}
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
