local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)

local TARGET_SIZE = 3 -- studs: the longest side of a pickup lying on the ground, whatever the owner's model measures
local HOVER = 2.4 -- studs the middle of a pickup floats above the ground
local BOB = 0.4 -- studs it rises and falls
local SPIN = 1.2 -- radians a second it turns
local ICON_SIZE = 44 -- pixels of the icon over a pickup
local RING_SIZE = 9 -- studs across the freeze ring round a player
local FREEZE_SPIN = 2 -- radians a second the ring turns
local FREEZE_COLOR = Color3.fromRGB(110, 190, 255)
local SPARKS = "rbxasset://textures/particles/sparkles_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"
local GLOW = { -- the glow under a pickup, so it is seen from afar; a kind with no entry gets white
	Chicken = Color3.fromRGB(90, 230, 110), -- green (owner, 2026-12-18)
	Flame = Color3.fromRGB(255, 50, 40), -- red
	Hourglass = FREEZE_COLOR, -- blue
}

-- Draws the pickups on the ground, the flame a player breathes and the ring of a freeze. A look only: the server
-- decides who takes what and what it does (PickupService, EnemyService:Freeze).
local PickupController = Owl.CreateController({
	Name = "PickupController",
})

function PickupController:OwlInit()
	self.PickupService = Owl.GetService("PickupService")
	self.EnemyService = Owl.GetService("EnemyService")
	self._ground = {} -- pickup id -> { model, glow, base } (base: the spot it floats over)
	self._flying = {} -- taken pickups on their way to the taker: { model, from, userId, t (0 to 1) }
	self._flames = {} -- UserId -> { part, emitter }
	self._rings = {} -- Player -> the freeze ring round them
	self._frozen = false
	self._time = 0
end

-- The model the owner made for a kind (Assets/Pickups/<Model or Id>/<same>.rbxm), or a plain glowing block until it exists.
local function makeTemplate(kind): Instance
	local name = kind.Model or kind.Id
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local holder = assets and assets:FindFirstChild("Pickups") and assets.Pickups:FindFirstChild(name)
	local found = holder
	if holder and holder:IsA("Folder") then
		found = holder:FindFirstChild(name) or holder:GetChildren()[1]
	end
	if found then
		return found
	end
	local block = Instance.new("Part")
	block.Size = Vector3.one * TARGET_SIZE
	block.Material = Enum.Material.Neon
	block.Color = GLOW[kind.Id] or Color3.new(1, 1, 1)
	return block
end

-- Scales a copy so its longest side is TARGET_SIZE, anchored and without collision. Returns the copy.
local function prepare(template: Instance): Instance
	local copy = template:Clone()
	local longest
	if copy:IsA("Model") then
		local _, size = copy:GetBoundingBox()
		longest = math.max(size.X, size.Y, size.Z)
		copy:ScaleTo(copy:GetScale() * TARGET_SIZE / longest)
	else
		longest = math.max(copy.Size.X, copy.Size.Y, copy.Size.Z)
		copy.Size *= TARGET_SIZE / longest
	end
	for _, part in { copy, table.unpack(copy:GetDescendants()) } do
		if part:IsA("BasePart") then
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow =
				true, false, false, false, false
		end
	end
	return copy
end

-- A soft light and a ring on the ground under a pickup, so it can be found from afar. Free of the model.
local function makeGlow(parent: Instance, x: number, z: number, color: Color3): Part
	local ring = Instance.new("Part")
	ring.Name = "PickupGlow"
	ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch, ring.CastShadow = true, false, false, false, false
	ring.Material = Enum.Material.Neon
	ring.Color = color
	ring.Shape = Enum.PartType.Cylinder
	ring.Transparency = 0.8
	ring.Size = Vector3.new(0.2, 6, 6)
	ring.CFrame = CFrame.new(x, 0.15, z) * CFrame.Angles(0, 0, math.pi / 2) -- a cylinder lies along X: this stands it flat
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range = color, 0.8, 14
	light.Parent = ring
	ring.Parent = parent
	return ring
end

