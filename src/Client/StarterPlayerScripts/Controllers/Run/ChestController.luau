local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local ModelAnimator = require(ReplicatedStorage.Shared.ModelAnimator)
local ModelBuild = require(ReplicatedStorage.Shared.ModelBuild)

local FACE_CAMERA = CFrame.Angles(0, math.pi, 0) -- the model's front is -Z, the camera is on +Z

-- Draws chests, opens their lid and lists what was upgraded. The panel is a placeholder look.
local ChestController = Owl.CreateController({
	Name = "ChestController",
})

function ChestController:OwlInit()
	self.ChestService = Owl.GetService("ChestService")
	self.RunDirectorService = Owl.GetService("RunDirectorService")
	self._models = {} -- chest id -> Model
	self._mine = false -- my own chest screen is open, so Confirm skips it
end

function ChestController:_draw(folder: Folder, template: Model, flat: { number })
	local seen = {}
	for k = 1, #flat, 3 do
		local id = flat[k]
		seen[id] = true
		if self._models[id] == nil then
			local model = template:Clone()
			model:PivotTo(CFrame.new(flat[k + 1], 0, flat[k + 2]) * FACE_CAMERA)
			model.Parent = folder
			self._models[id] = model
		end
	end
	for id, model in self._models do
		if not seen[id] then
			model:Destroy()
			self._models[id] = nil
		end
	end
end

-- Built in OwlStart, not a player hook: hooks can run before OwlInit sets the proxies (MISTAKE.md 3).
function ChestController:OwlStart()
	local plr = Players.LocalPlayer
	local folder = Instance.new("Folder")
	folder.Name = "Chests"
	folder.Parent = workspace

	local assets = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Chests")
	local data = require(assets:WaitForChild("TreasureChestData"))
	local clips = require(assets:WaitForChild("TreasureChestClips"))
	local template = ModelBuild(data, CFrame.identity, "TreasureChest")
	template:ScaleTo(Config.Chest.ModelScale)

	local gui = Instance.new("ScreenGui")
	gui.Name = "Chest"
	gui.ResetOnSpawn = false
	gui.Parent = plr:WaitForChild("PlayerGui")

	local panel = Instance.new("TextLabel")
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Position = UDim2.fromScale(0.5, 0.05) -- above the middle, so the open chest stays in view
	panel.Size = UDim2.fromOffset(360, 0)
	panel.AutomaticSize = Enum.AutomaticSize.Y
	panel.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
	panel.BackgroundTransparency = 0.15
	panel.TextColor3 = Color3.new(1, 1, 1)
	panel.TextSize = 22
	panel.RichText = true -- the line of an evolution is coloured
	panel.Visible = false
	panel.Parent = gui

	local animator = nil -- of the chest being opened
	local lidLeft = 0 -- seconds until the list is shown

	local function hide()
		self._mine = false
		animator = nil
		panel.Visible = false
	end

	-- The server's pause does not stop this client's frames, so the lid moves during it.
	RunService.PreSimulation:Connect(function(dt: number)
		if animator then
			animator:Step(dt)
			lidLeft -= dt
			if lidLeft <= 0 then
				panel.Visible = true
			end
		end
	end)

	self.ChestService.Chests:Observe(function(flat: { number })
		self:_draw(folder, template, flat)
	end)
	self.ChestService.Opened:Connect(function(userId: number, chestId: number, upgrades, _seconds, evolved: string?)
		local lines = {}
		-- An evolution is the first line, in purple: "Blue + Red → Purple".
		for _, recipe in Config.Evolutions do
			if recipe.To == evolved then
				local from = {}
				for _, id in recipe.Weapons or { recipe.Weapon } do
					table.insert(from, Config.Weapons[id].Name)
				end
				if recipe.Item then
					table.insert(from, Config.Items[recipe.Item].Name)
				end
				table.insert(
					lines,
					`<font color="#B060FF">{table.concat(from, " + ")} → {Config.Weapons[evolved].Name}</font>`
				)
			end
		end
		for _, u in upgrades do
			local defs = if u.kind == "weapon" then Config.Weapons else Config.Items
			table.insert(lines, `{defs[u.id].Name}  Lv {u.level}`)
		end
		if #lines == 0 then
			lines[1] = "Nothing to upgrade"
		end
		self._mine = userId == plr.UserId
		local footer = if self._mine then "Space to continue" else "Another player opened it"
		panel.Text = `Chest\n\n{table.concat(lines, "\n")}\n\n{footer}`
		animator = ModelAnimator.new(self._models[chestId], data, clips)
		lidLeft = animator:Play("Open", false, 0)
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
			if panel.Visible then
				self.ChestService:Skip():catch(warn)
			else
				lidLeft = 0 -- the first press only skips to the list
			end
		end
	end)
	actions:Enable()
end

return ChestController
