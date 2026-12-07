local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)

-- Draws chests and their opening screen. Placeholder look: the real cutscene is not designed yet.
local ChestController = Owl.CreateController({
	Name = "ChestController",
})

function ChestController:OwlInit()
	self.ChestService = Owl.GetService("ChestService")
	self.RunDirectorService = Owl.GetService("RunDirectorService")
	self._parts = {} -- chest id -> Part
	self._mine = false -- my own chest screen is open, so Confirm skips it
end

function ChestController:_draw(folder: Folder, flat: { number })
	local seen = {}
	for k = 1, #flat, 3 do
		local id = flat[k]
		seen[id] = true
		if self._parts[id] == nil then
			local part = Instance.new("Part")
			part.Size = Config.Chest.Size
			part.Color = Config.Chest.Color
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.Position = Vector3.new(flat[k + 1], Config.Chest.Size.Y / 2, flat[k + 2])
			part.Parent = folder
			self._parts[id] = part
		end
	end
	for id, part in self._parts do
		if not seen[id] then
			part:Destroy()
			self._parts[id] = nil
		end
	end
end

-- Built in OwlStart, not a player hook: hooks can run before OwlInit sets the proxies (MISTAKE.md 3).
function ChestController:OwlStart()
	local plr = Players.LocalPlayer
	local folder = Instance.new("Folder")
	folder.Name = "Chests"
	folder.Parent = workspace

	local gui = Instance.new("ScreenGui")
	gui.Name = "Chest"
	gui.ResetOnSpawn = false
	gui.Parent = plr:WaitForChild("PlayerGui")

	local panel = Instance.new("TextLabel")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(360, 140)
	panel.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
	panel.BackgroundTransparency = 0.15
	panel.TextColor3 = Color3.new(1, 1, 1)
	panel.TextSize = 22
	panel.Visible = false
	panel.Parent = gui

	local function hide()
		self._mine = false
		panel.Visible = false
	end

	self.ChestService.Chests:Observe(function(flat: { number })
		self:_draw(folder, flat)
	end)
	self.ChestService.Opened:Connect(function(userId: number, kind: string, id: string, level: number)
		local line = "Nothing to upgrade"
		if kind ~= "" then
			local defs = if kind == "weapon" then Config.Weapons else Config.Items
			line = `{defs[id].Name}  Lv {level}`
		end
		self._mine = userId == plr.UserId
		local footer = if self._mine then "Space to continue" else "Another player opened it"
		panel.Text = `Chest\n\n{line}\n\n{footer}`
		panel.Visible = true
	end)
	self.ChestService.Closed:Connect(hide)
	self.RunDirectorService.State:Observe(function(state: string)
		if state ~= "Running" then
			hide()
		end
	end)

	local actions = Owl.Util.Action.CreateActionMap({
		Name = "Run",
		Priority = Enum.ContextActionPriority.High.Value,
		Actions = {
			Confirm = { Enum.KeyCode.Space, Enum.KeyCode.ButtonA },
		},
	})
	actions:Bind("Confirm", function(state: string)
		if state == "Begin" and self._mine then
			self.ChestService:Skip():catch(warn)
		end
	end)
	actions:Enable()
end

return ChestController
