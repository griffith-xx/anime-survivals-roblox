local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Boomerang = require(ReplicatedStorage.Shared.Boomerang)
local Config = require(ReplicatedStorage.Shared.Config)
local SwingPose = require(ReplicatedStorage.Shared.SwingPose)

-- A renamed or removed model must not stop this whole controller when it is required: only that weapon is not drawn.
local function weaponAsset(...: string): Instance?
	local at: Instance? = ReplicatedStorage:FindFirstChild("Assets")
	at = at and at:FindFirstChild("Weapons")
	for _, name in { ... } do
		at = at and at:FindFirstChild(name)
	end
	return at
end
local function meshOf(inst: Instance?): MeshPart?
	return inst and inst:FindFirstChildWhichIsA("MeshPart", true)
end

-- Katana.rbxm is one MeshPart standing on its grip: the tip is on +Y, the flat faces Z and the edge is on +X.
local PISTOL = meshOf(weaponAsset("Pistol", "Pistol"))
-- The mesh is 7.2 long (Y), 5.2 high (X) and 1.7 thick (Z), so the barrel is taken to lie along +Y and the grip
-- to hang toward +X. Mapped to: barrel to -Z (forward), grip to -Y (down), thickness to +X.
local GUN_FIX = CFrame.fromMatrix(Vector3.zero, Vector3.new(0, -1, 0), Vector3.new(0, 0, -1), Vector3.new(1, 0, 0))
-- Cannon.rbxm is one MeshPart like the Pistol's (3.9 long on Y, 1.9 on X, 0.9 thick), so it is drawn with GUN_FIX too; if it
-- comes out upside down in game, the grip is on -X and it needs its own fix.
local CANNON = meshOf(weaponAsset("Cannon", "Cannon"))
local KATANA = meshOf(weaponAsset("Katana", "Katana"))
-- BlueVFX.rbxm and RedVFX.rbxm each hold one invisible part with attachments, particle emitters and a PointLight: the whole
-- look of one orb, made in Studio.
local BLUE_ORB = weaponAsset("Blue", "BlueVFX") :: BasePart
local RED_ORB = weaponAsset("Red", "RedVFX") :: BasePart
local PURPLE_ORB = weaponAsset("Purple", "PurpleVFX") :: BasePart
-- Gale_Ring.rbxm is one MeshPart standing up (thin along Z), so it is laid flat to fly. Seal.rbxm is one MeshPart,
-- already lying the right way up.
local GALE = meshOf(weaponAsset("Gale_Ring")) :: MeshPart
local SEAL = meshOf(weaponAsset("Seal")) :: MeshPart
-- Each is one MeshPart standing on its grip, the tip on +Y, like the Katana. The tag stands on its short side, face to +Z.
local KUNAI = meshOf(weaponAsset("KunaiFan")) :: MeshPart
local TAG = meshOf(weaponAsset("BlastTag")) :: MeshPart
-- Particle textures that ship with Roblox.
local FIRE = "rbxasset://textures/particles/fire_main.dds"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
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
	self._pulses = {} -- Blue pulses still turning
	self._bolts = {} -- Red bolts still flying
	self._winds = {} -- UserId -> Purple wind-up in progress: { player, blue, red, purple, born, seconds }
	self._blasts = {} -- Purple blasts still growing: { held, born, from, to }
	self._running = false
	self._marks = {} -- Seals and fire patches on the ground
	self._rings = {} -- Gale Rings in the air
	self._kunai = {} -- Kunai in flight: { part, x, z, dx, dz, length, born }
	self._cannon = {} -- Cannon bullets in flight, the same fields as a kunai
	self._cannonFree = {} -- bullets that have landed, kept to be used again (a stream makes many a second)
	self._sweeps = {} -- Whip swing planes still playing: { plane, picture, born, seconds, grid }
	self._paused = false
	self._time = 0 -- seconds that stand still while the run is paused, as the server's zones do
end

