local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local EnemyCodec = require(ReplicatedStorage.Shared.EnemyCodec)
local SnapshotInterpolator = require(ReplicatedStorage.Shared.SnapshotInterpolator)
local ModelAnimator = require(ReplicatedStorage.Shared.ModelAnimator)
local ModelBuild = require(ReplicatedStorage.Shared.ModelBuild)
local BoxPick = require(ReplicatedStorage.Shared.BoxPick)
local BossAnimator = require(ReplicatedStorage.Shared.BossAnimator)

local SHOOTER, FINAL, GRAVE, MINI, SHOOTER_MINI, RING, RUSH = 3, 4, 5, 6, 7, 8, 9 -- SHOOTER_MINI a miniboss drawn as the shooter; the other kind, 1, is a chaser; FINAL is Death, the boss at 25:00; GRAVE a downed player; MINI a big bat; RING and RUSH a set piece's chasers, tinted
local GRAVE_FRONT = Vector3.new(0, 0, -1) -- a grave keeps its model's own facing instead of turning to the players
local REPICK_SECONDS = 0.25 -- how often the animated models are chosen again

local function buildLook(name: string, boxes: number, whole: { [string]: boolean }?, scale: number?)
	local folder =
		ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Enemies"):WaitForChild("Minions"):WaitForChild(name)
	local data = table.clone(require(folder:WaitForChild(name .. "Data")))
	data.Boxes = BoxPick.pick(data.Boxes, boxes, whole, Config.Enemy.FaceColors)
	data.NoStud = { EY = true, IR = true, TH = true, MO = true } -- eyes, mouth and teeth are smooth
	local template = ModelBuild(data, CFrame.identity, name)
	template:ScaleTo(scale or Config.Enemy.ModelScale)
	for _, part in template:GetDescendants() do
		if part:IsA("BasePart") then
			part.CastShadow = false
		end
	end
	return { template = template, data = data, clips = require(folder:WaitForChild(name .. "Clips")), pool = {} }
end

local function buildBoss(name: string, scale: number)
	local folder =
		ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Enemies"):WaitForChild("Bosses"):WaitForChild(name)
	local template = folder:WaitForChild(name):Clone()
	template.PrimaryPart = template:WaitForChild("RootPart") -- a live Rojo sync of the .rbxm can lose it
	for _, part in template:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = part == template.PrimaryPart -- an anchored limb would not follow its joint
			part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
			part.CastShadow = false
			part.Massless = true
			local bone = string.match(part.Name, "^(.-)_glow%d*$")
			if bone then
				-- the importer hangs a glow piece on the root, so it would not follow its bone
				local joint = part:FindFirstChildOfClass("Motor6D")
				local holder = template:FindFirstChild(bone)
				joint.Part0 = holder
				joint.C0 = holder.CFrame:ToObjectSpace(part.CFrame)
				joint.C1 = CFrame.identity
				part.Material = Enum.Material.Neon
			end
		end
	end
	template:ScaleTo(scale)
	return { template = template, clips = require(folder:WaitForChild(name .. "Clips")), pool = {}, scale = scale }
end

-- A static model: one MeshPart called root. Its origin is its middle, so `lift` stands it on the ground.
local function buildGrave(scale: number)
	local template = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Grave"):WaitForChild("Grave"):Clone()
	local root = template:WaitForChild("root")
	template.PrimaryPart = root
	for _, part in template:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = part == root
			part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
			part.CastShadow = false
		end
	end
	template:ScaleTo(scale)
	return { template = template, pool = {}, lift = root.Size.Y / 2 }
end

local EnemyRenderController = Owl.CreateController({
	Name = "EnemyRenderController",
})

function EnemyRenderController:OwlInit()
	self.EnemyService = Owl.GetService("EnemyService")
	self.WeaponService = Owl.GetService("WeaponService")
	self._interp = SnapshotInterpolator.new(Config.Net.StaleSeconds)
	self._parts = {} -- id -> the Part that is moved: a model's root
	self._graveLeft = {} -- grave id -> damage it still needs, as the server last said
	self._rigs = {} -- model root -> rig, for the models in use
	self._looks = {}
	self._skins = {} -- moved Part -> { parts, colors } that a hit paints white
	self._flashEnds = {} -- moved Part -> os.clock() its colours come back
	self._flashLeft = Config.HitFx.FlashPerFrame -- new flashes allowed until the next frame
	self._frozen = false -- an Hourglass holds the enemies still
	self._partList = {} -- reused every frame for BulkMoveTo
	self._cfList = {}
	self._listLen = 0
	self._latestT = 0 -- server time of the newest packet and the local time it arrived
	self._latestArrival = 0
	self._bytes = 0
	self._packets = 0
	local folder = Instance.new("Folder")
	folder.Name = "Enemies"
	folder.Parent = workspace
	self._folder = folder
