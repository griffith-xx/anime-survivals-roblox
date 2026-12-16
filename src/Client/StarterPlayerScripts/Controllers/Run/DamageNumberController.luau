local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)

-- Floating numbers over what the local player hit. A fixed ring: past NumberMax the oldest is reused.
local DamageNumberController = Owl.CreateController({
	Name = "DamageNumberController",
})

local function newNumber()
	local anchor = Instance.new("Attachment")
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(80, 30)
	gui.AlwaysOnTop = true
	gui.Parent = anchor
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBlack
	label.TextSize = Config.HitFx.NumberTextSize
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeColor3 = Color3.new(0, 0, 0)
	label.Parent = gui
	anchor.Parent = workspace.Terrain
	return { anchor = anchor, gui = gui, label = label }
end

function DamageNumberController:OwlInit()
	self.WeaponService = Owl.GetService("WeaponService")
end

function DamageNumberController:OwlStart()
	local fx = Config.HitFx
	local userId = Players.LocalPlayer.UserId
	local rise = TweenInfo.new(fx.NumberSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local fade = TweenInfo.new(fx.NumberSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	local ring, at = {}, 0

	self.WeaponService.Fired:Connect(function(flat: { number })
		if flat[1] ~= userId then
			return
		end
		-- Only the last NumberMax hits: an earlier one would be reused by a later one in this same frame.
		for k = math.max(4, #flat - 4 * fx.NumberMax + 1), #flat, 4 do
			at = at % fx.NumberMax + 1
			local number = ring[at]
			if number == nil then
				number = newNumber()
				ring[at] = number
			end
			local jitter = (math.random() * 2 - 1) * fx.NumberJitter
			number.anchor.WorldPosition = Vector3.new(flat[k + 1] + jitter, Config.Enemy.Y + 1.5, flat[k + 2])
			number.label.Text = tostring(math.round(flat[k + 3]))
			number.label.TextTransparency, number.label.TextStrokeTransparency = 0, 0
			number.gui.StudsOffset = Vector3.zero
			-- a new tween on the same property cancels the one a reused number still runs
			TweenService:Create(number.gui, rise, { StudsOffset = Vector3.new(0, fx.NumberRise, 0) }):Play()
			TweenService:Create(number.label, fade, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

return DamageNumberController
