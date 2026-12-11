local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)

local TOGGLE = Enum.KeyCode.T -- debug camera on and off
local FOCUS = Enum.KeyCode.G -- focus on the player, or on the first weapon model in workspace.WeaponFx
local ARROW_STEP = math.rad(15) -- one arrow key press, for a mouse without a right button
local ARROWS = { -- yaw and pitch direction of each key
	[Enum.KeyCode.Left] = Vector2.new(1, 0),
	[Enum.KeyCode.Right] = Vector2.new(-1, 0),
	[Enum.KeyCode.Up] = Vector2.new(0, -1),
	[Enum.KeyCode.Down] = Vector2.new(0, 1),
}
local TURN_SPEED = 0.006 -- radians per pixel of right-button drag
local ZOOM_STEP = 0.1 -- share of the distance per wheel notch
local LAST = 2000 -- Enum.RenderPriority.Last: runs after the game's own camera writes, so the debug view wins

-- Studio-only camera for looking at models and effects up close. F8 switches it on, right-button drag or the arrow keys orbit,
-- the wheel zooms, G changes what it looks at. While it is on, the fixed game camera is overridden, so
-- the numbers are printed on every change: copy them into Config.Camera when a new angle is wanted.
local DebugCameraController = Owl.CreateController({
	Name = "DebugCameraController",
})

function DebugCameraController:OwlStart()
	if not RunService:IsStudio() then
		return
	end
	local on, onWeapon, dragging = false, false, false
	local yaw, pitch, distance = 0, math.rad(55), 12 -- 55 degrees is about the game camera's tilt

	local function report()
		print(
			string.format("[DebugCamera] yaw %.0f pitch %.0f distance %.1f", math.deg(yaw), math.deg(pitch), distance)
		)
	end

	local function focusPoint(): Vector3?
		if onWeapon then
			local fx = workspace:FindFirstChild("WeaponFx")
			local model = fx and fx:FindFirstChildWhichIsA("BasePart")
			if model then
				return model.Position
			end
		end
		local root = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		return root and root.Position
	end

	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			dragging = not processed
		elseif not processed and input.KeyCode == TOGGLE then
			on = not on
			print(`[DebugCamera] {if on then "on" else "off"}`)
			if on then
				report()
			end
		elseif not processed and on and ARROWS[input.KeyCode] then
			local turn = ARROWS[input.KeyCode]
			yaw += turn.X * ARROW_STEP
			pitch = math.clamp(pitch + turn.Y * ARROW_STEP, math.rad(5), math.rad(89))
			report()
		elseif not processed and input.KeyCode == FOCUS then
			onWeapon = not onWeapon
			print(`[DebugCamera] focus {if onWeapon then "weapon" else "player"}`)
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			dragging = false
		end
	end)
	UserInputService.InputChanged:Connect(function(input: InputObject, processed: boolean)
		if not on then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseMovement and dragging and input.Delta ~= Vector3.zero then
			yaw -= input.Delta.X * TURN_SPEED
			pitch = math.clamp(pitch + input.Delta.Y * TURN_SPEED, math.rad(5), math.rad(89))
			report()
		elseif input.UserInputType == Enum.UserInputType.MouseWheel and not processed then
			distance = math.clamp(distance * (1 - input.Position.Z * ZOOM_STEP), 3, 150)
			report()
		end
	end)

	-- The game's camera writes it every frame and BindToRenderStep did not run after it, so the debug
	-- view is written again the moment the game's write lands.
	local camera = workspace.CurrentCamera
	local writing = false
	local function apply()
		local focus = on and focusPoint()
		if not focus then
			return
		end
		local flat = math.cos(pitch)
		local offset = Vector3.new(flat * math.sin(yaw), math.sin(pitch), flat * math.cos(yaw)) * distance
		writing = true
		camera.CFrame = CFrame.lookAt(focus + offset, focus)
		writing = false
	end
	camera:GetPropertyChangedSignal("CFrame"):Connect(function()
		if not writing then
			apply()
		end
	end)
	RunService:BindToRenderStep("DebugCamera", LAST, apply)
end

return DebugCameraController
