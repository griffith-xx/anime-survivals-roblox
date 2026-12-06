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
end

function RunDirectorService:IsRunning(): boolean
	return self._running
end

-- Ends the run once; later calls do nothing.
function RunDirectorService:EndRun(reason: string)
	if not self._running then
		return
	end
	self._running = false
	print("[RunDirectorService] run ended:", reason)
	self.Client.State:Set("Ended")
end

return RunDirectorService
