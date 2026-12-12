local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local CoinFx = require(ReplicatedStorage.Shared.CoinFx)

local START_Y = 1.5

-- A coin (Shared/CoinFx) for each kill that paid Gold, from where the enemy died to this player, however far that was.
-- It only shows what the server counts (RewardService), so a coin that is not drawn loses nothing.
local CoinController = Owl.CreateController({
	Name = "CoinController",
})

function CoinController:OwlInit()
	self.RewardService = Owl.GetService("RewardService")
	self.RunDirectorService = Owl.GetService("RunDirectorService")
end

function CoinController:OwlStart()
	self.RunDirectorService.Paused:Observe(function(paused: boolean)
		CoinFx.paused = paused == true
	end)
	self.RewardService.Coins:Connect(function(spots: { number })
		for k = 1, #spots, 2 do
			CoinFx.spawn(Vector3.new(spots[k], START_Y, spots[k + 1]))
		end
	end)
end

return CoinController