function PickupController:_draw(folder: Folder, templates, flat: { number })
	local seen = {}
	for k = 1, #flat, 4 do
		local id, kindIndex, x, z = flat[k], flat[k + 1], flat[k + 2], flat[k + 3]
		seen[id] = true
		if self._ground[id] == nil then
			local kind = Config.Pickups.Kinds[kindIndex]
			local model = prepare(templates[kindIndex])
			model.Name = kind.Id
			model.Parent = folder
			if kind.Icon then
				local gui = Instance.new("BillboardGui")
				gui.Size = UDim2.fromOffset(ICON_SIZE, ICON_SIZE)
				gui.StudsOffset = Vector3.new(0, TARGET_SIZE * 0.5 + 1.2, 0)
				gui.LightInfluence = 0
				local image = Instance.new("ImageLabel")
				image.Size = UDim2.fromScale(1, 1)
				image.BackgroundTransparency = 1
				image.Image = kind.Icon
				image.Parent = gui
				gui.Adornee = if model:IsA("Model")
					then model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
					else model
				gui.Parent = model
			end
			self._ground[id] = {
				model = model,
				glow = makeGlow(folder, x, z, GLOW[kind.Id] or Color3.new(1, 1, 1)),
				x = x,
				z = z,
				phase = id, -- so neighbours do not bob in step
			}
		end
	end
	for id, entry in self._ground do
		if not seen[id] then
			entry.model:Destroy()
			entry.glow:Destroy()
			self._ground[id] = nil
		end
	end
end

-- The pickup taken at (x, z) flies into its taker, like a gem: with Magnet it can be far away. The server sends Taken
-- before the ground without it, so it is still in _ground here.
function PickupController:_pull(userId: number, x: number, z: number)
	for id, entry in self._ground do
		if entry.x == x and entry.z == z then
			entry.glow:Destroy()
			self._ground[id] = nil
			local from = entry.model:GetPivot().Position
			table.insert(self._flying, { model = entry.model, from = from, userId = userId, t = 0 })
			return
		end
	end
end

-- A burst of sparks where a pickup was taken.
function PickupController:_burst(folder: Folder, kindId: string, x: number, z: number)
	local spot = Instance.new("Part")
	spot.Anchored, spot.CanCollide, spot.CanQuery, spot.CanTouch, spot.CastShadow = true, false, false, false, false
	spot.Transparency = 1
	spot.Size = Vector3.one
	spot.Position = Vector3.new(x, HOVER, z)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = SPARKS
	emitter.Color = ColorSequence.new(Color3.new(1, 1, 1), GLOW[kindId] or Color3.new(1, 1, 1))
	emitter.LightEmission = 0.4
	emitter.Lifetime = NumberRange.new(0.5, 0.9)
	emitter.Speed = NumberRange.new(8, 16)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 0) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	emitter.Enabled = false
	emitter.Parent = spot
	spot.Parent = folder
	emitter:Emit(24)
	Debris:AddItem(spot, 1.5)
end

-- The fire a player breathes: particles that leave a hidden part in front of them, along the way they face (the lane
-- the server hits is Length long and Width wide, from Config.Pickups).
function PickupController:_lightFlame(folder: Folder, userId: number, kind)
	local part = Instance.new("Part")
	part.Name = "Flame"
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Transparency = 1
	part.Size = Vector3.one
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = FIRE
	emitter.Color = ColorSequence.new(Color3.fromRGB(255, 230, 140), Color3.fromRGB(255, 70, 20))
	emitter.LightEmission = 0.5
	local life = 0.5
	emitter.Lifetime = NumberRange.new(life * 0.8, life)
	emitter.Speed = NumberRange.new(kind.Length / life * 0.9, kind.Length / life) -- reaches the end of the lane
	emitter.EmissionDirection = Enum.NormalId.Front -- a part's front is its -Z, where lookAt aims it
	local halfAngle = math.deg(math.atan2(kind.Width / 2, kind.Length))
	emitter.SpreadAngle = Vector2.new(halfAngle, halfAngle)
	emitter.Size =
		NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, kind.Width * 0.22) })
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(0.7, 0.5),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Rate = kind.Length * 3 -- a longer, wider flame needs more of them to stay full
	emitter.Parent = part
	part.Parent = folder
	self._flames[userId] = { part = part, emitter = emitter }
end

function PickupController:_putOut(userId: number)
	local flame = self._flames[userId]
	if flame then
		flame.emitter.Enabled = false -- the last fire dies out by itself
		Debris:AddItem(flame.part, 1)
		self._flames[userId] = nil
	end
end

function PickupController:_setFrozen(frozen: boolean)
	self._frozen = frozen
	if not frozen then
		for plr, ring in self._rings do
			ring:Destroy()
			self._rings[plr] = nil
		end
	end
end

