local Players = game:GetService("Players")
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
	-- Each map has its own track (Config.Maps.<Id>.Music); Config.Sound.Music is for a map that names none.
	-- ArenaController reads the map the same way.
	local map = Config.Maps[Config.pickMap(ReplicatedStorage:GetAttribute("Map"))]
	music.SoundId = map.Music or Config.Sound.Music
	music.Looped = true
	music.Parent = SoundService

	-- The Settings switch only mutes: the track keeps its place.
	local player = Players.LocalPlayer
	local function setVolume()
		music.Volume = if player:GetAttribute(Config.Pref.Music) == false then 0 else Config.Sound.MusicVolume
	end
	setVolume()
	player:GetAttributeChangedSignal(Config.Pref.Music):Connect(setVolume)

	self.RunDirectorService.State:Observe(function(state: string)
		if state == "Running" then
			music:Play()
		else
			music:Stop()
		end
	end)
end

return MusicController
