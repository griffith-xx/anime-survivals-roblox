local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local K = require(ReplicatedStorage.Shared.KitUI)

-- Kit images, uploaded 2026-12-10 (scripts/ASSETS.md).
local STUD = "rbxassetid://78947093581272" -- the stud pattern laid over blocks

-- Button sounds (owner gave the ids, 2026-12-10).
local HOVER = "rbxassetid://90299951292449"
local CLICK = "rbxassetid://132560498712878"

local C = {
	red = Color3.fromRGB(255, 30, 60),
	orange = Color3.fromRGB(255, 130, 0),
	yellow = Color3.fromRGB(255, 200, 0),
	green = Color3.fromRGB(50, 215, 10),
	blue = Color3.fromRGB(0, 140, 255),
	cyan = Color3.fromRGB(0, 190, 255),
	violet = Color3.fromRGB(130, 50, 255),
	pink = Color3.fromRGB(255, 30, 120),
}

local palette: any = nil

-- The one place the stud-ui skin is chosen. K.use keeps one skin for the whole client, so every screen calls this
-- instead of K.use itself: the first call sets it, later calls only return the palette.
local GameStyle = {}

function GameStyle.use(): any
	if palette == nil then
		local changes, colors = K.style(1, C)
		changes.texture.image = STUD
		-- the middle of the left edge; in a run higher (owner, 2026-12-18). The weapon and item rows are above them there
		-- (HudController), and a short touch screen needs the tiles lower to clear the rows.
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		local runTop = if touch then 0.47 else 0.4
		changes.hud.tileTop = if ReplicatedStorage:GetAttribute("Mode") == "Run" then runTop else 0.66
		changes.hud.tileCols = 1 -- the side tiles (Settings, Crests) make one column going down, not two side by side
		changes.sound = { Click = CLICK, Hover = HOVER }
		K.use("Stud", changes)
		K.preloadSounds() -- the first hover or click would otherwise wait for its download
		palette = colors
	end
	return palette
end

return GameStyle
