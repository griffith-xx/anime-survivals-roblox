local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local MapUnlock = require(ReplicatedStorage.Shared.MapUnlock)
local RunStart = require(ReplicatedStorage.Shared.RunStart)

local RateLimiter = Owl.Util.RateLimiter

local MAX_DT = 0.25

-- UserIds teleported here together. Module level: player hooks run before OwlInit (MISTAKE.md 3).
local expected: { number } = {}
-- Called for a player whose run is over, to save what it earned them (RewardService).
local payoutHooks: { (Player) -> () } = {}

local RunDirectorService = Owl.CreateService({
	Name = "RunDirectorService",
	Dependencies = { "LoadoutService", "PlayerDataService", "TrackingService" },
	Middleware = {
		-- Leave takes no argument, so there is nothing to type-check (MISTAKE.md 9: a schema must also accept the empty call).
		Inbound = { RateLimiter.perPlayer(8, 10, "RunDirectorService") },
	},
	Client = {
		State = Owl.CreateProperty("Waiting"), -- "Waiting", "Running", "Ended" or "Won"
		Paused = Owl.CreateProperty(false), -- clients freeze what they move themselves
		Seconds = Owl.CreateProperty(0), -- whole seconds of the run clock, for the timer at the top of the screen
	},
})

function RunDirectorService:OwlInit()
	self.LoadoutService = Owl.GetService("LoadoutService")
	self.PlayerDataService = Owl.GetService("PlayerDataService")
	self.TrackingService = Owl.GetService("TrackingService")
	self._inRun = {} -- players whose run is open, for TrackingService
	self._party = 0 -- how many began the run
	self._solo = false -- the run began with one player: only then does surviving unlock a map (owner, 2026-12-11)
	self._granted = {} -- map id -> true, once its unlock has been tried
	self._running = true
	self._started = false
	self._firstArrival = nil
	self._paused = false
	self._elapsed = 0
	self._skipped = 0 -- seconds StudioStartAt jumped over, which pay no Gold
	self._shownSeconds = 0 -- what the Seconds property holds
	self._survived = false -- the end mark was reached
	self._lastTick = os.clock()
end

local function anyCharacter(): boolean
	for _, plr in Players:GetPlayers() do
		if plr.Character then
			return true
		end
	end
	return false
end

function RunDirectorService:OwlOnPlayerAdded(plr: Player)
	local members = plr:GetJoinData().Members
	if members and #expected == 0 then
		expected = members
	end
end

-- A character made during a pause (Reset, a revive) stands still like the others. _paused is nil before OwlInit: not paused.
function RunDirectorService:OwlOnCharacterAdded(_plr: Player, char: Model)
	local root = char:WaitForChild("HumanoidRootPart", 5)
	if root and self._paused then
		root.Anchored = true
	end
end

-- Holds the run until the party has arrived: nothing spawns, fires or hurts before that. A player has arrived once
-- the character is here and the data has loaded, so the first seconds never use the wrong crest.
function RunDirectorService:_tryStart(now: number)
	local arrived = {}
	for _, plr in Players:GetPlayers() do
		if plr.Character and self.LoadoutService:Get(plr) then
			table.insert(arrived, plr.UserId)
		end
	end
	if #arrived == 0 then
		return
	end
	self._firstArrival = self._firstArrival or now
	if RunStart.ready(expected, arrived, now - self._firstArrival, Config.Run.WaitSeconds) then
		self._started = true
		self._solo = #arrived == 1
		self._party = #arrived
		for _, plr in Players:GetPlayers() do
			if table.find(arrived, plr.UserId) then
				self._inRun[plr] = true
				self.TrackingService:RunStarted(plr, Config.Run.Map, self._party)
			end
		end
		-- Studio only: the Workspace attribute StudioStartAt (seconds) starts the run that far in, to test the late game.
		-- The unlocks it passes are marked tried, so a test never writes the player's saved data.
		local startAt = if RunService:IsStudio() then workspace:GetAttribute("StudioStartAt") else nil
		if type(startAt) == "number" then
			self._elapsed = startAt
			self._skipped = startAt
			for _, next in MapUnlock.unlocksAt(Config.Run.Map, Config.Maps) do
				if startAt >= next.Seconds then
					self._granted[next.Id] = true
				end
			end
		end
		print(`[RunDirectorService] run started players={#arrived}`)
		self.Client.State:Set("Running")
	end
end

-- The run clock: it stands still while paused and before anyone has spawned.
function RunDirectorService:OwlStart()
	Owl.Util.Scheduler:Every(1 / Config.Net.TickRate, function()
		local now = os.clock()
		local dt = math.min(now - self._lastTick, MAX_DT)
		self._lastTick = now -- updated while paused too, so a pause never counts
		if not self._started then
			self:_tryStart(now)
			return
		end
		if not self:IsActive() or not anyCharacter() then
			return
		end
		self._elapsed += dt
		local whole = math.floor(self._elapsed)
		if whole ~= self._shownSeconds then
			self._shownSeconds = whole
			self.Client.Seconds:Set(whole)
		end
		self:_grantUnlocks()
		for plr in self._inRun do
			self.TrackingService:RunReached(plr, self:PlayedSeconds())
		end
		-- Surviving to the end mark is the win (owner, 2026-12-12); Death spawns then and the run goes on until the party is dead.
		if self._elapsed >= Config.Timeline.EndAt then
			self._survived = true
		end
	end, { BudgetCost = 0.1 })