-- How each weapon is drawn when the server says it fired, by weapon id: (self, folder, flat, swing, area, again).
-- `swing` is the weapon's own extra data: the katana's cut, Red's { dx, dz, length }. A weapon not listed here gets
-- placeholder neon lines (_lines).
local DRAW: { [string]: (any, Folder, { number }, { number }?, number?, boolean?) -> () } = {
	Flame = function() end, -- the Flame pickup (PickupService) has its own fire; no hit lines (owner, 2026-12-18)
	Purple = function(self, folder, flat, _, area)
		self:_boom(folder, flat, area or 0)
	end,
	Red = function(self, folder, flat, swing, area)
		if swing then
			self:_bolt(folder, flat, swing, area or 0)
		end
	end,
	Katana = function(self, _, flat, swing)
		if swing then
			self:_swing(flat[1], swing[1], swing[2], swing[3])
		end
	end,
	Pistol = function(self, folder, flat, swing, area)
		self:_shoot(folder, flat, area or 0, if swing then swing[1] else 1)
	end,
	Blue = function(self, folder, flat, _, area, again)
		if not again then
			self:_pulse(folder, flat, area or 0)
		end
	end,
	Lightning = function(self, folder, flat, swing, area)
		self:_strike(folder, flat, if swing then swing[1] else 0, area or 0)
	end,
	Whip = function(self, folder, flat, swing)
		if swing then
			self:_lash(folder, flat, swing, Config.Weapons.Whip.Fx.Swing)
			if flat[1] == Players.LocalPlayer.UserId then
				self:_play("Whip")
			end
		end
	end,
	-- No swing slot: it cuts the whole circle round the player, `area` studs wide.
	DragonSlash = function(self, folder, flat, _, area)
		self:_dragonSlash(folder, flat, area or 0)
	end,
	-- The three below send what they leave behind with a swing; a Fired without one is only damage, and draws nothing.
	Seal = function(self, folder, flat, swing, area)
		local radius = area or 0
		-- A pulse where it lands, and again each time it hits something.
		self:_wave(folder, flat[2], flat[3], radius, Config.Weapons.Seal.Fx.Color)
		if swing then
			self:_seal(folder, flat, swing[1], radius)
			if flat[1] == Players.LocalPlayer.UserId then
				self:_play("Seal")
			end
		end
	end,
	EmberSteps = function(self, folder, flat, swing, area)
		if swing then
			self:_burn(folder, flat, swing[1], area or 0)
			local gap = Config.Weapons.EmberSteps.Sound.Gap
			if flat[1] == Players.LocalPlayer.UserId and os.clock() - self._emberSoundAt >= gap then
				self._emberSoundAt = os.clock()
				self:_play("EmberSteps")
			end
		end
	end,
	GaleRing = function(self, folder, flat, swing, area)
		if swing then
			self:_throw(folder, flat, swing, area or 0)
		end
	end,
	-- One Fired for each kunai of the fan, with its lane as the swing, like Red.
	KunaiFan = function(self, folder, flat, swing)
		if swing then
			self:_throwKunai(folder, flat, swing)
			if flat[1] == Players.LocalPlayer.UserId then
				-- One sound for the whole volley: only the first kunai, after a pause, plays it.
				if os.clock() - self._kunaiSoundAt >= Config.Weapons.KunaiFan.Sound.Gap then
					self:_play("KunaiFan")
				end
				self._kunaiSoundAt = os.clock()
			end
		end
	end,
	-- One Fired for each bullet of a Cannon volley, with its lane as the swing, like the kunai.
	Cannon = function(self, folder, flat, swing)
		if swing then
			self:_cannonShot(folder, flat, swing)
			-- One sound for the whole stream: a bullet plays it only after a pause of Sound.Gap.
			if
				flat[1] == Players.LocalPlayer.UserId
				and os.clock() - self._cannonSoundAt >= Config.Weapons.Cannon.Sound.Gap
			then
				self:_play("Cannon")
				self._cannonSoundAt = os.clock()
			end
		end
	end,
	-- A Fired with a swing puts the tag down ({ seconds until the blast }); one without is the blast itself.
	BlastTag = function(self, folder, flat, swing, area)
		if swing then
			self:_tag(folder, flat, swing[1], area or 0)
		else
			self:_wave(folder, flat[2], flat[3], area or 0, Config.Weapons.BlastTag.Fx.Color)
			if flat[1] == Players.LocalPlayer.UserId then
				self:_play("BlastTag")
			end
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

-- Steps each Whip swing flipbook to the frame of its age and removes it when the last frame is done.
function WeaponFxController:_playSweeps(now: number)
	for n = #self._sweeps, 1, -1 do
		local sweep = self._sweeps[n]
		local t = (now - sweep.born) / sweep.seconds
		if t >= 1 then
			sweep.plane:Destroy()
			table.remove(self._sweeps, n)
		else
			local frame = math.min(sweep.frames - 1, math.floor(t * sweep.frames))
			local size = sweep.picture.ImageRectSize.X
			sweep.picture.ImageRectOffset = Vector2.new(frame % sweep.grid * size, frame // sweep.grid * size)
			-- Stays centred on the player as they walk, or the arc is left behind and sinks into the body.
			local root = sweep.player
				and sweep.player.Character
				and sweep.player.Character:FindFirstChild("HumanoidRootPart")
			if root then
				sweep.plane.CFrame = CFrame.new(root.Position.X, sweep.height, root.Position.Z) * sweep.turn
			end
		end
	end
end

-- Whip: a flipbook of the whole half circle in front ({ angle, range, arc } in the swing slot) on a flat plane with the
-- player at its centre. The picture's up is the facing (see the note on the CFrame below). A look only; the server already hit and blew away everything in
-- the half circle.
function WeaponFxController:_lash(folder: Folder, flat: { number }, shot: { number }, fx)
	local facing, range = shot[1], shot[2]
	local side = range * fx.Reach / fx.Radius -- studs across the whole cell
	local plane = Instance.new("Part")
	plane.Anchored = true
	plane.Transparency = 1
	plane.CanCollide, plane.CanQuery, plane.CanTouch, plane.CastShadow = false, false, false, false
	plane.Size = Vector3.new(side, 0.05, side)
	-- On a Top face the picture's up is the part's -X and its right is -Z (measured in Studio, 2026-12-16): turn the plane
	-- so that up points along the facing, and the head starts at the player's right.
	local turn = CFrame.Angles(0, math.pi - facing, 0)
	plane.CFrame = CFrame.new(flat[2], fx.Height, flat[3]) * turn
	local screen = Instance.new("SurfaceGui")
	screen.Face = Enum.NormalId.Top
	screen.LightInfluence = 0
	screen.Parent = plane
	local picture = Instance.new("ImageLabel")
	picture.BackgroundTransparency = 1
	picture.Size = UDim2.fromScale(1, 1)
	picture.Image = fx.Texture
	picture.ImageColor3 = fx.Color
	picture.ImageRectSize = Vector2.new(256, 256)
	picture.Parent = screen
	table.insert(self._sweeps, {
		plane = plane,
		picture = picture,
		born = self._time,
		seconds = fx.Seconds,
		grid = fx.Grid,
		frames = fx.Frames,
		player = Players:GetPlayerByUserId(flat[1]),
		height = fx.Height,
		turn = turn,
	})
	self:_playSweeps(self._time)
	plane.Parent = folder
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
	self._emberSoundAt = -math.huge -- and Ember Steps'
	self._kunaiSoundAt = -math.huge -- and the last kunai of Kunai Fan
	self._cannonSoundAt = -math.huge -- and the last bullet of the Cannon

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
	self.RunDirectorService.Paused:Observe(function(paused: boolean)
		self._paused = paused
	end)

	-- OnRender is one-shot unless it has an Interval; 0 runs it every frame.
	Owl.Util.Scheduler:OnRender(function()
		local now = os.clock()
		local dt = if self._paused or not self._last then 0 else now - self._last
		self._last = now
		self._time += dt
		self:_fadeMarks()
		self:_flyRings(dt)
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
		-- These run on self._time, which stands still while the run is paused, like the server's hold of the same weapons.
		self:_spin(self._time)
		self:_fly(self._time)
		self:_wind(folder, self._time)
		self:_grow(self._time)
		self:_flyKunai(self._time)
		self:_flyCannon(self._time)
		self:_playSweeps(self._time)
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
-- The Cannon is drawn the same way, from its own mesh and its own Fx; a player holds one gun, the Pistol or the Cannon
-- that replaced it.
local function newGun(id: string, dir: Vector3)
	local mesh, fx = if id == "Cannon" then CANNON else PISTOL, Config.Weapons[id].Fx
	local part = mesh:Clone()
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	local size = part.Size
	part.Size = size * (fx.Length / math.max(size.X, size.Y, size.Z))
	-- dir is where the last shot went; view is where the gun points now and turns toward dir a little each frame.
	return { id = id, fx = fx, model = part, dir = dir, view = dir }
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
	self._winds[userId] = { player = player, blue = blue, red = red, born = self._time, seconds = seconds }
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
	table.insert(self._blasts, { held = held, born = self._time, from = held.scale, to = radius / fx.OrbReach })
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
		born = self._time,
		x = flat[2],
		z = flat[3],
	})
	if flat[1] == Players.LocalPlayer.UserId then
		self:_play("Blue")
	end
end

-- Red is one orb of the same kind, smaller, flying from the player along the shot ({ dx, dz, length } in the swing
-- slot) to its end. It is a look only: the server already hit everything in the lane. The owner hears the bolt, once.
function WeaponFxController:_bolt(folder: Folder, flat: { number }, shot: { number }, blast: number)
	local orb = newOrb(RED_ORB, BOLT_FX, Vector3.new(flat[2], Config.Enemy.Y, flat[3]))
	orb.Parent = folder
	table.insert(self._bolts, {
		orb = orb,
		folder = folder,
		blast = blast,
		x = flat[2],
		z = flat[3],
		dx = shot[1],
		dz = shot[2],
		length = shot[3],
		born = self._time,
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
			if bolt.blast > 0 then
				self:_redBlast(bolt.folder, bolt.x + bolt.dx * bolt.length, bolt.z + bolt.dz * bolt.length, bolt.blast)
			end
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

-- A new ParticleEmitter in `parent`, set up from `props`.
local function emit(parent: Instance, props: { [string]: any }): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	for name, value in props do
		(emitter :: any)[name] = value
	end
	emitter.Parent = parent
	return emitter
end

-- An invisible flat part over a circle on the ground, to hold emitters that spread over the circle and rise from it.
local function field(folder: Instance, x: number, z: number, radius: number): Part
	local part = neonPart(folder, Color3.new(), Vector3.new(radius * 2, 0.1, radius * 2), CFrame.new(x, 0.3, z))
	part.Transparency = 1
	return part
end

local function rising(props: { [string]: any }): { [string]: any }
	props.Shape = Enum.ParticleEmitterShape.Disc
	props.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	props.EmissionDirection = Enum.NormalId.Top
	return props
end

-- A flat circle of light that opens to `radius` and fades.
function WeaponFxController:_wave(folder: Folder, x: number, z: number, radius: number, color: Color3)
	local at = CFrame.new(x, 0.4, z) * CFrame.Angles(0, 0, math.pi / 2)
	local disc = neonPart(folder, color, Vector3.new(0.05, 1, 1), at)
	disc.Shape = Enum.PartType.Cylinder
	disc.Transparency = 0.6
	TweenService:Create(disc, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.05, radius * 2, radius * 2),
		Transparency = 1,
	}):Play()
	Debris:AddItem(disc, 0.35)
end

-- The blast where a Red bolt's lane ends: a ring as wide as the circle the server hits, and sparks. A look only.
function WeaponFxController:_redBlast(folder: Folder, x: number, z: number, radius: number)
	self:_wave(folder, x, z, radius, BOLT_FX.Blast)
	local holder = field(folder, x, z, radius)
	emit(holder, {
		Texture = SPARK,
		Color = ColorSequence.new(BOLT_FX.Blast),
		LightEmission = 0.3,
		Size = NumberSequence.new(1.2, 0),
		Lifetime = NumberRange.new(0.3, 0.6),
		Speed = NumberRange.new(10, 25),
		SpreadAngle = Vector2.new(180, 180),
		Rate = 0,
	}):Emit(25)
	Debris:AddItem(holder, 1)
end

-- Dragon Slash: two Whip flipbooks half a circle apart make one turn of purple wind out to the edge of the circle the
-- server hit, with a ring and a burst of sparks flying out to it. A look only.
function WeaponFxController:_dragonSlash(folder: Folder, flat: { number }, radius: number)
	local fx = Config.Weapons.DragonSlash.Fx
	for _, facing in { 0, math.pi } do
		self:_lash(folder, flat, { facing, radius }, fx.Swing)
	end
	self:_wave(folder, flat[2], flat[3], radius, fx.Ring)
	local holder = field(folder, flat[2], flat[3], radius * 0.3)
	local speed = radius / fx.SparkSeconds
	emit(holder, {
		Texture = SPARK,
		Color = ColorSequence.new(fx.Swing.Color),
		LightEmission = 0.3,
		Size = NumberSequence.new(1.5, 0),
		Lifetime = NumberRange.new(fx.SparkSeconds * 0.8, fx.SparkSeconds),
		Speed = NumberRange.new(speed * 0.7, speed),
		Shape = Enum.ParticleEmitterShape.Disc,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		EmissionDirection = Enum.NormalId.Top,
		Rate = 0,
	}):Emit(fx.Sparks)
	Debris:AddItem(holder, 1)
	if flat[1] == Players.LocalPlayer.UserId then
		self:_play("DragonSlash")
	end
end

-- A Seal for `seconds`: its model turning, as wide as the circle that hits, with motes rising off it.
function WeaponFxController:_seal(folder: Folder, flat: { number }, seconds: number, radius: number)
	local player = Players:GetPlayerByUserId(flat[1])
	if not player then
		return
	end
	local fx = Config.Weapons.Seal.Fx
	local holder = field(folder, flat[2], flat[3], radius)
	local seal = SEAL:Clone()
	seal.Anchored = true
	seal.CanCollide, seal.CanQuery, seal.CanTouch, seal.CastShadow = false, false, false, false
	seal.Size = Vector3.new(radius * 2, fx.Height, radius * 2)
	-- Standing on the ground (top at y = 0), a hair of random height so seals that overlap do not flicker.
	seal.CFrame = CFrame.new(flat[2], fx.Height / 2 + RANDOM:NextNumber(0, 0.04), flat[3])
	seal.Transparency = fx.Transparency
	seal.Parent = holder
	local motes = emit(
		holder,
		rising({
			Texture = SPARK,
			Color = ColorSequence.new(fx.Color, fx.Accent),
			LightEmission = 0.6,
			Size = NumberSequence.new(0.9, 0),
			Lifetime = NumberRange.new(0.6, 1.1),
			Speed = NumberRange.new(3, 7),
			Rate = fx.Motes,
		})
	)
	motes:Emit(fx.Motes)
	table.insert(self._marks, {
		root = holder,
		part = seal,
		emitters = { motes },
		player = player,
		fade = fx.Transparency,
		ends = self._time + seconds,
		spin = fx.Spin,
		base = seal.CFrame,
	})
end

-- A patch of Ember Steps for `seconds`: scorched ground as wide as what burns, with flames and sparks. No model.
function WeaponFxController:_burn(folder: Folder, flat: { number }, seconds: number, radius: number)
	local player = Players:GetPlayerByUserId(flat[1])
	if not player then
		return
	end
	local fx = Config.Weapons.EmberSteps.Fx
	local holder = field(folder, flat[2], flat[3], radius)
	local at = CFrame.new(flat[2], 0.05 + RANDOM:NextNumber(0, 0.04), flat[3]) * CFrame.Angles(0, 0, math.pi / 2)
	local scorch = neonPart(holder, fx.Scorch, Vector3.new(0.08, radius * 2, radius * 2), at)
	scorch.Shape = Enum.PartType.Cylinder
	scorch.Material = Enum.Material.SmoothPlastic
	scorch.Transparency = fx.Transparency
	local flames = emit(
		holder,
		rising({
			Texture = FIRE,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 220, 90)),
				ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 120, 20)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 30, 10)),
			}),
			LightEmission = 0.4, -- more turns red to cream over the green ground (MISTAKE.md 22)
			Size = NumberSequence.new(radius * 0.6, 0),
			Transparency = NumberSequence.new(0.1, 1),
			Lifetime = NumberRange.new(0.45, 0.8),
			Speed = NumberRange.new(2, 5),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-90, 90),
			Rate = fx.Flames,
		})
	)
	local sparks = emit(
		holder,
		rising({
			Texture = SPARK,
			Color = ColorSequence.new(Color3.fromRGB(255, 170, 40)),
			LightEmission = 1,
			Size = NumberSequence.new(0.45, 0),
			Lifetime = NumberRange.new(0.6, 1.1),
			Speed = NumberRange.new(5, 9),
			SpreadAngle = Vector2.new(15, 15),
			Rate = fx.Sparks,
		})
	)
	flames:Emit(6)
	table.insert(self._marks, {
		root = holder,
		part = scorch,
		emitters = { flames, sparks },
		player = player,
		fade = fx.Transparency,
		ends = self._time + seconds,
	})
