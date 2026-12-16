local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)

-- Says which item the player's stats have just unlocked, in the lobby and in a run; the server decides and saves it.
local ItemUnlockController = Owl.CreateController({
	Name = "ItemUnlockController",
})

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function ItemUnlockController:OwlStart()
	GameStyle.use()
	Owl.GetService("PlayerDataService").ItemUnlocked:Connect(function(id: string)
		local def = Config.Items[id]
		K.toast(`Unlocked {if def then def.Title or def.Name else id}!`, "good")
	end)
end

return ItemUnlockController
