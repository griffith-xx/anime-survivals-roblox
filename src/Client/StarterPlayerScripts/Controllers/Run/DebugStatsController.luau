local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)

local REFRESH_SECONDS = 0.5

-- Studio-only readout for the horde gate: FPS, received KB/s and active enemies.
local DebugStatsController = Owl.CreateController({
	Name = "DebugStatsController",
	Dependencies = { "EnemyRenderController" },
})

function DebugStatsController:OwlInit()
	self.EnemyRender = Owl.GetController("EnemyRenderController")
end

function DebugStatsController:OwlOnLocalPlayerReady(plr: Player)
	if not RunService:IsStudio() then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "DebugStats"
	gui.ResetOnSpawn = false
	gui.Parent = plr:WaitForChild("PlayerGui")

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromOffset(200, 46)
	label.AnchorPoint = Vector2.new(0, 1) -- the bottom left: the HUD has the other corners and the bottom middle
	label.Position = UDim2.new(0, 8, 1, -8)
	label.BackgroundColor3 = Color3.new(0, 0, 0)
	label.BackgroundTransparency = 0.4
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Font = Enum.Font.Code
	label.TextSize = 12
	label.Text = ""
	label.Parent = gui

	local frames, since = 0, os.clock()
	Owl.Util.Scheduler:OnRender(function()
		frames += 1
		local now = os.clock()
		local elapsed = now - since
		if elapsed < REFRESH_SECONDS then
			return
		end
		local bytes, packets, active = self.EnemyRender:TakeStats()
		label.Text = string.format(
			"FPS %.0f\nrecv %.1f KB/s (%.0f pkt/s)\nenemies %d",
			frames / elapsed,
			bytes / elapsed / 1024,
			packets / elapsed,
			active
		)
		frames, since = 0, now
	end, { Interval = 0 })
end

return DebugStatsController
