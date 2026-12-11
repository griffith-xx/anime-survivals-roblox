local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local SwingPose = require(ReplicatedStorage.Shared.SwingPose)

-- Katana.rbxm is one MeshPart standing on its grip: the tip is on +Y, the flat faces Z and the edge is on +X.
local PISTOL = ReplicatedStorage.Assets.Weapons.Pistol.Pistol:FindFirstChildWhichIsA("MeshPart")
-- The mesh is 7.2 long (Y), 5.2 high (X) and 1.7 thick (Z), so the barrel is taken to lie along +Y and the grip
-- to hang toward +X. Mapped to: barrel to -Z (forward), grip to -Y (down), thickness to +X.
local GUN_FIX = CFrame.fromMatrix(Vector3.zero, Vector3.new(0, -1, 0), Vector3.new(0, 0, -1), Vector3.new(1, 0, 0))
-- Lance.rbxm is a Model with one MeshPart standing on its grip: the tip is on +Y, like the Katana's.
local LANCE = ReplicatedStorage.Assets.Weapons.Lance:FindFirstChildWhichIsA("MeshPart", true) :: MeshPart
local LANCE_FX = Config.Weapons.Lance.Fx
local KATANA = ReplicatedStorage.Assets.Weapons.Katana.Katana:FindFirstChildWhichIsA("MeshPart")
-- BlueVFX.rbxm and RedVFX.rbxm each hold one invisible part with attachments, particle emitters and a PointLight: the whole
-- look of one orb, made in Studio.
local BLUE_ORB = ReplicatedStorage.Assets.Weapons.Blue.BlueVFX :: BasePart
local RED_ORB = ReplicatedStorage.Assets.Weapons.Red.RedVFX :: BasePart
local PURPLE_ORB = ReplicatedStorage.Assets.Weapons.Purple.PurpleVFX :: BasePart
-- The look settings of each weapon live in its Config/Weapons file, under Fx.
local KATANA_FX = Config.Weapons.Katana.Fx
local GUN_FX = Config.Weapons.Pistol.Fx
local PULSE_FX = Config.Weapons.Blue.Fx
local BOLT_FX = Config.Weapons.Red.Fx
local PURPLE_FX = Config.Weapons.Purple.Fx
local ORB_FADE = 2 -- seconds the last particles of a stopped orb need; the longest emitter lifetime is 1.5
local WIND_GRACE = 2 -- seconds past its length a Purple wind-up waits for the blast before it is cleared away
local LAY_FLAT = CFrame.Angles(-math.pi / 2, 0, 0) -- tip forward, flat to the camera above
local HILT_GAP = 3 -- studs from the middle of the player to the end of the grip
local HOVER = 2 -- studs above the middle of the player, to give a leaning cut room above the ground
local RANDOM = Random.new() -- only how a cut looks: what it hits is the server's

-- Placeholder look: one thin neon line from the player to each target. A weapon with an arc is a katana instead,
-- which floats by its player and sweeps from side to side.
local WeaponFxController = Owl.CreateController({
	Name = "WeaponFxController",
})

function WeaponFxController:OwlInit()
	self.WeaponService = Owl.GetService("WeaponService")
	self.RunDirectorService = Owl.GetService("RunDirectorService")
	self._katanas = {} -- Player -> its katana, from the first swing on
	self._guns = {} -- Player -> its pistol, from the first shot on
	self._lances = {} -- Player -> its lance, from the first thrust on
	self._pulses = {} -- Blue pulses still turning
	self._bolts = {} -- Red bolts still flying
	self._winds = {} -- UserId -> Purple wind-up in progress: { player, blue, red, purple, born, seconds }
	self._blasts = {} -- Purple blasts still growing: { held, born, from, to }
	self._running = false
end

-- How each weapon is drawn when the server says it fired, by weapon id: (self, folder, flat, swing, area, again).
-- `swing` is the weapon's own extra data: the katana's cut, Red's { dx, dz, length }. A weapon not listed here gets
-- placeholder neon lines (_lines).
local DRAW: { [string]: (any, Folder, { number }, { number }?, number?, boolean?) -> () } = {
	Purple = function(self, folder, flat, _, area)
		self:_boom(folder, flat, area or 0)
	end,
	Red = function(self, folder, flat, swing)
		if swing then
			self:_bolt(folder, flat, swing)
		end
	end,
	Katana = function(self, _, flat, swing)
		if swing then
			self:_swing(flat[1], swing[1], swing[2], swing[3])
		end
	end,
	Pistol = function(self, folder, flat, _, area)
		self:_shoot(folder, flat, area or 0)
	end,
	Blue = function(self, folder, flat, _, area, again)
		if not again then
			self:_pulse(folder, flat, area or 0)
		end
	end,
	Lightning = function(self, folder, flat, swing, area)
		self:_strike(folder, flat, if swing then swing[1] else 0, area or 0)
	end,
	Lance = function(self, _, flat, swing)
		if swing then
			self:_thrust(flat[1], swing[1], swing[2], swing[3])
		end
	end,
}

