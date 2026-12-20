local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local Evolution = require(ReplicatedStorage.Shared.Evolution)
local Loadout = require(ReplicatedStorage.Shared.Loadout)

local RateLimiter = Owl.Util.RateLimiter

-- A killed boss drops a chest. The first living player to walk into it gets upgrades of things they
-- already hold. While the screen is open only they stop (with one player alive, the whole run pauses).
local ChestService = Owl.CreateService({
	Name = "ChestService",
	Dependencies = { "RunDirectorService", "EnemyService", "PartyService", "LoadoutService", "PlayerDataService" },
	Middleware = {
		Inbound = { RateLimiter.perPlayer(5, 1, "ChestService") },
	},
	Client = {
		Chests = Owl.CreateProperty({}), -- flat array: id, x, z, ...
		-- (userId, chestId, { { kind, id, level } }, seconds, evolved); the list is empty when nothing was upgraded, and evolved is the id of the
		-- weapon an evolution made (Config.Evolutions), or nil
		Opened = Owl.CreateSignal(),
		Closed = Owl.CreateSignal(),
	},
})

function ChestService:OwlInit()
	self.RunDirector = Owl.GetService("RunDirectorService")
	self.EnemyService = Owl.GetService("EnemyService")
	self.PartyService = Owl.GetService("PartyService")
	self.LoadoutService = Owl.GetService("LoadoutService")
	self.PlayerDataService = Owl.GetService("PlayerDataService")
	self._chests = {} -- { id, x, z }
	self._nextId = 1
	self._open = nil -- { plr, chest, deadline, party } while a chest is being shown
end

function ChestService:OwlStart()
	Owl.Util.Scheduler:Every(1 / Config.Net.TickRate, function()
		self:_tick()
	end, { BudgetCost = 0.2 })
end

function ChestService:_send()
	local flat = {}
	for _, c in self._chests do
		table.insert(flat, c.id)
		table.insert(flat, c.x)
		table.insert(flat, c.z)
	end
	self.Client.Chests:Set(flat)
end

function ChestService:_tick()
	local deaths = self.EnemyService:TakeBossDeaths()
	for k = 1, #deaths, 2 do
		table.insert(self._chests, { id = self._nextId, x = deaths[k], z = deaths[k + 1] })
		self._nextId += 1
	end
	if #deaths > 0 then
		self:_send()
	end

	if not self.RunDirector:IsRunning() then
		self._open = nil -- EndRun already resumed; clients hide the screen from the run state
		return
	end
	if self._open then
		if os.clock() >= self._open.deadline then
			self:_close()
		end
		return
	end
	if not self.RunDirector:IsActive() then
		return
	end
	-- A party level-up choice does not pause the run, so it and a chest screen would overlap: the chest stays on the
	-- ground and opens once the choice is done.
	if self.PartyService:AnyHeld() then
		return
	end
	for _, chest in self._chests do
		for _, plr in self.PartyService:Roster() do
			local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
			if root and self.PartyService:IsAlive(plr) then
				local dx, dz = root.Position.X - chest.x, root.Position.Z - chest.z
				if dx * dx + dz * dz <= Config.Chest.OpenRadius ^ 2 then
					self:_openChest(chest, plr)
					return -- one at a time
				end
			end
		end
	end
end

function ChestService:_openChest(chest, plr: Player)
	self.PlayerDataService:AddStat(plr, "chests", 1) -- counts towards unlocking Clover (Shared/ItemUnlocks)
	local upgrades = {}
	local evolved = nil
	local loadout = self.LoadoutService:Get(plr)
	if loadout then
		local luck = self.LoadoutService:Mods(plr).luck - 1 -- the opener's own
		local count = Loadout.luckyCount(Config.Chest.Odds, luck, math.random)
		-- A recipe that is ready takes one of the rolled results (owner's decision, 2026-12-10); the rest are upgrades.
		local recipe = Evolution.ready(loadout, Config.Evolutions, Config.maxLevel)
		if recipe and self.LoadoutService:Evolve(plr, recipe) then
			evolved = recipe.To
			count -= 1
		end
		for _, choice in Loadout.chestRoll(loadout, Config.maxLevel, count, math.random) do
			if self.LoadoutService:Grant(plr, choice.kind, choice.id) then
				local level = Loadout.levelOf(loadout, choice.kind, choice.id)
				table.insert(upgrades, { kind = choice.kind, id = choice.id, level = level })
			end
		end
	end

	local seconds = Config.Chest.Seconds
	-- With 2 or more players alive only the opener stops, the others play on and do not see the screen (owner,
	-- 2026-12-20); with one alive the whole run pauses as before.
	local party = self.PartyService:Living() > 1
	self._open = { plr = plr, chest = chest, deadline = os.clock() + seconds, party = party }
	if party then
		self.PartyService:Hold(plr, "Opening chest...")
	else
		self.RunDirector:Pause()
	end
	self.Client.Opened:FireAll(plr.UserId, chest.id, upgrades, seconds, evolved, party)
end

-- A chest on the ground at x, z without a boss kill (the dev command /chest, DevService).
function ChestService:Spawn(x: number, z: number)
	table.insert(self._chests, { id = self._nextId, x = x, z = z })
	self._nextId += 1
	self:_send()
end

-- The chest stays on the ground until here, so clients can play its lid.
function ChestService:_close()
	table.remove(self._chests, table.find(self._chests, self._open.chest))
	self:_send()
	local open = self._open
	self._open = nil
	if open.party then
		self.PartyService:Release(open.plr)
	else
		self.RunDirector:Resume()
	end
	self.Client.Closed:FireAll()
end

-- Intent only. Only the player who opened the chest may skip its screen.
function ChestService.Client:Skip(plr: Player): boolean
	local open = self._open
	if open == nil or open.plr ~= plr or not self.RunDirector:IsRunning() then
		return false
	end
	self:_close()
	return true
end

function ChestService:OwlOnPlayerRemoving(plr: Player)
	local open = self._open
	if open and open.plr == plr then
		self:_close()
	end
end

return ChestService
