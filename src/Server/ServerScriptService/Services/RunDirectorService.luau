local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)

local RunDirectorService = Owl.CreateService({
	Name = "RunDirectorService",
	Client = {
		State = Owl.CreateProperty("Running"),
	},
})

function RunDirectorService:OwlInit()
	self._running = true
	self._paused = false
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
end

function RunDirectorService:Resume()
	if not self._paused then
		return
	end
	self._paused = false
	setAnchored(false)
end

-- Ends the run once; later calls do nothing.
function RunDirectorService:EndRun(reason: string)
	if not self._running then
		return
	end
	self:Resume()
	self._running = false
	print("[RunDirectorService] run ended:", reason)
	self.Client.State:Set("Ended")
end

return RunDirectorService
