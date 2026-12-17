local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)

-- Floating numbers: over what the local player hit (white, yellow-orange when critical) and over the local player for
-- the HP they lose (red) or get (green). One fixed ring: past NumberMax the oldest is reused.
local DamageNumberController = Owl.CreateController({
	Name = "DamageNumberController",
})

local function newNumber()
	local anchor = Instance.new("Attachment")
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(120, 40)
	gui.AlwaysOnTop = true
	gui.Parent = anchor
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBlack
	label.TextSize = Config.HitFx.NumberTextSize
	label.TextStrokeColor3 = Color3.new(0, 0, 0)
	label.Parent = gui
	anchor.Parent = workspace.Terrain
	return { anchor = anchor, gui = gui, label = label }
end

function DamageNumberController:OwlInit()
	self.WeaponService = Owl.GetService("WeaponService")
	self.PartyService = Owl.GetService("PartyService")
end

function DamageNumberController:OwlStart()
	local fx = Config.HitFx
	local userId = Players.LocalPlayer.UserId
	local rise = TweenInfo.new(fx.NumberSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local fade = TweenInfo.new(fx.NumberSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	local ring, at = {}, 0

	local function show(x: number, y: number, z: number, text: string, color: Color3, size: number)
		at = at % fx.NumberMax + 1
		local number = ring[at]
		if number == nil then
			number = newNumber()
			ring[at] = number
		end
		local jitter = (math.random() * 2 - 1) * fx.NumberJitter
		number.anchor.WorldPosition = Vector3.new(x + jitter, y, z)
		number.label.Text = text
		number.label.TextColor3, number.label.TextSize = color, size
		number.label.TextTransparency, number.label.TextStrokeTransparency = 0, 0
		number.gui.StudsOffset = Vector3.zero
		-- a new tween on the same property cancels the one a reused number still runs
		TweenService:Create(number.gui, rise, { StudsOffset = Vector3.new(0, fx.NumberRise, 0) }):Play()
		TweenService:Create(number.label, fade, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end

	self.WeaponService.Fired:Connect(function(flat: { number })
		if flat[1] ~= userId then
			return
		end
		-- Only the last NumberMax hits: an earlier one would be reused by a later one in this same frame.
		for k = math.max(4, #flat - 4 * fx.NumberMax + 1), #flat, 4 do
			local dealt = flat[k + 3]
			local crit = dealt < 0 -- the server sends a critical hit's damage with a minus sign
			local text = tostring(math.round(math.abs(dealt)))
			if crit then
				show(flat[k + 1], Config.Enemy.Y + 1.5, flat[k + 2], text .. "!", fx.CritColor, fx.CritTextSize)
			else
				show(flat[k + 1], Config.Enemy.Y + 1.5, flat[k + 2], text, Color3.new(1, 1, 1), fx.NumberTextSize)
			end
		end
	end)

	-- The player's own HP: what it lost and what it got since the last look, shown red and green. The first value above
	-- 0 is the HP at the start of the run, not a heal.
	local last, lost, got = nil, 0, 0
	self.PartyService.Hp:Observe(function(value: number)
		if last == nil then
			last = if value > 0 then value else nil
		else
			local change = value - last
			if change < 0 then
				lost -= change
			else
				got += change
			end
			last = value
		end
	end)
	Owl.Util.Scheduler:Every(fx.PlayerEvery, function()
		local root = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if root and (lost > 0 or got > 0) then
			local p = root.Position
			if lost > 0 then
				show(p.X, p.Y + fx.PlayerHeight, p.Z, `-{math.round(lost)}`, fx.HurtColor, fx.PlayerTextSize)
			end
			if got > 0 then
				show(p.X, p.Y + fx.PlayerHeight, p.Z, `+{math.round(got)}`, fx.HealColor, fx.PlayerTextSize)
			end
		end
		lost, got = 0, 0
	end)
end

return DamageNumberController
