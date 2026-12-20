local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local ChestWindow = require(ReplicatedStorage.Shared.ChestWindow)
local Config = require(ReplicatedStorage.Shared.Config)
local K = require(ReplicatedStorage.Shared.KitUI)
local ModelAnimator = require(ReplicatedStorage.Shared.ModelAnimator)
local ModelBuild = require(ReplicatedStorage.Shared.ModelBuild)

local FACE_CAMERA = CFrame.Angles(0, math.pi, 0) -- the model's front is -Z, the camera is on +Z

local AURA = Color3.fromRGB(255, 200, 60)

-- The glow of a chest on the ground, so it can be found from afar (owner, 2026-12-11): a pillar of light, a ring on
-- the floor that breathes, sparkles that rise from it and a gold light on the ground. Free of the chest model, so the
-- lid animation never meets it; it is destroyed with the chest.
local function makeAura(parent: Instance, x: number, z: number): Model
	local aura = Instance.new("Model")
	aura.Name = "ChestAura"
	local function part(name: string, size: Vector3, cframe: CFrame, shape: Enum.PartType?): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = Enum.Material.Neon
		p.Color = AURA
		p.Shape = shape or Enum.PartType.Block
		p.Size = size
		p.CFrame = cframe
		p.Parent = aura
		return p
	end
	local upright = CFrame.Angles(0, 0, math.pi / 2) -- a cylinder's length runs along X: this stands it up
	local pillar = part("Pillar", Vector3.new(60, 3.2, 3.2), CFrame.new(x, 30, z) * upright, Enum.PartType.Cylinder)
	pillar.Transparency = 0.9
	local ring = part("Ring", Vector3.new(0.2, 11, 11), CFrame.new(x, 0.15, z) * upright, Enum.PartType.Cylinder)
	ring.Transparency = 0.82
	local pulse = TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	TweenService:Create(ring, pulse, { Transparency = 0.92, Size = Vector3.new(0.2, 14, 14) }):Play()
	TweenService:Create(pillar, pulse, { Transparency = 0.95 }):Play()

	local sparks = part("Sparks", Vector3.new(8, 0.2, 8), CFrame.new(x, 0.4, z))
	sparks.Transparency = 1
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(Color3.fromRGB(255, 240, 170), AURA)
	emitter.LightEmission = 0.4
	emitter.Rate = 16
	emitter.Lifetime = NumberRange.new(1.6, 2.6)
	emitter.Speed = NumberRange.new(4, 8)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.SpreadAngle = Vector2.new(8, 8)
	emitter.Shape = Enum.ParticleEmitterShape.Disc
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Parent = sparks
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range = AURA, 0.8, 16
	light.Parent = sparks
	aura.Parent = parent
	return aura
end

-- The chest icon floating over a chest on the ground, like the sign over a pickup (owner, 2026-12-18). An invisible part
-- above the chest holds it, inside the aura, so it is destroyed with the chest.
local function makeSign(aura: Model, model: Model, x: number, z: number)
	local _, size = model:GetBoundingBox()
	local anchor = Instance.new("Part")
	anchor.Name = "ChestSign"
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch, anchor.CastShadow =
		true, false, false, false, false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Position = Vector3.new(x, size.Y + 2, z)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(Config.Chest.IconSize, Config.Chest.IconSize)
	gui.LightInfluence = 0
	gui.Adornee = anchor
	local image = Instance.new("ImageLabel")
	image.Size = UDim2.fromScale(1, 1)
	image.BackgroundTransparency = 1
	image.Image = Config.Chest.Icon
	image.Parent = gui
	gui.Parent = anchor
	anchor.Parent = aura
end

-- Draws chests, opens their lid and then shows what was upgraded on the slot-reel screen of Shared/ChestWindow.
local ChestController = Owl.CreateController({
	Name = "ChestController",
})

function ChestController:OwlInit()
	self.ChestService = Owl.GetService("ChestService")
	self.RunDirectorService = Owl.GetService("RunDirectorService")
	self._models = {} -- chest id -> Model
	self._auras = {} -- chest id -> its glow
	self._idle = {} -- chest id -> the animator that plays its Idle loop until it is opened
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
			self._auras[id] = makeAura(folder, flat[k + 1], flat[k + 2])
			makeSign(self._auras[id], model, flat[k + 1], flat[k + 2])
			local idle = ModelAnimator.new(model, self._data, self._clips)
			idle:Play("Idle", true, 0)
			self._idle[id] = idle
		end
	end
	for id, model in self._models do
		if not seen[id] then
			model:Destroy()
			self._models[id] = nil
			self._auras[id]:Destroy()
			self._auras[id] = nil
			self._idle[id] = nil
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
	self._data, self._clips = data, clips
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

	local actions = nil -- Confirm takes Space only while a chest screen is open
	local function hide()
		if actions then
			actions:Disable()
		end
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
		for _, idle in self._idle do
			idle:Step(dt) -- the opened chest's animator is also its idle one, so it is stepped once, below
		end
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
	self.ChestService.Opened:Connect(function(userId, chestId, upgrades, _seconds, evolved: string?, party: boolean?)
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
				name = def.Title or def.Name,
				sub = `Lv {u.level - 1} → {u.level}`,
				level = u.level,
				max = Config.maxLevel(u.id),
			})
		end
		self._mine = userId == plr.UserId
		if self._mine then
			actions:Enable()
		end
		shown = false
		-- In a party only the opener stops and sees the screen; the others play on and just see the lid open.
		local screen = self._mine or not party
		-- Nothing to upgrade: the chest still opens, the window just has nothing to spin.
		prizes = if #list > 0 and screen then list else nil
		if screen then
			window.Lid()
		end
		local model = self._models[chestId]
		if model == nil then
			-- Opened came before the chest was drawn: no lid to play, show the result at once.
			animator, lidLeft = nil, 0
			if prizes then
				shown = true
				window.Show(prizes, self._mine, if self._mine then skipChest else nil)
			end
			return
		end
		-- The chest's idle animator plays the lid too, so the Idle and Open never fight over the joints.
		animator = self._idle[chestId] or ModelAnimator.new(model, data, clips)
		self._idle[chestId] = nil
		lidLeft = animator:Play("Open", false, 0)
	end)
	self.ChestService.Closed:Connect(hide)
	self.RunDirectorService.State:Observe(function(state: string)
		if state ~= "Running" then
			hide()
		end
	end)

	actions = Owl.Util.Action.CreateActionMap({
		Name = "Run",
		Priority = Enum.ContextActionPriority.High.Value,
		CreateTouchButtons = false, -- ChestWindow has its own button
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
end

return ChestController
