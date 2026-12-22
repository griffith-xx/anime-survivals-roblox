local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)

-- Says which item the player's stats have just unlocked, and which crest an unlock has just given, in the lobby and in a
-- run; the server decides and saves it.
local ItemUnlockController = Owl.CreateController({
	Name = "ItemUnlockController",
})

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function ItemUnlockController:OwlStart()
	GameStyle.use()
	local data = Owl.GetService("PlayerDataService")
	data.ItemUnlocked:Connect(function(id: string)
		local def = Config.Items[id]
		K.toast(`Unlocked {if def then def.Title or def.Name else id}!`, "good")
	end)
	data.CrestUnlocked:Connect(function(id: string)
		local def = Config.Crests[id]
		K.toast(`Unlocked {if def then def.Name else id}!`, "good")
	end)
end

return ItemUnlockController