end

-- A mark goes when its time is up, when its player is down or when the run stops; its part fades over its last moments
-- and the particles already out finish by themselves.
function WeaponFxController:_fadeMarks()
	for n = #self._marks, 1, -1 do
		local mark = self._marks[n]
		local left = mark.ends - self._time
		if left <= 0 or not self._running or mark.player:GetAttribute("Down") or not mark.player.Parent then
			for _, emitter in mark.emitters do
				emitter.Enabled = false
			end
			mark.part.Transparency = 1
			Debris:AddItem(mark.root, 1.2) -- the longest particle
			table.remove(self._marks, n)
			continue
		end
		if left < 0.4 then
			mark.part.Transparency = 1 - (1 - mark.fade) * left / 0.4
		end
		if mark.spin then
			mark.part.CFrame = mark.base * CFrame.Angles(0, self._time * mark.spin, 0)
		end
	end
end

-- A kunai: its model flying along its lane at Fx.Speed, tip first, with a short trail. It is a look only.
function WeaponFxController:_throwKunai(folder: Folder, flat: { number }, shot: { number })
	local fx = Config.Weapons.KunaiFan.Fx
	local part = KUNAI:Clone()
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.Size = KUNAI.Size * (fx.Length / KUNAI.Size.Y)
	local left, right = Instance.new("Attachment"), Instance.new("Attachment")
	left.Position, right.Position = Vector3.new(-0.5, 0, 0), Vector3.new(0.5, 0, 0)
	left.Parent, right.Parent = part, part
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = left, right
	trail.Color = ColorSequence.new(fx.TrailColor)
	trail.Transparency = NumberSequence.new(0.3, 1)
	trail.LightEmission = 0.4
	trail.Lifetime = fx.TrailSeconds
	trail.Parent = part
	local shotFx = {
		part = part,
		x = flat[2],
		z = flat[3],
		dx = shot[1],
		dz = shot[2],
		length = shot[3],
		born = self._time,
	}
	self:_placeKunai(shotFx, fx.Start)
	part.Parent = folder
	table.insert(self._kunai, shotFx)