-- Every frame: the pickups float and turn, a flame follows the way its player faces, a freeze ring turns round each player.
function PickupController:_step(folder: Folder, dt: number)
	self._time += dt
	for _, entry in self._ground do
		local y = HOVER + math.sin(self._time * 2 + entry.phase) * BOB
		entry.model:PivotTo(CFrame.new(entry.x, y, entry.z) * CFrame.Angles(0, self._time * SPIN + entry.phase, 0))
	end
	for i = #self._flying, 1, -1 do
		local flying = self._flying[i]
		local plr = Players:GetPlayerByUserId(flying.userId)
		local root = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		if flying.t >= 1 or not root then -- the frame at 1 has been drawn (MISTAKE.md 14)
			flying.model:Destroy()
			table.remove(self._flying, i)
		else
			flying.t = math.min(flying.t + dt / Config.Gem.FlySeconds, 1)
			flying.model:PivotTo(CFrame.new(flying.from:Lerp(root.Position, flying.t)))
		end
	end
	for userId, flame in self._flames do
		local plr = Players:GetPlayerByUserId(userId)
		local root = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		if root then
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			if look.Magnitude > 1e-3 then
				local at = root.Position + look.Unit * 3
				flame.part.CFrame = CFrame.lookAt(at, at + look.Unit)
			end
			flame.emitter.Enabled = true
		else
			flame.emitter.Enabled = false -- the character is gone: nothing to breathe from
		end
	end
	if self._frozen then
		for _, plr in Players:GetPlayers() do
			local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
			local ring = self._rings[plr]
			if root and ring == nil then
				ring = Instance.new("Part")
				ring.Name = "FreezeRing"
				ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch, ring.CastShadow =
					true, false, false, false, false
				ring.Material = Enum.Material.Neon
				ring.Color = FREEZE_COLOR
				ring.Transparency = 0.6
				ring.Shape = Enum.PartType.Cylinder
				ring.Size = Vector3.new(0.3, RING_SIZE, RING_SIZE)
				ring.Parent = folder
				self._rings[plr] = ring
			end
			if root and ring then
				ring.CFrame = CFrame.new(root.Position.X, 0.3, root.Position.Z)
					* CFrame.Angles(0, self._time * FREEZE_SPIN, math.pi / 2)
			elseif ring then
				ring:Destroy()
				self._rings[plr] = nil
			end
		end
	end
end

-- Built in OwlStart, not a player hook: hooks can run before OwlInit sets the proxies (MISTAKE.md 3).
function PickupController:OwlStart()
	local folder = Instance.new("Folder")
	folder.Name = "Pickups"
	folder.Parent = workspace

	local templates = {}
	for n, kind in Config.Pickups.Kinds do
		templates[n] = makeTemplate(kind)
	end

	self.PickupService.Pickups:Observe(function(flat: { number })
		self:_draw(folder, templates, flat)
	end)
	-- One Sound for each kind that has one, in SoundService so the Settings SFX switch mutes it with the rest.
	local sounds = {}
	for _, kind in Config.Pickups.Kinds do
		if kind.Sound then
			local sound = Instance.new("Sound")
			sound.SoundId = kind.Sound
			sound.Volume = Config.Sound.Volume
			sound.Parent = SoundService
			sounds[kind.Id] = { sound = sound, everyone = kind.Effect == "freeze" or kind.Effect == "purge" }
		end
	end
	local me = Players.LocalPlayer.UserId
	self.PickupService.Taken:Connect(function(userId: number, kindId: string, x: number, z: number)
		self:_pull(userId, x, z)
		self:_burst(folder, kindId, x, z)
		-- The taker alone hears their Chicken and Flame; the Hourglass stops everyone's enemies, so everyone hears it.
		local entry = sounds[kindId]
		if entry and (userId == me or entry.everyone) then
			entry.sound:Play()
		end
	end)
	self.PickupService.Flame:Connect(function(userId: number, seconds: number)
		self:_putOut(userId) -- a second Flame starts from a fresh one
		if seconds > 0 then
			for _, kind in Config.Pickups.Kinds do
				if kind.Effect == "flame" then
					self:_lightFlame(folder, userId, kind)
					break
				end
			end
		end
	end)
	self.EnemyService.Frozen:Observe(function(frozen: boolean)
		self:_setFrozen(frozen)
	end)

	RunService.PreSimulation:Connect(function(dt: number)
		self:_step(folder, dt)
	end)
end

return PickupController
