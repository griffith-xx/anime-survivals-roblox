local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)

local MusicController = Owl.CreateController({
	Name = "MusicController",
})

function MusicController:OwlInit()
	self.RunDirectorService = Owl.GetService("RunDirectorService")
end

-- Plays only while the run is Running; a level-up or chest pause does not change the State.
function MusicController:OwlStart()
	local music = Instance.new("Sound")
	music.Name = "RunMusic"
	music.SoundId = Config.Sound.Music
	music.Volume = Config.Sound.MusicVolume
	music.Looped = true
	music.Parent = SoundService

	self.RunDirectorService.State:Observe(function(state: string)
		if state == "Running" then
			music:Play()
		else
			music:Stop()
		end
	end)
end

return MusicController
