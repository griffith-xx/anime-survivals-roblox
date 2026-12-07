local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)

local MAX_DT = 0.25

local RunDirectorService = Owl.CreateService({
	Name = "RunDirectorService",
	Client = {
		State = Owl.CreateProperty("Running"), -- "Running", "Ended" or "Won"
		Paused = Owl.CreateProperty(false), -- clients freeze what they move themselves
	},
})

function RunDirectorService:OwlInit()
	self._running = true
	self._paused = false
	self._elapsed = 0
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

-- The run clock: it stands still while paused and before anyone has spawned.
function RunDirectorService:OwlStart()
	Owl.Util.Scheduler:Every(1 / Config.Net.TickRate, function()
		local now = os.clock()
		local dt = math.min(now - self._lastTick, MAX_DT)
		self._lastTick = now -- updated while paused too, so a pause never counts
		if not self:IsActive() or not anyCharacter() then
			return
		end
		self._elapsed += dt
		if self._elapsed >= Config.Timeline.EndAt then
			self:EndRun("won")
		end
	end, { BudgetCost = 0.1 })
end

-- Seconds of active run time.
function RunDirectorService:Elapsed(): number
	return self._elapsed
end

function RunDirectorService:IsRunning(): boolean
	return self._running
end

function RunDirectorService:IsPaused(): boolean
	return self._paused
end

-- The run is going and nobody is choosing a level-up. Every gameplay tick checks this.
function RunDirectorService:IsActive(): boolean
	return self._running and not self._paused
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
	if self._paused or not self._running then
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

-- Ends the run once; later calls do nothing.
function RunDirectorService:EndRun(reason: string)
	if not self._running then
		return
	end
	self:Resume()
	self._running = false
	print("[RunDirectorService] run ended:", reason)
	self.Client.State:Set(if reason == "won" then "Won" else "Ended")
end

return RunDirectorService