end

function WeaponFxController:_placeKunai(kunai, travelled: number)
	local at = Vector3.new(kunai.x + kunai.dx * travelled, Config.Enemy.Y, kunai.z + kunai.dz * travelled)
	kunai.part.CFrame = CFrame.lookAlong(at, Vector3.new(kunai.dx, 0, kunai.dz)) * LAY_FLAT
end

function WeaponFxController:_flyKunai(now: number)
	local speed, fxStart = Config.Weapons.KunaiFan.Fx.Speed, Config.Weapons.KunaiFan.Fx.Start
	for n = #self._kunai, 1, -1 do
		local kunai = self._kunai[n]
		-- Starts Fx.Start studs out: the server's position of a walking player trails the character, so it would sink in.
		local travelled = math.min(fxStart + (now - kunai.born) * speed, kunai.length)
		self:_placeKunai(kunai, travelled)
		if travelled >= kunai.length then
			kunai.part.Transparency = 1
			Debris:AddItem(kunai.part, Config.Weapons.KunaiFan.Fx.TrailSeconds) -- the end of the trail
			table.remove(self._kunai, n)
		end
	end
end

-- A Cannon bullet: a neon block flying along its lane at Fx.Speed. A look only. Blocks are taken from, and given back to,
-- self._cannonFree, since a stream makes several a second.
function WeaponFxController:_cannonShot(folder: Folder, flat: { number }, shot: { number })
	local fx = Config.Weapons.Cannon.Fx
	-- The Cannon floats at its player's side, turned the way it fires. It takes the place of the Pistol it evolved from.
	local player = Players:GetPlayerByUserId(flat[1])
	if player then
		local dir = Vector3.new(shot[1], 0, shot[2])
		local gun = self._guns[player]
		if not gun or gun.id ~= "Cannon" then
			if gun then
				gun.model:Destroy()
			end
			gun = newGun("Cannon", dir)
			self._guns[player] = gun
		end
		gun.dir = dir
	end
	local part = table.remove(self._cannonFree)
	if not part then
		part = neonPart(folder, fx.Color, Vector3.new(fx.BulletSize, fx.BulletSize, fx.BulletLength), CFrame.new())
	end
	local bullet =
		{ part = part, x = flat[2], z = flat[3], dx = shot[1], dz = shot[2], length = shot[3], born = self._time }
	self:_placeCannon(bullet, fx.Start)
	part.Parent = folder
	table.insert(self._cannon, bullet)
