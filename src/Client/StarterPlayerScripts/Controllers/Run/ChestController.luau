local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local ChestWindow = require(ReplicatedStorage.Shared.ChestWindow)
local Config = require(ReplicatedStorage.Shared.Config)
local K = require(ReplicatedStorage.Shared.KitUI)
local ModelAnimator = require(ReplicatedStorage.Shared.ModelAnimator)
local ModelBuild = require(ReplicatedStorage.Shared.ModelBuild)

local FACE_CAMERA = CFrame.Angles(0, math.pi, 0) -- the model's front is -Z, the camera is on +Z

-- Draws chests, opens their lid and then shows what was upgraded on the slot-reel screen of Shared/ChestWindow.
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

	local pool = {} -- every weapon and item icon, for the reels to spin past
	for _, defs in { Config.Weapons, Config.Items } do
		for _, def in defs do
			if def.Icon then
				table.insert(pool, def.Icon)
			end
		end
	end
	local window = ChestWindow(K.screen("ChestWindows", 20), pool)

	local animator = nil -- of the chest being opened
	local lidLeft = 0 -- seconds until the window is shown
	local prizes = nil -- what the open chest gave, shown once the lid is open
	local shown = false

	local function hide()
		self._mine = false
		animator = nil
		prizes = nil
		shown = false
		window.Hide()
	end

	local function skipChest()
		self.ChestService:Skip():catch(warn)
	end

	-- The server's pause does not stop this client's frames, so the lid moves during it.
	RunService.PreSimulation:Connect(function(dt: number)
		if animator then
			animator:Step(dt)
			lidLeft -= dt
			if lidLeft <= 0 and prizes and not shown then
				shown = true
				window.Show(prizes, self._mine, if self._mine then skipChest else nil)
			end
		end
	end)

	self.ChestService.Chests:Observe(function(flat: { number })
		self:_draw(folder, template, flat)
	end)
	self.ChestService.Opened:Connect(function(userId: number, chestId: number, upgrades, _seconds, evolved: string?)
		local list = {}
		-- An evolution is the first reel, in purple: "Blue + Red" turned into Purple.
		for _, recipe in Config.Evolutions do
			if recipe.To == evolved then
				local from = {}
				for _, id in recipe.Weapons or { recipe.Weapon } do
					table.insert(from, Config.Weapons[id].Name)
				end
				if recipe.Item then
					table.insert(from, Config.Items[recipe.Item].Name)
				end
				table.insert(list, {
					icon = Config.Weapons[evolved].Icon,
					name = Config.Weapons[evolved].Name,
					sub = table.concat(from, " + "),
					evolved = true,
				})
			end
		end
		for _, u in upgrades do
			local def = (if u.kind == "weapon" then Config.Weapons else Config.Items)[u.id]
			table.insert(list, {
				icon = def.Icon,
				name = def.Name,
				sub = `Lv {u.level - 1} → {u.level}`,
			})
		end
		self._mine = userId == plr.UserId
		shown = false
		-- Nothing to upgrade: the chest still opens, the window just has nothing to spin.
		prizes = if #list > 0 then list else nil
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
			if shown then
				window.Press() -- skips the reels, then continues
			elseif prizes == nil and lidLeft <= 0 then
				skipChest() -- nothing was upgraded, so there is no window to wait for
			else
				lidLeft = 0 -- the first press only skips to the window
			end
		end
	end)
	actions:Enable()
end

return ChestController