end

function EnemyRenderController:OwlStart()
	local interp = self._interp
	local enemies = Config.Maps[Config.pickMap(ReplicatedStorage:GetAttribute("Map"))].Enemies
	for i, name in enemies.Chasers do
		local size = enemies.Sizes and enemies.Sizes[name] or 1 -- a map can draw one chaser bigger or smaller
		self._looks[i] =
			buildLook(name, enemies.ModelBoxes or Config.Enemy.ModelBoxes, nil, Config.Enemy.ModelScale * size)
	end
	if enemies.Shooter then
		self._shooter =
			buildLook(enemies.Shooter, enemies.ModelBoxes or Config.Enemy.ShooterBoxes, enemies.ShooterWholeBones)
	end
	-- The miniboss is one of the map's Chasers (told by its id) or its Shooter (its own kind), drawn big.
	self._minis = {}
	for _, name in enemies.Chasers do
		table.insert(
			self._minis,
			buildLook(name, enemies.ModelBoxes or Config.Enemy.MiniBoxes, nil, Config.Enemy.MiniScale)
		)
	end
	if enemies.Shooter then
		self._shooterMini = buildLook(
			enemies.Shooter,
			enemies.ModelBoxes or Config.Enemy.MiniBoxes,
			enemies.ShooterWholeBones,
			Config.Enemy.MiniScale
		)
	end
	self._final = buildBoss(Config.Enemy.FinalLook, Config.Enemy.FinalScale)
	self._grave = buildGrave(Config.Party.GraveScale)

	local paused = false
	Owl.GetService("RunDirectorService").Paused:Observe(function(value: boolean)
		paused = value
	end)
	-- An Hourglass: the models stand still and turn blue.
	self.EnemyService.Frozen:Observe(function(value: boolean)
		self._frozen = value
		for _, root in self._parts do
			self:_frost(root, value)
		end
	end)
	local order, sincePick, frame = {}, REPICK_SECONDS, 0
	local function byDistance(a, b)
		return a.distance < b.distance
	end
	RunService.PreSimulation:Connect(function(dt: number)
		if paused or self._frozen then
			return
		end
		sincePick += dt
		if sincePick >= REPICK_SECONDS then
			sincePick = 0
			table.clear(order)
			for _, rig in self._rigs do
				table.insert(order, rig)
			end
			table.sort(order, byDistance)
		end
		-- Far models take turns, so each frame steps only a share of them, by the time they missed.
		frame += 1
		local near, every = Config.Enemy.AnimatedModels, Config.Enemy.FarAnimationEvery
		for i, rig in order do
			if i <= near then
				self:_animate(rig, dt)
			elseif i % every == frame % every then
				self:_animate(rig, dt * every)
			end
		end
	end)
	local function onEntry(id: number, kind: number, x: number, z: number, time: number)
		local now = os.clock()
		if time > self._latestT then
			self._latestT, self._latestArrival = time, now
		end
		SnapshotInterpolator.set(interp, id, kind, x, z, time, now)
	end
	local function onStale(id: number)
		self:_release(id)
	end

	self.EnemyService.Snapshot:Connect(function(b: buffer)
		self._bytes += buffer.len(b)
		self._packets += 1
		EnemyCodec.decode(Config.Net, b, onEntry)
	end)

	self.EnemyService.Killed:Connect(function(ids: { number })
		local now = os.clock()
		for _, id in ids do
			SnapshotInterpolator.remove(interp, id, now)
			-- stays where it died for one flash, or a killing hit would never be seen
			self:_flash(id)
			task.delay(Config.HitFx.FlashSeconds, self._release, self, id)
		end
	end)

	self.EnemyService.Graves:Connect(function(flat: { number })
		for k = 1, #flat, 2 do
			self._graveLeft[flat[k]] = flat[k + 1]
			local root = self._parts[flat[k]]
			if root and self._rigs[root].label then
				self._rigs[root].label.Text = tostring(flat[k + 1])
			end
		end
	end)

	self.EnemyService.Shooting:Connect(function(flat: { number })
		for k = 1, #flat, 2 do
			self:_attack(flat[k], flat[k + 1])
		end
	end)

	self.WeaponService.Fired:Connect(function(flat: { number })
		for k = 4, #flat, 4 do
			self:_flash(flat[k])
		end
	end)

	-- OnRender is one-shot unless it has an Interval; 0 runs it every frame.
	Owl.Util.Scheduler:OnRender(function()
		local now = os.clock()
		self._flashLeft = Config.HitFx.FlashPerFrame
		for root, ends in self._flashEnds do
			if now >= ends then
				self._flashEnds[root] = nil
				self:_paint(root, false)
			end
		end
		SnapshotInterpolator.sweep(interp, now, onStale)
		self:_render()
	end, { Interval = 0 })
