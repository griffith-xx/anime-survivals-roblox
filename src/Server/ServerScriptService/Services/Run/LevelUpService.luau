local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local Evolution = require(ReplicatedStorage.Shared.Evolution)
local OfferRoll = require(ReplicatedStorage.Shared.OfferRoll)
local PartyRotation = require(ReplicatedStorage.Shared.PartyRotation)

local RateLimiter = Owl.Util.RateLimiter
local TypeChecker = Owl.Util.TypeChecker

local function pick(n: number): number
	return math.random(n)
end

-- Level-up: the whole game pauses on the server and every character stands still (owner, 2026-12-12; before, only the
-- chooser did), one living player (rotating) picks 1 of 3 offers, and after ChooseSeconds the server picks one at random (GAME_DESIGN.md,
-- Co-op: shared XP). A player with Auto level-up on (Settings) is never asked: the server picks one of the offers at
-- random for them at once, with no pause and no screen (owner, 2026-12-11).
local LevelUpService = Owl.CreateService({
	Name = "LevelUpService",
	Dependencies = { "RunDirectorService", "PartyService", "LoadoutService", "PlayerDataService" },
	Middleware = {
		Inbound = {
			RateLimiter.perPlayer(5, 1, "LevelUpService"),
			-- Optional: this also guards the empty request a client sends to read the Choosing property.
			TypeChecker.args("number?"),
		},
	},
	Client = {
		Offered = Owl.CreateSignal(), -- (offers: { { kind, id, level } }, seconds: number), to the chooser only
		Choosing = Owl.CreateProperty(0), -- UserId of the player choosing, 0 when nobody is
	},
})

function LevelUpService:OwlInit()
	self.RunDirector = Owl.GetService("RunDirectorService")
	self.PartyService = Owl.GetService("PartyService")
	self.LoadoutService = Owl.GetService("LoadoutService")
	self.PlayerDataService = Owl.GetService("PlayerDataService")
	self._pending = 0 -- level-ups still to resolve, including the open one
	self._cursor = 0 -- roster index of the last chooser
	self._current = nil -- { plr, offers, deadline } while a choice is open
	self._auto = {} -- Player -> true while their Auto level-up switch is on
	self._itemPool = {}
	for id in Config.Items do
		table.insert(self._itemPool, id)
	end
	table.sort(self._itemPool)
end

function LevelUpService:OwlStart()
	Owl.Util.Scheduler:Every(0.25, function()
		local c = self._current
		if c and self:_runOver() then
			return
		end
		if c and os.clock() >= c.deadline then
			self:_resolve(math.random(#c.offers))
		end
	end, { BudgetCost = 0.1 })
end

-- Called by XpService with the number of levels just gained.
function LevelUpService:Queue(count: number)
	if not self.RunDirector:IsRunning() then
		return
	end
	self._pending += count
	if self._current == nil then
		self:_begin(nil)
	end
end

-- The run ended while a choice was open (a wipe during the pause): drop it so nothing is granted.
function LevelUpService:_runOver(): boolean
	if self.RunDirector:IsRunning() then
		return false
	end
	self._current = nil
	self._pending = 0
	self.Client.Choosing:Set(0)
	return true
end

-- Opens the next level-up, or nothing when none is pending. `exclude` is a player who is leaving.
function LevelUpService:_begin(exclude: Player?)
	while self._pending > 0 and self._current == nil do
		if not self.RunDirector:IsRunning() then
			break
		end
		local roster = self.PartyService:Roster()
		local alive = {}
		for i, plr in roster do
			-- A member whose data has not loaded has no loadout and nothing to choose: the turn goes to the next one.
			alive[i] = plr ~= exclude and self.PartyService:IsAlive(plr) and self.LoadoutService:Get(plr) ~= nil
		end
		local index = PartyRotation.next(self._cursor, alive, #roster)
		if index == nil then
			break -- nobody can choose: the level-ups are dropped, the pause ends below
		end
		self._cursor = index
		local plr = roster[index]
		local loadout = self.LoadoutService:Get(plr)
		local kind, offers = nil, {}
		if loadout then
			-- Weapons an evolution used up are not offered again, also when the player started with the evolved one.
			local gone = {}
			for _, id in Evolution.usedUp(loadout, Config.Evolutions) do
				gone[id] = true
			end
			local weaponPool = {}
			for _, id in self.PlayerDataService:UnlockedWeapons(plr) do
				if not gone[id] then
					table.insert(weaponPool, id)
				end
			end
			kind, offers = OfferRoll.round(
				loadout,
				weaponPool,
				self._itemPool,
				Config.Loadout.WeaponSlots,
				Config.maxLevel,
				Config.LevelUp.Offers,
				pick
			)
		end
		if kind == nil then
			self._pending -= 1 -- nothing to offer this player: skip the level-up without a pause
		elseif self._auto[plr] then
			local offer = offers[math.random(#offers)]
			self.LoadoutService:Grant(plr, offer.kind, offer.id)
			self._pending -= 1
		else
			local seconds = Config.LevelUp.ChooseSeconds
			self._current = { plr = plr, offers = offers, deadline = os.clock() + seconds }
			self.RunDirector:Pause()
			self.Client.Choosing:Set(plr.UserId)
			self.Client.Offered:Fire(plr, offers, seconds)
			return
		end
	end
	self._pending = 0
	self.Client.Choosing:Set(0)
	self.RunDirector:Resume()
end

function LevelUpService:_resolve(index: number)
	local c = self._current
	self._current = nil
	local offer = c.offers[index]
	self.LoadoutService:Grant(c.plr, offer.kind, offer.id)
	self._pending -= 1
	self:_begin(nil) -- opens the next one, or sets Choosing to 0 and resumes
end

-- Intent only: the index of the offer. Only the chooser may call it, and only while a choice is open.
function LevelUpService.Client:Choose(plr: Player, index: number?): boolean
	local c = self._current
	if index == nil or c == nil or c.plr ~= plr or self:_runOver() then
		return false
	end
	if index ~= index or index % 1 ~= 0 or index < 1 or index > #c.offers then
		return false
	end
	self:_resolve(index)
	return true
end

-- Intent only: whether the caller wants level-ups picked for them. A number, not a boolean, because the TypeChecker of
-- this service takes "number?" for every remote (MISTAKE.md 9): 1 is on. Turning it on while their own choice is open
-- picks for them now.
function LevelUpService.Client:SetAuto(plr: Player, flag: number?): boolean
	local on = flag == 1
	self._auto[plr] = if on then true else nil
	local c = self._current
	if on and c and c.plr == plr and not self:_runOver() then
		self:_resolve(math.random(#c.offers))
	end
	return on
end

-- The chooser left: the choice moves to the next living player (proposal in GAME_DESIGN.md).
function LevelUpService:OwlOnPlayerRemoving(plr: Player)
	self._auto[plr] = nil
	local c = self._current
	if c and c.plr == plr then
		self._current = nil
		self:_begin(plr)
	end
end

return LevelUpService
