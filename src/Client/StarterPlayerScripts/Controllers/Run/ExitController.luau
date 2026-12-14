local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)

-- Kit images, uploaded 2026-12-11 (scripts/ASSETS.md).
local DOOR = "rbxassetid://130595613700921" -- the Exit tile icon
local BURST = "rbxassetid://138752564928244" -- the light rays turning behind the icon

-- An "Exit" tile on the left edge, under Settings (owner, 2026-12-14). It asks first; Leave sends only this player
-- back to the lobby, the server decides nothing from the client but the intent.
local ExitController = Owl.CreateController({
	Name = "ExitController",
})

function ExitController:OwlInit()
	self.RunDirectorService = Owl.GetService("RunDirectorService")
end

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function ExitController:OwlStart()
	local palette = GameStyle.use()
	local hud = K.screen("ExitHud", 5)
	local wins = K.screen("ExitWindows", 20)

	local window = K.window(wins, "ExitConfirm", "Leave run?", 0.36, 1.5, { color = palette.red })
	local text =
		K.label(window.Body, "Go back to the lobby?\nYour run ends for you.", UDim2.fromScale(0.9, 0.4), "body")
	text.AnchorPoint = Vector2.new(0.5, 0)
	text.Position = UDim2.fromScale(0.5, 0.02)
	text.TextWrapped = true

	local leave = K.button(window.Body, "Leave", "Leave", UDim2.fromScale(0.44, 0.34), "danger")
	leave.AnchorPoint = Vector2.new(0, 1)
	leave.Position = UDim2.fromScale(0.02, 0.98)
	local stay = K.button(window.Body, "Stay", "Stay", UDim2.fromScale(0.44, 0.34), "money")
	stay.AnchorPoint = Vector2.new(1, 1)
	stay.Position = UDim2.fromScale(0.98, 0.98)

	stay.Activated:Connect(window.Close)
	local sending = false
	leave.Activated:Connect(function()
		if sending then
			return
		end
		sending = true
		self.RunDirectorService
			:Leave()
			:andThen(function(ok: boolean)
				if not ok then
					sending = false
					K.toast("Could not leave, try again", "bad")
				end
			end)
			:catch(function(err)
				sending = false
				warn(err)
			end)
	end)

	K.tile(hud, "Exit", {
		slot = 2, -- under the Settings tile
		caption = "Exit",
		icon = DOOR,
		burst = BURST,
		color = palette.red,
		onClick = window.Open,
	})
end

return ExitController