end

-- A "!" over the shooter's head while it draws, until the arrow leaves. A look only: the server decides the hit.
-- It is made the first time the rig attacks and stays on it, hidden, for the next attack.
function EnemyRenderController:_showSign(rig)
	local sign = rig.sign
	if sign == nil then
		local cfg = Config.Shooter
		local root = rig.model.PrimaryPart
		sign = Instance.new("BillboardGui")
		sign.Size = UDim2.fromOffset(cfg.SignSize, cfg.SignSize)
		sign.StudsOffsetWorldSpace = Vector3.new(0, rig.model:GetExtentsSize().Y + 1.5, 0)
		sign.AlwaysOnTop = true
		sign.Adornee = root
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.Text = "!"
		label.TextScaled = true
		label.TextColor3 = cfg.SignColor
		label.TextStrokeTransparency = 0
		label.Parent = sign
		sign.Parent = root
		rig.sign = sign
	end
	sign.Enabled = true
	rig.signLeft = Config.Shooter.ReleaseSeconds
end

function EnemyRenderController:_dropSign(rig)
	rig.sign.Enabled = false
	rig.signLeft = nil
end

-- A shooter turns to where its arrow will go, shows the "!" and plays Attack, then walks on.
function EnemyRenderController:_attack(id: number, angle: number)
	local root = self._parts[id]
	local rig = root and self._rigs[root]
	if rig then
		rig.aim = Vector3.new(math.cos(angle), 0, math.sin(angle))
		rig.attackLeft = rig.animator:Play("Attack", false, 0.1)
		self:_showSign(rig)
	end
end

function EnemyRenderController:_walk(rig, fade: number)
	rig.aim, rig.attackLeft = nil, nil
	if rig.signLeft then
		self:_dropSign(rig)
	end
	rig.animator:Play("Walk", true, fade)
end

function EnemyRenderController:_animate(rig, dt: number)
	rig.animator:Step(dt)
	if rig.signLeft then
		-- It goes when the arrow leaves, and counts only the time the run is not paused.
		rig.signLeft -= dt
		if rig.signLeft <= 0 then
			self:_dropSign(rig)
		end
	end
	if rig.attackLeft then
		rig.attackLeft -= dt
		if rig.attackLeft <= 0 then
			self:_walk(rig, 0.1)
		end
	end
end

function EnemyRenderController:_acquireRig(id: number, look): Part
	local rig = table.remove(look.pool)
	if rig == nil then
		local model = look.template:Clone()
		local animator = ModelAnimator.new(model, look.data, look.clips)
		rig = { model = model, animator = animator, look = look, distance = math.huge }
		rig.duration = animator:Play("Walk", true, 0)
		rig.skin = { parts = {}, colors = {} }
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") and part.Transparency < 1 then
				table.insert(rig.skin.parts, part)
				table.insert(rig.skin.colors, part.Color)
			end
		end
	end
	rig.animator.Time = math.random() * rig.duration -- a horde must not step in unison
	return self:_show(id, rig)
end