end

function WeaponFxController:_placeCannon(bullet, travelled: number)
	local at = Vector3.new(bullet.x + bullet.dx * travelled, Config.Enemy.Y, bullet.z + bullet.dz * travelled)
	bullet.part.CFrame = CFrame.lookAlong(at, Vector3.new(bullet.dx, 0, bullet.dz))
end

function WeaponFxController:_flyCannon(now: number)
	local fx = Config.Weapons.Cannon.Fx
	for n = #self._cannon, 1, -1 do
		local bullet = self._cannon[n]
		local travelled = math.min(fx.Start + (now - bullet.born) * fx.Speed, bullet.length)
		self:_placeCannon(bullet, travelled)
		if travelled >= bullet.length then
			bullet.part.Parent = nil
			table.insert(self._cannonFree, bullet.part)
			table.remove(self._cannon, n)
		end
	end
end

-- Blast Tag: the talisman lying on the ground inside a faint circle of what will blast, until it does. The blast itself
-- is a Fired without a swing, drawn as a wave.
function WeaponFxController:_tag(folder: Folder, flat: { number }, seconds: number, radius: number)
	local player = Players:GetPlayerByUserId(flat[1])
	if not player then
		return
	end
	local fx = Config.Weapons.BlastTag.Fx
	local holder = field(folder, flat[2], flat[3], 1)
	local area = neonPart(
		holder,
		fx.Color,
		Vector3.new(0.05, radius * 2, radius * 2),
		CFrame.new(flat[2], 0.3, flat[3]) * CFrame.Angles(0, 0, math.pi / 2)
	)
	area.Shape = Enum.PartType.Cylinder
	area.Transparency = 0.85
	local tag = TAG:Clone()
	tag.Anchored = true
	tag.CanCollide, tag.CanQuery, tag.CanTouch, tag.CastShadow = false, false, false, false
	tag.Size = TAG.Size * (fx.Length / TAG.Size.Y)
	tag.CFrame = CFrame.new(flat[2], 0.4, flat[3]) * CFrame.Angles(0, RANDOM:NextNumber(0, math.pi * 2), 0) * LAY_FLAT
	tag.Parent = holder
	table.insert(self._marks, {
		root = holder,
		part = tag,
		emitters = {},
		player = player,
		fade = 0,
		ends = self._time + seconds,
	})
