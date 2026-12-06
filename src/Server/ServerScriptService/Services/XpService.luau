local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local XpCurve = require(ReplicatedStorage.Shared.XpCurve)

-- One XP bar for the whole party (GAME_DESIGN.md, Co-op: shared XP). The level-up choice is M4: for now
-- a level-up only raises the number and empties the bar.
local XpService = Owl.CreateService({
	Name = "XpService",
	Client = {
		Level = Owl.CreateProperty(1),
		Progress = Owl.CreateProperty(0), -- 0 to 1
	},
})

function XpService:OwlInit()
	self._level = 1
	self._xp = 0
end

function XpService:Add(amount: number)
	local level, xp, gained = XpCurve.add(Config.Xp, self._level, self._xp, amount)
	self._level, self._xp = level, xp
	if gained > 0 then
		print("[XpService] level", level)
		self.Client.Level:Set(level)
	end
	self.Client.Progress:Set(xp / XpCurve.needed(Config.Xp, level))
end

return XpService