local function neonPart(folder: Folder, color: Color3, size: Vector3, cframe: CFrame): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Size = size
	part.CFrame = cframe
	part.Parent = folder
	return part
end

-- Placeholder look of a weapon with no entry in DRAW: one thin neon line from the player to each target.
function WeaponFxController:_lines(folder: Folder, flat: { number })
	local from = Vector3.new(flat[2], Config.Enemy.Y, flat[3])
	for k = 4, #flat, 4 do
		local to = Vector3.new(flat[k + 1], Config.Enemy.Y, flat[k + 2])
		local line = Instance.new("Part")
		line.Anchored = true
		line.CanCollide = false
		line.CanQuery = false
		line.CanTouch = false
		line.CastShadow = false
		line.Material = Enum.Material.Neon
		line.Color = Color3.fromRGB(255, 240, 120)
		line.Size = Vector3.new(0.2, 0.2, (to - from).Magnitude)
		line.CFrame = CFrame.lookAt((from + to) / 2, to)
		line.Parent = folder
		Debris:AddItem(line, Config.WeaponFxSeconds)
	end
end

-- Lightning: for each of the first `count` entries (the weapon's own targets; the rest were hurt by the splash) one
-- flipbook strike plays on the enemy, with a flat flash the size of the splash. The strike is one particle from a
-- ParticleEmitter whose texture is a sheet of lightning frames; it faces the camera by itself.
function WeaponFxController:_strike(folder: Folder, flat: { number }, count: number, splash: number)
	local fx = Config.Weapons.Lightning.Fx
	local seconds = fx.Frames / fx.Framerate
	if flat[1] == Players.LocalPlayer.UserId then
		self:_play("Lightning")
	end
	for k = 4, math.min(#flat, 3 + 4 * count), 4 do
		local ground = Vector3.new(flat[k + 1], 0, flat[k + 2])
		-- The bolt fills its cell from top to bottom, so the middle of the particle is half its size above the ground.
		local holder = Instance.new("Part")
		holder.Anchored = true
		holder.Transparency = 1
		holder.CanCollide, holder.CanQuery, holder.CanTouch, holder.CastShadow = false, false, false, false
		holder.Size = Vector3.one
		holder.Position = ground + Vector3.new(0, fx.Size / 2, 0)
		local emitter = Instance.new("ParticleEmitter")
		emitter.Texture = fx.Texture
		emitter.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid8x8
		emitter.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
		emitter.FlipbookFramerate = NumberRange.new(fx.Framerate)
		emitter.Lifetime = NumberRange.new(seconds)
		emitter.Size = NumberSequence.new(fx.Size)
		emitter.Color = ColorSequence.new(fx.Color)
		emitter.LightEmission = fx.LightEmission
		emitter.Speed = NumberRange.new(0)
		emitter.Rate = 0
		emitter.Parent = holder
		holder.Parent = folder
		emitter:Emit(1)
		Debris:AddItem(holder, seconds + 0.1)
		if splash > 0 then
			local flash = neonPart(
				folder,
				fx.FlashColor,
				Vector3.new(0.2, splash * 2 * fx.FlashScale, splash * 2 * fx.FlashScale),
				CFrame.new(ground + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			)
			flash.Shape = Enum.PartType.Cylinder
			flash.Transparency = fx.FlashTransparency
			TweenService:Create(flash, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Transparency = 1 }):Play()
			Debris:AddItem(flash, seconds)
		end
	end
end

-- Lance: the spear floats by its player pointing the way they face. A thrust (from the server, with the lane's
-- direction and length) jabs it out along the lane, slides it onto the centre line, and brings it back.
function WeaponFxController:_thrust(userId: number, dx: number, dz: number, range: number)
	local player = Players:GetPlayerByUserId(userId)
	if not (player and player.Character) then
		return
	end
	local lance = self._lances[player]
	if not lance then
		local part = LANCE:Clone()
		part.Anchored = true
		part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
		part.Size = part.Size * (LANCE_FX.Length / part.Size.Y)
		-- A ribbon behind the tip, switched on only while it jabs: two attachments on either side of the tip.
		local left, right = Instance.new("Attachment"), Instance.new("Attachment")
		left.Position = Vector3.new(-LANCE_FX.TrailWidth / 2, LANCE_FX.Length / 2, 0)
		right.Position = Vector3.new(LANCE_FX.TrailWidth / 2, LANCE_FX.Length / 2, 0)
		left.Parent, right.Parent = part, part
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = left, right
		trail.Lifetime = LANCE_FX.TrailSeconds
		trail.Color = ColorSequence.new(LANCE_FX.TrailColorStart, LANCE_FX.TrailColorEnd)
		trail.Transparency = NumberSequence.new(0.2, 1)
		trail.LightEmission = LANCE_FX.TrailEmission
		trail.Enabled = false
		trail.Parent = part
		lance = { model = part, trail = trail, view = Vector3.new(dx, 0, dz) }
		self._lances[player] = lance
	end
	lance.thrust = { born = os.clock(), range = range, dir = Vector3.new(dx, 0, dz) }
	if player == Players.LocalPlayer then
		self:_play("Lance")
	end
end

-- Put away while the run is not going or the player is down, like the katana and the pistol.
function WeaponFxController:_poseLance(folder: Folder, player: Player, lance, now: number)
	local body = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not (self._running and body) or player:GetAttribute("Down") then
		lance.model.Parent = nil
		lance.trail.Enabled = false
		lance.last = nil
		return
	end
	local cfg = LANCE_FX
	local thrust = lance.thrust
	local forward, slid = 0, 0 -- studs the spear has jabbed out, and how far (0 to 1) it has slid onto the centre line
	if thrust then
		local t = now - thrust.born
		local reach = math.max(0, thrust.range - cfg.Length / 2)
		local share
		if t < cfg.OutSeconds then
			share = 1 - (1 - t / cfg.OutSeconds) ^ 2
		elseif t < cfg.OutSeconds + cfg.HoldSeconds then
			share = 1
		elseif t < cfg.OutSeconds + cfg.HoldSeconds + cfg.BackSeconds then
			share = 1 - (t - cfg.OutSeconds - cfg.HoldSeconds) / cfg.BackSeconds
		else
			lance.thrust = nil
		end
		if share then
			forward, slid = reach * share, share
			lance.view = thrust.dir
		end
	end
	if not lance.thrust then
		-- Floating: turn toward the way the character faces, easing by the share of the way that fits this frame.
		local look = body.CFrame.LookVector
		local wanted = math.atan2(look.Z, look.X)
		local angle = math.atan2(lance.view.Z, lance.view.X)
		local turn = (wanted - angle + math.pi) % (2 * math.pi) - math.pi
		angle += turn * (1 - math.exp(-cfg.TurnSpeed * (if lance.last then now - lance.last else math.huge)))
		lance.view = Vector3.new(math.cos(angle), 0, math.sin(angle))
	end
	lance.last = now
	local right = lance.view:Cross(Vector3.yAxis)
	local bob = cfg.Bob * math.sin(now / cfg.BobSeconds * 2 * math.pi)
	local at = body.Position
		+ right * cfg.Side * (1 - slid)
		+ lance.view * forward
		+ Vector3.new(0, cfg.Hover + bob * (1 - slid), 0)
	lance.model.CFrame = CFrame.lookAt(at, at + lance.view) * LAY_FLAT
	lance.trail.Enabled = lance.thrust ~= nil
	lance.model.Parent = folder
end

-- Plays a weapon's sound, at a slightly random pitch when its Sound has a PitchSpread.
function WeaponFxController:_play(weaponId: string)
	local sound, spread = self._sounds[weaponId], Config.Weapons[weaponId].Sound.PitchSpread
	if spread then
		sound.PlaybackSpeed = 1 + (math.random() * 2 - 1) * spread
	end
	sound:Play()
end

function WeaponFxController:OwlStart()
	local folder = Instance.new("Folder")
	folder.Name = "WeaponFx"
	folder.Parent = workspace

	-- One Sound for each weapon that has a `Sound` in its Config/Weapons file.
	self._sounds = {}
	for id, def in Config.Weapons do
		if def.Sound then
			local sound = Instance.new("Sound")
			sound.SoundId = def.Sound.Id
			sound.Volume = def.Sound.Volume or Config.Sound.Volume
			sound.Parent = SoundService
			self._sounds[id] = sound
		end
	end
	self._shotSoundAt = -math.huge -- when the pistol sound last played

	self.WeaponService.Charge:Connect(function(userId: number, seconds: number)
		self:_charge(folder, userId, seconds)
	end)
	self.WeaponService.Fired:Connect(
		function(flat: { number }, swing: { number }?, weaponId: string, area: number?, again: boolean?)
			local draw = DRAW[weaponId]
			if draw then
				draw(self, folder, flat, swing, area, again)
			else
				self:_lines(folder, flat)
			end
		end
	)

	self.RunDirectorService.State:Observe(function(state: string)
		self._running = state == "Running"
	end)

	-- OnRender is one-shot unless it has an Interval; 0 runs it every frame.
	Owl.Util.Scheduler:OnRender(function()
		local now = os.clock()
		for player, katana in self._katanas do
			if player.Parent then
				self:_pose(folder, player, katana, now)
			else
				katana.blade:Destroy()
				self._katanas[player] = nil
			end
		end
		for player, gun in self._guns do
			if player.Parent then
				self:_poseGun(folder, player, gun, now)
			else
				gun.model:Destroy()
				self._guns[player] = nil
			end
		end
		for player, lance in self._lances do
			if player.Parent then
				self:_poseLance(folder, player, lance, now)
			else
				lance.model:Destroy()
				self._lances[player] = nil
			end
		end
		self:_spin(now)
		self:_fly(now)
		self:_wind(folder, now)
		self:_grow(now)
	end, { Interval = 0 })
end

local function newKatana()
	local blade = KATANA:Clone()
	blade.Anchored = true
	blade.CanCollide, blade.CanQuery, blade.CanTouch, blade.CastShadow = false, false, false, false
	local inner, tip = Instance.new("Attachment"), Instance.new("Attachment")
	inner.Parent, tip.Parent = blade, blade
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = inner, tip
	trail.Lifetime = KATANA_FX.TrailSeconds
	trail.Color = ColorSequence.new(KATANA_FX.TrailColorStart, KATANA_FX.TrailColorEnd)
	trail.Transparency = NumberSequence.new(0.35, 1)
	trail.LightEmission = KATANA_FX.TrailEmission
	trail.Enabled = false
	trail.Parent = blade
	return { blade = blade, inner = inner, tip = tip, trail = trail }
end

-- The blade keeps its size (KATANA_FX.BladeLength), but the slash it leaves goes out to the hit range, so the
-- sweep still covers what the server damaged. A level-up or Reach changes the range, not the blade.
local function fit(katana, range: number)
	local length = KATANA_FX.BladeLength
	katana.reach = HILT_GAP + length / 2 -- from the player to the middle of the blade
	katana.blade.Size = KATANA.Size * (length / KATANA.Size.Y)
	katana.inner.Position = Vector3.new(0, range * 0.4 - katana.reach, 0)
	katana.tip.Position = Vector3.new(0, range - katana.reach, 0)
end

-- shortcut: the katana is the only weapon with an arc, send the weapon id once there is a second one.
function WeaponFxController:_swing(userId: number, aim: number, range: number, arc: number)
	local player = Players:GetPlayerByUserId(userId)
	local body = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not body then
		return
	end
	local half = math.rad(arc) / 2
	local katana = self._katanas[player]
	local side = if katana then -katana.swing.side else 1
	if not katana then
		katana = newKatana()
		katana.angle, katana.roll = aim - side * half, SwingPose.rollFor(side)
		katana.lift, katana.bank, katana.lean = 0, 0, 0
		self._katanas[player] = katana
	end
	fit(katana, range)
	-- Never the same kind of cut twice in a row: lean - 1 is -1 falling, 0 level or 1 rising.
	katana.lean = (katana.lean + RANDOM:NextInteger(1, 2)) % 3
	local cfg = KATANA_FX
	-- The ground's top is at y = 0, as the enemy and gem heights assume.
	local wanted = math.rad(RANDOM:NextNumber(cfg.BankMin, cfg.BankMax))
	local tilt = SwingPose.tilt(wanted, body.Position.Y + HOVER, range)
	katana.swing = {
		born = os.clock(),
		from = katana.angle,
		fromRoll = katana.roll,
		fromLift = katana.lift,
		fromBank = katana.bank,
		aim = aim,
		half = half,
		side = side,
		before = math.rad(RANDOM:NextNumber(cfg.OvershootMin, cfg.OvershootMax)),
		after = math.rad(RANDOM:NextNumber(cfg.OvershootMin, cfg.OvershootMax)),
		bank = (katana.lean - 1) * side * tilt,
	}
end

-- The katana stays with its player. It is put away while the run is not going or the player is down.
function WeaponFxController:_pose(folder: Folder, player: Player, katana, now: number)
	local character = player.Character
	local body = character and character:FindFirstChild("HumanoidRootPart")
	if not (self._running and body) or player:GetAttribute("Down") then
		katana.blade.Parent = nil
		return
	end
	local angle, roll, lift, bank, sweeping = SwingPose.at(KATANA_FX, katana.swing, now)
	if sweeping and not katana.trail.Enabled then
		-- The slash starts where the trail is switched on, so the first frame of a cut is drawn at its very start,
		-- however late that frame is.
		katana.swing.born = now - KATANA_FX.WindUp
		angle, roll, lift, bank = SwingPose.at(KATANA_FX, katana.swing, now)
		-- The server only sends a swing that hit something, so every cut has the hit sound.
		if player == Players.LocalPlayer then
			self:_play("Katana")
		end
	end
	katana.angle, katana.roll, katana.lift, katana.bank = angle, roll, lift, bank
	local aim = katana.swing.aim
	local at = body.Position + Vector3.new(0, HOVER + lift, 0)
	-- The angle turns in a plane that leans about the aim, which is what makes a cut diagonal.
	local facing = CFrame.lookAt(at, at + Vector3.new(math.cos(aim), 0, math.sin(aim)))
		* CFrame.Angles(0, 0, bank)
		* CFrame.Angles(0, aim - angle, 0)
	local nod = CFrame.Angles(math.atan2(lift, katana.reach), 0, 0) -- the tip leads the blade up and down
	katana.blade.CFrame = facing * CFrame.new(0, 0, -katana.reach) * nod * CFrame.Angles(0, 0, roll) * LAY_FLAT
	katana.trail.Enabled = sweeping
	katana.blade.Parent = folder
end

-- Pistol.rbxm is one MeshPart like the Katana. GUN_FIX turns its mesh so the barrel points along -Z, the way
-- CFrame.lookAt aims; it has to be set by looking at the model in game.
local function newGun(dir: Vector3)
	local part = PISTOL:Clone()
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	local size = part.Size
	part.Size = size * (GUN_FX.Length / math.max(size.X, size.Y, size.Z))
	-- dir is where the last shot went; view is where the gun points now and turns toward dir a little each frame.
	return { model = part, dir = dir, view = dir }
end

-- One orb: a copy of the part in BlueVFX.rbxm or RedVFX.rbxm, scaled by `cfg.Scale` and put where it is wanted, with a
-- ribbon trail behind it (`cfg.Trail`). Its emitters, light and trail start at once.
local function newOrb(source: BasePart, cfg, position: Vector3): BasePart
	local orb = source:Clone()
	local scale = cfg.Scale
	if scale ~= 1 then
		-- Only a Model can ScaleTo; it grows the part, attachments and emitters (size and speed) but not a light's range.
		local holder = Instance.new("Model")
		orb.Parent = holder
		holder:ScaleTo(scale)
		orb.Parent = nil
		holder:Destroy()
		for _, light in orb:GetDescendants() do
			if light:IsA("Light") then
				light.Range *= scale
			end
		end
	end
	orb.Anchored = true
	orb.CanCollide, orb.CanQuery, orb.CanTouch, orb.CastShadow = false, false, false, false
	orb.Position = position
	-- The ribbon faces the camera, so its two ends (one above and one below the orb) give its width from any angle.
	local trail = cfg.Trail
	if trail then -- Purple's orb has none
		local top, bottom = Instance.new("Attachment"), Instance.new("Attachment")
		top.Position = Vector3.new(0, trail.Width * scale / 2, 0)
		bottom.Position = -top.Position
		top.Parent, bottom.Parent = orb, orb
		local ribbon = Instance.new("Trail")
		ribbon.Attachment0, ribbon.Attachment1 = top, bottom
		ribbon.FaceCamera = true
		ribbon.Color = ColorSequence.new(trail.Color)
		ribbon.LightEmission = trail.LightEmission
		ribbon.Transparency = NumberSequence.new(0.1, 1)
		ribbon.WidthScale = NumberSequence.new(1, 0)
		ribbon.Lifetime = trail.Seconds
		ribbon.Parent = orb
	end
	return orb
end

-- Stops an orb's emitters, light and trail and lets the last particles fade before it goes.
local function stopOrb(orb: BasePart)
	for _, child in orb:GetDescendants() do
		if child:IsA("ParticleEmitter") or child:IsA("Light") or child:IsA("Trail") then
			child.Enabled = false
		end
	end
	Debris:AddItem(orb, ORB_FADE)
end

-- A Purple orb kept in a Model so that ScaleTo can resize it every frame: it grows the part, its attachments and its
-- emitters, but not a light's range, which is scaled here (60 studs is the most a light can have).
local function holdOrb(orb: BasePart, parent: Instance)
	local model = Instance.new("Model")
	orb.Parent = model
	model.Parent = parent
	local light = orb:FindFirstChildWhichIsA("Light")
	return { model = model, part = orb, light = light, lightRange = if light then light.Range else 0, scale = 1 }
end

local function setScale(held, scale: number)
	held.scale = scale
	held.model:ScaleTo(scale)
	if held.light then
		held.light.Range = math.min(60, held.lightRange * scale)
	end
end

local function stopHeld(held)
	stopOrb(held.part)
	Debris:AddItem(held.model, ORB_FADE)
end

-- Purple's wind-up, for any player (the party sees it): a Blue orb and a Red orb above the head come together, and
-- when they meet a Purple orb takes their place and grows until the blast. It follows the player's root part.
function WeaponFxController:_charge(folder: Folder, userId: number, seconds: number)
	self:_endWind(userId)
	local player = Players:GetPlayerByUserId(userId)
	local root = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not (player and root) then
		return
	end
	local at = root.Position + Vector3.new(0, PURPLE_FX.Height, 0)
	-- Red keeps its own trail but is drawn at Blue's size, so the two meet as equals (its bolt is half that size).
	local redLook = { Scale = PULSE_FX.Scale, Trail = BOLT_FX.Trail }
	local blue, red = newOrb(BLUE_ORB, PULSE_FX, at), newOrb(RED_ORB, redLook, at)
	blue.Parent, red.Parent = folder, folder
	self._winds[userId] = { player = player, blue = blue, red = red, born = os.clock(), seconds = seconds }
end

-- Clears away a wind-up whose orbs are still up.
function WeaponFxController:_endWind(userId: number)
	local wind = self._winds[userId]
	if wind == nil then
		return
	end
	if wind.blue then
		stopOrb(wind.blue)
		stopOrb(wind.red)
	end
	if wind.purple then
		stopHeld(wind.purple)
	end
	self._winds[userId] = nil
end

function WeaponFxController:_wind(folder: Folder, now: number)
	local fx = PURPLE_FX
	for userId, wind in self._winds do
		local player = wind.player
		local root = player.Parent and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local age = now - wind.born
		-- The blast never came (the player is gone or down, or the run ended): clear the wind-up away.
		if not root or age > wind.seconds + WIND_GRACE then
			self:_endWind(userId)
			continue
		end
		local at = root.Position + Vector3.new(0, fx.Height, 0)
		local share = math.min(age / wind.seconds, 1)
		if share < fx.MeetShare then
			local u = share / fx.MeetShare
			local gap = fx.Apart * (1 - u * u * (3 - 2 * u)) -- slow at both ends
			wind.blue.Position = at - Vector3.new(gap, 0, 0)
			wind.red.Position = at + Vector3.new(gap, 0, 0)
		else
			if wind.blue then
				stopOrb(wind.blue)
				stopOrb(wind.red)
				wind.blue, wind.red = nil, nil
				wind.purple = holdOrb(newOrb(PURPLE_ORB, fx, at), folder)
			end
			local grown = (share - fx.MeetShare) / (1 - fx.MeetShare)
			setScale(wind.purple, fx.GrowFrom + (1 - fx.GrowFrom) * grown)
			wind.purple.part.Position = at
		end
	end
end

-- The whole screen goes purple at the blast and fades back, for every player of the run.
function WeaponFxController:_flash()
	local fx = PURPLE_FX
	if self._flash_frame == nil then
		local gui = Instance.new("ScreenGui")
		gui.Name = "PurpleFlash"
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		local frame = Instance.new("Frame")
		frame.Size = UDim2.fromScale(1, 1)
		frame.BorderSizePixel = 0
		frame.Parent = gui
		self._flash_frame = frame
	end
	local frame = self._flash_frame
	frame.BackgroundColor3 = fx.FlashColor
	frame.BackgroundTransparency = fx.FlashTransparency
	TweenService:Create(
		frame,
		TweenInfo.new(fx.FlashSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ BackgroundTransparency = 1 }
	):Play()
end

-- The blast: the Purple orb of the shooter's wind-up (or a new one, if this client saw none) drops to the middle of the
-- circle and grows until it reaches it. The server already hit everything within the radius; this is a look only.
function WeaponFxController:_boom(folder: Folder, flat: { number }, radius: number)
	local fx = PURPLE_FX
	local at = Vector3.new(flat[2], Config.Enemy.Y, flat[3])
	local wind = self._winds[flat[1]]
	local held
	if wind and wind.purple then
		held = wind.purple
		self._winds[flat[1]] = nil
	else
		self:_endWind(flat[1])
		held = holdOrb(newOrb(PURPLE_ORB, fx, at), folder)
	end
	held.part.Position = at
	self:_flash()
	if flat[1] == Players.LocalPlayer.UserId then
		self:_play("Purple")
	end
	table.insert(self._blasts, { held = held, born = os.clock(), from = held.scale, to = radius / fx.OrbReach })
end

-- Grows each blast over BlastSeconds, fast at first; then its emitters stop and the last particles fade.
function WeaponFxController:_grow(now: number)
	local fx = PURPLE_FX
	for n = #self._blasts, 1, -1 do
		local blast = self._blasts[n]
		local t = math.min((now - blast.born) / fx.BlastSeconds, 1)
		setScale(blast.held, blast.from + (blast.to - blast.from) * (1 - (1 - t) ^ 2))
		if t >= 1 then
			stopHeld(blast.held)
			table.remove(self._blasts, n)
		end
	end
end

-- Blue is a few glowing orbs turning around the player at the edge of the radius for PulseFx.Seconds. It is a look
-- only: the server hits everyone within the radius every round while it turns, and an orb does not hit what it passes.
-- The owner hears the pulse, once.
function WeaponFxController:_pulse(folder: Folder, flat: { number }, radius: number)
	local cfg = PULSE_FX
	local orbs = table.create(cfg.Count)
	for i = 1, cfg.Count do
		local angle = 2 * math.pi * i / cfg.Count
		local orb = newOrb(
			BLUE_ORB,
			cfg,
			Vector3.new(flat[2] + math.cos(angle) * radius, Config.Enemy.Y, flat[3] + math.sin(angle) * radius)
		)
		orb.Parent = folder
		orbs[i] = orb
	end
	table.insert(self._pulses, {
		player = Players:GetPlayerByUserId(flat[1]),
		orbs = orbs,
		radius = radius,
		born = os.clock(),
		x = flat[2],
		z = flat[3],
	})
	if flat[1] == Players.LocalPlayer.UserId then
		self:_play("Blue")
	end
end

-- Red is one orb of the same kind, smaller, flying from the player along the shot ({ dx, dz, length } in the swing
-- slot) to its end. It is a look only: the server already hit everything in the lane. The owner hears the bolt, once.
function WeaponFxController:_bolt(folder: Folder, flat: { number }, shot: { number })
	local orb = newOrb(RED_ORB, BOLT_FX, Vector3.new(flat[2], Config.Enemy.Y, flat[3]))
	orb.Parent = folder
	table.insert(self._bolts, {
		orb = orb,
		x = flat[2],
		z = flat[3],
		dx = shot[1],
		dz = shot[2],
		length = shot[3],
		born = os.clock(),
	})
	if flat[1] == Players.LocalPlayer.UserId then
		self:_play("Red")
	end
end

-- Moves each bolt on; at the end of its lane it stops.
function WeaponFxController:_fly(now: number)
	local speed = BOLT_FX.Speed
	for n = #self._bolts, 1, -1 do
		local bolt = self._bolts[n]
		local travelled = math.min((now - bolt.born) * speed, bolt.length)
		bolt.orb.Position = Vector3.new(bolt.x + bolt.dx * travelled, Config.Enemy.Y, bolt.z + bolt.dz * travelled)
		if travelled >= bolt.length then
			stopOrb(bolt.orb)
			table.remove(self._bolts, n)
		end
	end
end

-- Turns each pulse's orbs around its player. When time is up the emitters stop and the last particles fade.
function WeaponFxController:_spin(now: number)
	local cfg = PULSE_FX
	for n = #self._pulses, 1, -1 do
		local pulse = self._pulses[n]
		local t = (now - pulse.born) / cfg.Seconds
		if t >= 1 then
			for _, orb in pulse.orbs do
				stopOrb(orb)
			end
			table.remove(self._pulses, n)
		else
			local root = pulse.player
				and pulse.player.Character
				and pulse.player.Character:FindFirstChild("HumanoidRootPart")
			if root then
				pulse.x, pulse.z = root.Position.X, root.Position.Z
			end
			for i, orb in pulse.orbs do
				local angle = 2 * math.pi * (cfg.Turns * t + i / #pulse.orbs)
				orb.Position = Vector3.new(
					pulse.x + math.cos(angle) * pulse.radius,
					Config.Enemy.Y,
					pulse.z + math.sin(angle) * pulse.radius
				)
			end
		end
	end
end

-- A gun floats at its player's right, turned toward the last target, and each shot is a bullet flying to it.
function WeaponFxController:_shoot(folder: Folder, flat: { number }, splash: number)
	local player = Players:GetPlayerByUserId(flat[1])
	local body = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not body then
		return
	end
	local first = Vector3.new(flat[5] - flat[2], 0, flat[6] - flat[3])
	local gun = self._guns[player]
	if not gun then
		gun = newGun(if first.Magnitude > 0 then first.Unit else Vector3.new(0, 0, -1))
		self._guns[player] = gun
	elseif first.Magnitude > 0 then
		gun.dir = first.Unit
	end
	-- Bullets leave from where the barrel is drawn now, not from where it is turning to.
	-- The pistol fires so often that a sound for every shot is too much, so one plays at most every PistolGap seconds.
	if player == Players.LocalPlayer and os.clock() - self._shotSoundAt >= Config.Weapons.Pistol.Sound.Gap then
		self._shotSoundAt = os.clock()
		self:_play("Pistol")
	end
	local from = (gun.at or body.Position + Vector3.new(0, GUN_FX.Hover, 0)) + gun.view * GUN_FX.Length / 2
	-- The first Targets entries are the shot's own; the rest are hurt by the splash and get no bullet.
	local width = splash * GUN_FX.BulletWidthPerSplash
	for k = 4, math.min(#flat, 3 + 4 * Config.Weapons.Pistol.Targets), 4 do
		local to = Vector3.new(flat[k + 1], Config.Enemy.Y, flat[k + 2])
		local bullet = Instance.new("Part")
		bullet.Anchored = true
		bullet.CanCollide, bullet.CanQuery, bullet.CanTouch, bullet.CastShadow = false, false, false, false
		bullet.Material = Enum.Material.Neon
		bullet.Color = GUN_FX.BulletColor
		bullet.Size = Vector3.new(width, width, GUN_FX.BulletLength)
		bullet.CFrame = CFrame.lookAt(from, to)
		bullet.Parent = folder
		local seconds = (to - from).Magnitude / GUN_FX.BulletSpeed
		TweenService:Create(
			bullet,
			TweenInfo.new(seconds, Enum.EasingStyle.Linear),
			{ CFrame = CFrame.lookAt(to, to + (to - from)) }
		):Play()
		Debris:AddItem(bullet, seconds)
	end
end

-- Put away while the run is not going or the player is down, like the katana.
function WeaponFxController:_poseGun(folder: Folder, player: Player, gun, now: number)
	local character = player.Character
	local body = character and character:FindFirstChild("HumanoidRootPart")
	if not (self._running and body) or player:GetAttribute("Down") then
		gun.model.Parent = nil
		gun.last = nil
		return
	end
	-- The target changes with every shot, so a TweenService tween would restart each time; easing the angle
	-- toward it by the share of the way that fits this frame stays smooth however often it changes.
	local cfg = GUN_FX
	local angle = math.atan2(gun.view.Z, gun.view.X)
	local wanted = math.atan2(gun.dir.Z, gun.dir.X)
	local turn = (wanted - angle + math.pi) % (2 * math.pi) - math.pi
	angle += turn * (1 - math.exp(-cfg.TurnSpeed * (if gun.last then now - gun.last else math.huge)))
	gun.last = now
	gun.view = Vector3.new(math.cos(angle), 0, math.sin(angle))
	local right = gun.view:Cross(Vector3.yAxis)
	local bob = cfg.Bob * math.sin(now / cfg.BobSeconds * 2 * math.pi)
	local at = body.Position + right * cfg.Side + Vector3.new(0, cfg.Hover + bob, 0)
	gun.at = at
	gun.model.CFrame = CFrame.lookAt(at, at + gun.view) * GUN_FIX
	gun.model.Parent = folder
end

return WeaponFxController
