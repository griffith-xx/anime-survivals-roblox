local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local LevelUpWindow = require(ReplicatedStorage.Shared.LevelUpWindow)

-- The screen itself is Shared/LevelUpWindow; this controller only passes the server's offers to it and the pick back.
local LevelUpController = Owl.CreateController({
	Name = "LevelUpController",
})

function LevelUpController:OwlInit()
	self.LevelUpService = Owl.GetService("LevelUpService")
	self._deadline = 0
end

-- Built in OwlStart, not a player hook: hooks can run before OwlInit sets the proxies (MISTAKE.md 3).
function LevelUpController:OwlStart()
	local plr = Players.LocalPlayer
	-- Tell the server whether level-ups are to be picked for this player (the Auto level-up switch of Settings).
	local function sendAuto()
		self.LevelUpService:SetAuto(if plr:GetAttribute(Config.Pref.Auto) == true then 1 else 0):catch(warn)
	end
	sendAuto()
	plr:GetAttributeChangedSignal(Config.Pref.Auto):Connect(sendAuto)
	local window = LevelUpWindow()

	-- Shows the offers for `seconds`; a pick hides the screen and goes to the server.
	local function show(offers, seconds: number)
		window.Show(offers, seconds, function(index: number)
			window.Hide()
			-- A refused call must not leave the chooser without a screen while everyone waits.
			local function again()
				local left = self._deadline - os.clock()
				if left > 0 then
					show(offers, left)
				end
			end
			self.LevelUpService:Choose(index):andThen(function(ok)
				if not ok then
					again()
				end
			end, function(err)
				warn(err)
				again()
			end)
		end)
	end

	self.LevelUpService.Offered:Connect(function(offers, seconds: number)
		self._deadline = os.clock() + seconds
		show(offers, seconds)
	end)

	self.LevelUpService.Choosing:Observe(function(userId: number)
		window.SetWaiting(userId ~= 0 and userId ~= plr.UserId)
		if userId == 0 then
			window.Hide()
		end
	end)

	Owl.Util.Scheduler:Every(0.2, window.Tick, { BudgetCost = 0.1 })
end

return LevelUpController