function EnemyRenderController:_acquireBoss(id: number, look): Part
	local rig = table.remove(look.pool)
	if rig == nil then
		local model = look.template:Clone()
		-- A textured MeshPart ignores Color, so a boss flashes with a Highlight. Bosses are few.
		local flash = Instance.new("Highlight")
		flash.FillColor = Config.HitFx.FlashColor
		flash.FillTransparency = 0
		flash.OutlineTransparency = 1
		flash.DepthMode = Enum.HighlightDepthMode.Occluded
		flash.Enabled = false
		flash.Parent = model
		rig = {
			model = model,
			animator = BossAnimator.new(model, look.clips.Walk, look.scale),
			look = look,
			distance = math.huge,
			skin = { parts = {}, colors = {}, highlight = flash },
		}
	end
	return self:_show(id, rig)
end

-- The damage the party still has to deal to it floats above it.
function EnemyRenderController:_acquireGrave(id: number): Part
	local look = self._grave
	local rig = table.remove(look.pool)
	if rig == nil then
		local model = look.template:Clone()
		local flash = Instance.new("Highlight")
		flash.FillColor = Config.HitFx.FlashColor
		flash.FillTransparency = 0
		flash.OutlineTransparency = 1
		flash.DepthMode = Enum.HighlightDepthMode.Occluded
		flash.Enabled = false
		flash.Parent = model
		local root = model.PrimaryPart
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromOffset(160, 56)
		gui.StudsOffsetWorldSpace = Vector3.new(0, root.Size.Y / 2 + 2, 0)
		gui.AlwaysOnTop = true
		gui.Adornee = root
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = Color3.new(1, 1, 1)
		label.TextStrokeTransparency = 0
		label.Parent = gui
		gui.Parent = root
		rig = {
			model = model,
			animator = { Step = function() end }, -- nothing to animate
			look = look,
			distance = math.huge,
			skin = { parts = {}, colors = {}, highlight = flash },
			aim = GRAVE_FRONT,
			lift = look.lift,
			label = label,
		}
	end
	rig.label.Text = tostring(self._graveLeft[id] or "")
	return self:_show(id, rig)
end

function EnemyRenderController:_show(id: number, rig): Part
	rig.model.Parent = self._folder
	local root = rig.model.PrimaryPart
	self._rigs[root] = rig
	self._skins[root] = rig.skin
	self._parts[id] = root
	if self._frozen then
		self:_frost(root, true) -- it spawned, or came back from the pool, while the others are frozen
	end
	return root
end

