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

	-- Shows the offers for `seconds`; a pick or a charge button hides the screen and goes to the server. Reroll and
	-- Banish come back as a new Offered.
	local function show(offers, seconds: number, charges)
		local function send(call)
			window.Hide()
			-- A refused call must not leave the chooser without a screen while everyone waits.
			local function again()
				local left = self._deadline - os.clock()
				if left > 0 then
					show(offers, left, charges)
				end
			end
			call():andThen(function(ok)
				if not ok then
					again()
				end
			end, function(err)
				warn(err)
				again()
			end)
		end
		window.Show(
			offers,
			seconds,
			function(index: number)
				send(function()
					return self.LevelUpService:Choose(index)
				end)
			end,
			charges,
			function(name: string, index: number?)
				send(function()
					if name == "Reroll" then
						return self.LevelUpService:Reroll()
					elseif name == "Skip" then
						return self.LevelUpService:Skip()
					end
					return self.LevelUpService:Banish(index)
				end)
			end
		)
	end

	self.LevelUpService.Offered:Connect(function(offers, seconds: number, charges)
		self._deadline = os.clock() + seconds
		show(offers, seconds, charges)
	end)

	self.LevelUpService.Choosing:Observe(function(userId: number)
		if userId == 0 then
			window.Hide()
		end
	end)

	Owl.Util.Scheduler:Every(0.2, window.Tick, { BudgetCost = 0.1 })
end

return LevelUpController