end

-- Sends how this player's run ended, once.
function RunDirectorService:_track(plr: Player, reason: string)
	if self._inRun[plr] then
		self._inRun[plr] = nil
		self.TrackingService:RunEnded(plr, reason, self:PlayedSeconds(), Config.Run.Map, self._party)
	end
end

function RunDirectorService:OwlOnPlayerRemoving(plr: Player)
	self:_track(plr, "disconnected")
end

-- A solo player who is alive when the run has lasted long enough unlocks the maps that follow this one. Each map is
-- tried once, so a player who is down at that moment does not get it by standing up later.
function RunDirectorService:_grantUnlocks()
	if not self._solo then
		return
	end
	for _, next in MapUnlock.unlocksAt(Config.Run.Map, Config.Maps) do
		if self._elapsed >= next.Seconds and not self._granted[next.Id] then
			self._granted[next.Id] = true
			local plr = Players:GetPlayers()[1]
			local humanoid = plr and plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.Health > 0 and not plr:GetAttribute("Down") then
				self.PlayerDataService:Unlock(plr, next.Id)
			end
		end
	end
end

-- Seconds of active run time.
function RunDirectorService:Elapsed(): number
	return self._elapsed
end

-- Seconds of the run that were played: Elapsed without what StudioStartAt skipped.
function RunDirectorService:PlayedSeconds(): number
	return self._elapsed - self._skipped
end

function RunDirectorService:OnPayout(hook: (Player) -> ())
	table.insert(payoutHooks, hook)
end

-- One failing hook must not stop the others, nor the way back to the lobby.
local function payout(plr: Player)
	for _, hook in payoutHooks do
		local ok, err = pcall(hook, plr)
		if not ok then
			warn(`[RunDirectorService] payout of {plr.Name} failed: {tostring(err)}`)
		end
	end
end

function RunDirectorService:IsRunning(): boolean
	return self._running
end

function RunDirectorService:HasStarted(): boolean
	return self._started == true
end

-- Frozen for a level-up or a chest, or not started yet.
function RunDirectorService:IsPaused(): boolean
	return self._paused or not self:HasStarted()
end

-- The run is going and nobody is choosing a level-up. Every gameplay tick checks this.
function RunDirectorService:IsActive(): boolean
	return self._running and not self:IsPaused()
end

local function setAnchored(value: boolean)
	for _, plr in Players:GetPlayers() do
		local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		if root then
			root.Anchored = value
		end
	end
end

-- Stops the game for everyone: ticks skip while paused and every character stands still.
function RunDirectorService:Pause()
	if not self._running then
		return
	end
	self._paused = true
	setAnchored(true)
	self.Client.Paused:Set(true)
end

function RunDirectorService:Resume()
	if not self._paused then
		return
	end
	self._paused = false
	setAnchored(false)
	self.Client.Paused:Set(false)
end

-- Takes everyone still here back to the lobby in one call, so a party lands together. It keeps trying:
-- a player left on the end screen has no other way out.
local function sendHome()
	task.wait(Config.Run.ReturnSeconds)
	while #Players:GetPlayers() > 0 do
		local ok, err = pcall(function()
			TeleportService:TeleportAsync(game.PlaceId, Players:GetPlayers())
		end)
		if not ok then
			warn("[RunDirectorService] return teleport failed:", err)
		end
		task.wait(Config.Run.ReturnRetrySeconds)
	end
end

-- Intent only: the caller wants to go back to the lobby. Only they are sent, the party's run goes on without them
-- (rejoining is not built). The server closes by itself when the last player has left. false = the teleport failed.
function RunDirectorService.Client:Leave(plr: Player): boolean
	print(`[RunDirectorService] {plr.Name} leaves for the lobby`)
	payout(plr) -- pressing Lobby ends the run for this player (owner, 2026-12-13)
	-- Before the teleport, so that leaving the server is not counted as a disconnect.
	local wasInRun = RunDirectorService._inRun[plr]
	RunDirectorService:_track(plr, "lobby button")
	local ok, err = pcall(function()
		TeleportService:TeleportAsync(game.PlaceId, { plr })
	end)
	if not ok then
		warn("[RunDirectorService] leave teleport failed:", err)
		RunDirectorService._inRun[plr] = wasInRun
	end
	return ok
end

-- Ends the run once; later calls do nothing.
function RunDirectorService:EndRun(reason: string)
	if not self._running then
		return
	end
	self:Resume()
	self._running = false
	print("[RunDirectorService] run ended:", reason)
	local won = reason == "won" or self._survived == true
	for _, plr in Players:GetPlayers() do
		payout(plr)
		self:_track(plr, if won then "won" else reason)
	end
	self.Client.State:Set(if won then "Won" else "Ended")
	task.spawn(sendHome)
end

return RunDirectorService