end

-- Gale Ring: its model, as wide as the circle that hits, flying as the server's does (Shared/Boomerang), spinning, with
-- a swirl off each spike and a wake behind.
function WeaponFxController:_throw(folder: Folder, flat: { number }, shot: { number }, radius: number)
	local player = Players:GetPlayerByUserId(flat[1])
	if not player then
		return
	end
	local fx = Config.Weapons.GaleRing.Fx
	local from = Vector3.new(flat[2], Config.Enemy.Y, flat[3])
	local part = GALE:Clone()
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.Size = GALE.Size * (radius * 2 / GALE.Size.X)
	local hub = fx.Hub * part.Size.X
	for spike = 0, 2 do
		local angle = math.pi / 2 + spike * 2 * math.pi / 3
		local out = Vector3.new(math.cos(angle), math.sin(angle), 0) * fx.Tip * part.Size.X
		local outer, inner = Instance.new("Attachment"), Instance.new("Attachment")
		outer.Position = Vector3.new(0, -hub, 0) + out
		inner.Position = Vector3.new(0, -hub, 0) + out * 0.7
		outer.Parent, inner.Parent = part, part
		local swirl = Instance.new("Trail")
		swirl.Attachment0, swirl.Attachment1 = outer, inner
		swirl.Color = ColorSequence.new(Color3.new(1, 1, 1), fx.Color)
		swirl.Transparency = NumberSequence.new(0.2, 1)
		swirl.LightEmission = 0.5
		swirl.Lifetime = fx.SwirlSeconds
		swirl.Parent = part
	end
	-- The wake keeps its own part, which follows the ring without turning: its ribbon lies across the throw.
	local facing = CFrame.lookAlong(Vector3.zero, Vector3.new(shot[1], 0, shot[2]))
	local wake = neonPart(folder, fx.Color, Vector3.one * 0.1, facing + from)
	wake.Transparency = 1
	local left, right = Instance.new("Attachment"), Instance.new("Attachment")
	left.Position, right.Position = Vector3.new(-radius * 0.8, 0, 0), Vector3.new(radius * 0.8, 0, 0)
	left.Parent, right.Parent = wake, wake
	local ribbon = Instance.new("Trail")
	ribbon.Attachment0, ribbon.Attachment1 = left, right
	ribbon.Color = ColorSequence.new(fx.Color)
	ribbon.Transparency = NumberSequence.new(0.65, 1)
	ribbon.LightEmission = 0.5
	ribbon.WidthScale = NumberSequence.new(1, 0.3)
	ribbon.Lifetime = fx.WakeSeconds
	ribbon.Parent = wake
	local dust = emit(wake, {
		Texture = SPARK,
		Color = ColorSequence.new(fx.Color),
		LightEmission = 0.5,
		Size = NumberSequence.new(0.8, 0),
		Lifetime = NumberRange.new(0.2, 0.4),
		Speed = NumberRange.new(2, 5),
		SpreadAngle = Vector2.new(180, 180),
		Rate = 30,
	})
	local ring = {
		part = part,
		wake = wake,
		ribbon = ribbon,
		dust = dust,
		facing = facing,
		hub = hub,
		player = player,
		flight = Boomerang.new(flat[2], flat[3], shot[1], shot[2], shot[3]),
	}
	self:_placeRing(ring)
	part.Parent, wake.Parent = folder, folder
	table.insert(self._rings, ring)
	if player == Players.LocalPlayer then
		self:_play("GaleRing")
	end