function EnemyRenderController:_acquire(id: number, kind: number): Part
	if kind == FINAL then
		return self:_acquireBoss(id, self._final)
	elseif kind == GRAVE then
		return self:_acquireGrave(id)
	elseif kind == MINI then
		return self:_acquireRig(id, self._minis[id % #self._minis + 1])
	elseif kind == SHOOTER_MINI then
		return self:_acquireRig(id, self._shooterMini)
	end
	local look = if kind == SHOOTER then self._shooter else self._looks[id % #self._looks + 1]
	local root = self:_acquireRig(id, look)
	-- A rig comes back from the pool shared with plain chasers, so its tint is set or taken off each time.
	local skin = self._skins[root]
	local angry = kind == RING or kind == RUSH
	if (skin.angry == true) ~= angry then
		skin.angry = angry
		self:_paint(root, false)
	end
	local rig = self._rigs[root]
	rig.runner, rig.from, rig.heading = kind == RUSH, nil, nil
	return root
end

-- The colour a part has while an Hourglass holds its enemy.
local function frostColor(color: Color3): Color3
	return color:Lerp(Config.HitFx.FrozenColor, Config.HitFx.FrozenMix)
end

-- Its own colour, towards red for a set piece's enemy.
local function ownColor(skin, color: Color3): Color3
	return if skin.angry then color:Lerp(Config.Events.Tint, Config.Events.TintMix) else color
end

function EnemyRenderController:_paint(root: Part, white: boolean)
	local skin = self._skins[root]
	if skin.highlight then
		skin.highlight.Enabled = white
	end
	for i, part in skin.parts do
		part.Color = if white
			then Config.HitFx.FlashColor
			elseif skin.frosted then frostColor(ownColor(skin, skin.colors[i]))
			else ownColor(skin, skin.colors[i])
	end
end

-- Tints the enemy blue while it is frozen, or puts its own colours back. A model that a Color cannot paint (a boss, a
-- grave) gets a second, blue Highlight. A white hit flash stays on top and falls back to the right colour.
function EnemyRenderController:_frost(root: Part, on: boolean)
	local skin = self._skins[root]
	if (skin.frosted == true) == on then
		return
	end
	skin.frosted = on
	if skin.highlight then
		if on and skin.frost == nil then
			local frost = Instance.new("Highlight")
			frost.FillColor = Config.HitFx.FrozenColor
			frost.FillTransparency = 0.55
			frost.OutlineTransparency = 1
			frost.DepthMode = Enum.HighlightDepthMode.Occluded
			frost.Parent = skin.highlight.Parent
			skin.frost = frost
		end
		if skin.frost then
			skin.frost.Enabled = on
		end
	end
	if self._flashEnds[root] == nil then
		self:_paint(root, false)
	end
end

function EnemyRenderController:_flash(id: number)
	local root = self._parts[id]
	if root then
		-- Already white: only keep it white longer. A repaint sets every part (up to 50 each) for nothing, and a
		-- blast hits the same enemy through Fired and Killed.
		if self._flashEnds[root] == nil then
			if self._flashLeft <= 0 then
				return -- a blast on 150 enemies flashes only the first FlashPerFrame of them (owner, 2026-12-15)
			end
			self._flashLeft -= 1
			self:_paint(root, true)
		end
		self._flashEnds[root] = os.clock() + Config.HitFx.FlashSeconds
	end
end

function EnemyRenderController:_release(id: number)
	local part = self._parts[id]
	if part == nil then
		return -- a kill can arrive for an enemy that was never drawn
	end
	self._parts[id] = nil
	self._graveLeft[id] = nil
	self:_frost(part, false) -- nor blue
	if self._flashEnds[part] then -- a pooled Part must not come back white
		self._flashEnds[part] = nil
		self:_paint(part, false)
	end
	local rig = self._rigs[part]
	self._rigs[part] = nil
	if rig.attackLeft then
		self:_walk(rig, 0) -- the next enemy to use it starts walking
	end
	rig.model.Parent = nil
	table.insert(rig.look.pool, rig)
end

function EnemyRenderController:_render()
	local interp = self._interp
	local renderTime =
		SnapshotInterpolator.renderTime(self._latestT, self._latestArrival, os.clock(), 1 / Config.Net.TickRate)
	local parts, cframes = self._partList, self._cfList
	local n = interp.count
	local targets = {} -- where models look: the players
	for _, plr in Players:GetPlayers() do
		local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		if root then
			table.insert(targets, root.Position)
		end
	end
	for k = 1, n do
		local id = interp.ids[k]
		local part = self._parts[id] or self:_acquire(id, SnapshotInterpolator.kindOf(interp, id))
		local x, z = SnapshotInterpolator.sample(interp, id, renderTime)
		parts[k] = part
		-- The model's origin is on the ground and its front is -Z.
		local rig = self._rigs[part]
		local at = Vector3.new(x, rig.lift or 0, z)
		local facing, best = nil, math.huge
		for _, target in targets do
			local offset = Vector3.new(target.X - x, 0, target.Z - z)
			if offset.Magnitude < best then
				facing, best = offset, offset.Magnitude
			end
		end
		rig.distance = best
		-- A runner looks the way it first moved, not at the players; a knock back later does not turn it.
		if rig.runner and rig.heading == nil then
			rig.from = rig.from or at
			if (at - rig.from).Magnitude > 1 then
				rig.heading = (at - rig.from).Unit
			end
		end
		local toward = rig.aim or rig.heading or (if best > 0.1 then facing else nil)
		cframes[k] = if toward then CFrame.lookAt(at, at + toward) else CFrame.new(at)
	end
	for k = self._listLen, n + 1, -1 do
		parts[k] = nil
		cframes[k] = nil
	end
	self._listLen = n
	if n > 0 then
		workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- Payload bytes and packets received since the last call, plus the active enemy count.
function EnemyRenderController:TakeStats(): (number, number, number)
	local bytes, packets = self._bytes, self._packets
	self._bytes, self._packets = 0, 0
	return bytes, packets, self._interp.count
end

return EnemyRenderController