end

-- Spinning about the middle of the ring, which is not the middle of the mesh.
function WeaponFxController:_placeRing(ring)
	local at = Vector3.new(ring.flight.x, Config.Enemy.Y, ring.flight.z)
	ring.part.CFrame = CFrame.new(at)
		* CFrame.Angles(0, self._time * Config.Weapons.GaleRing.Fx.Spin, 0)
		* LAY_FLAT
		* CFrame.new(0, ring.hub, 0)
	ring.wake.CFrame = ring.facing + at
end

function WeaponFxController:_flyRings(dt: number)
	local def = Config.Weapons.GaleRing
	for n = #self._rings, 1, -1 do
		local ring = self._rings[n]
		local root = ring.player.Character and ring.player.Character:FindFirstChild("HumanoidRootPart")
		if
			not (self._running and root)
			or ring.player:GetAttribute("Down")
			or Boomerang.step(ring.flight, root.Position.X, root.Position.Z, def.Speed * dt)
		then
			ring.part:Destroy()
			ring.dust.Enabled = false
			Debris:AddItem(ring.wake, 0.5) -- the end of the wake
			table.remove(self._rings, n)
		else
			self:_placeRing(ring)
		end
	end
end

-- A gun floats at its player's right, turned toward the last target, and each shot is a bullet flying to it.
function WeaponFxController:_shoot(folder: Folder, flat: { number }, splash: number, targets: number)
	local player = Players:GetPlayerByUserId(flat[1])
	local body = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not body then
		return
	end
	local first = Vector3.new(flat[5] - flat[2], 0, flat[6] - flat[3])
	local gun = self._guns[player]
	if not gun then
		gun = newGun("Pistol", if first.Magnitude > 0 then first.Unit else Vector3.new(0, 0, -1))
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
	for k = 4, math.min(#flat, 3 + 4 * targets), 4 do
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
	local cfg = gun.fx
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
