local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Bounce = require(ReplicatedStorage.Shared.Bounce)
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
-- The weapons that swing, by id. The scythe is built like the Katana: tip on +Y, the cutting side on +X.
local BLADES: { [string]: MeshPart } = { Katana = KATANA, MoonReaper = meshOf(weaponAsset("MoonReaper", "MoonReaper")) }
-- BlueVFX.rbxm and RedVFX.rbxm each hold one invisible part with attachments, particle emitters and a PointLight: the whole
-- look of one orb, made in Studio.
local BLUE_ORB = weaponAsset("Blue", "BlueVFX") :: BasePart
local RED_ORB = weaponAsset("Red", "RedVFX") :: BasePart
local PURPLE_ORB = weaponAsset("Purple", "PurpleVFX") :: BasePart
-- Wind_Ring.rbxm is one MeshPart standing up (thin along Z), so it is laid flat to fly. Seal.rbxm is one MeshPart,
-- already lying the right way up.
local WIND_RING = meshOf(weaponAsset("Wind_Ring")) :: MeshPart
local SEAL = meshOf(weaponAsset("Seal")) :: MeshPart
-- Each is one MeshPart like the Seal's, thin along Z (about 2 studs), made by the owner. Drawn standing and turned to the
-- camera, or lying flat (FrostNova).
local FROST = meshOf(weaponAsset("FrostNova"))
local MISSILE = meshOf(weaponAsset("ArcaneMissiles"))
local OWL = meshOf(weaponAsset("SpiritOwl"))
local PRISM = meshOf(weaponAsset("PrismBeam"))
--- MeteorBall.rbxm and MeteorCrack.rbxm are the owner's parts with their emitters: the falling meteor, which flies toward
--- its front, and the fire where it lands.
local METEOR_BALL = weaponAsset("MeteorStaff", "MeteorBall") :: BasePart
local METEOR_CRACK = weaponAsset("MeteorStaff", "MeteorCrack") :: BasePart
-- Each is one MeshPart standing on its grip, the tip on +Y, like the Katana.
local KUNAI = meshOf(weaponAsset("KunaiFan")) :: MeshPart
-- Particle textures that ship with Roblox.
local FIRE = "rbxasset://textures/particles/fire_main.dds"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SPIRIT_BOLT = Color3.fromRGB(255, 220, 40) -- yellow, so it is told from the Lightning weapon's blue
-- A companion spirit's ray of light, and how long it takes to thin away.
local RAY_CORE = Color3.fromRGB(255, 255, 232)
local RAY_HALO = Color3.fromRGB(180, 128, 255)
local RAY_SECONDS = 0.45
local BLOOD = Color3.fromRGB(224, 44, 72) -- a companion spirit's drain
local DRAIN_SECONDS = 0.5 -- how long the blood takes to reach it
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
-- The look settings of each weapon live in its Config/Weapons file, under Fx.
local KATANA_FX = Config.Weapons.Katana.Fx
local GUN_FX = Config.Weapons.Pistol.Fx
local PULSE_FX = Config.Weapons.Blue.Fx
local BOLT_FX = Config.Weapons.Red.Fx
local PURPLE_FX = Config.Weapons.Purple.Fx
local ORB_FADE = 2 -- seconds the last particles of a stopped orb need; the longest emitter lifetime is 1.5
local WIND_GRACE = 2 -- seconds past its length a Purple wind-up waits for the blast before it is cleared away
local LAY_FLAT = CFrame.Angles(-math.pi / 2, 0, 0) -- tip forward, flat to the camera above
local PALE_VOID = Color3.fromRGB(220, 150, 255) -- the light parts of the Void Orb
local HILT_GAP = 3 -- studs from the middle of the player to the end of the grip
local HOVER = 2 -- studs above the middle of the player, to give a leaning cut room above the ground
local RANDOM = Random.new() -- only how a cut looks: what it hits is the server's

-- Placeholder look: one thin neon line from the player to each target. A weapon with an arc is a katana instead,
-- which floats by its player and sweeps from side to side.
local WeaponFxController = Owl.CreateController({
	Name = "WeaponFxController",
})

function WeaponFxController:OwlInit()
	self.SpiritController = Owl.GetController("SpiritController")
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
	self._sanctuaries = {} -- Player -> the parts of their Sanctuary (newSanctuary)
	self._rings = {} -- Wind Rings in the air
	self._kunai = {} -- Kunai in flight: { part, x, z, dx, dz, length, born }
	self._bouncers = {} -- Shadow Dance's kunai in flight: { part, path, born }
	self._cannon = {} -- Cannon bullets in flight, the same fields as a kunai
	self._cannonFree = {} -- bullets that have landed, kept to be used again (a stream makes many a second)
	self._missiles = {} -- Arcane Missiles in flight: { part, from, mid, to, born, seconds }
	self._owls = {} -- Player -> their Spirit Owls: { { part, dive = { to, born }? } }
	self._sweeps = {} -- Whip swing planes still playing: { plane, picture, born, seconds, grid }
	self._paused = false
	self._time = 0 -- seconds that stand still while the run is paused, as the server's zones do
end

-- The five corners of a Chain Talisman's star, turned by where it lands, so its blast finds the same ones.
local function starPoints(x: number, z: number, radius: number): { Vector3 }
	local points = {}
	for k = 0, 4 do
		local angle = x + z + k * math.pi * 2 / 5
		points[k + 1] = Vector3.new(x + math.cos(angle) * radius, 2.6, z + math.sin(angle) * radius)
	end
	return points
end

-- How each weapon is drawn when the server says it fired, by weapon id: (self, folder, flat, swing, area, again).
-- `swing` is the weapon's own extra data: the katana's cut, Red's { dx, dz, length }. A weapon not listed here gets
-- placeholder neon lines (_lines).
local DRAW: { [string]: (any, Folder, { number }, { number }?, number?, boolean?) -> () } = {
	Flame = function() end, -- the Flame pickup (PickupService) has its own fire; no hit lines (owner, 2026-12-18)
	-- A companion spirit's move is drawn by SpiritController; only lightning comes with spots to strike.
	Spirit = function(self, folder, flat, swing)
		if swing then
			self:_spiritBolts(folder, flat[1], swing)
		end
	end,
	-- flat[5], flat[6] is where the one enemy it struck stands.
	SpiritRay = function(self, folder, flat)
		self:_spiritRay(folder, flat[1], flat[5], flat[6])
	end,
	-- swing is where the one enemy it drinks from stands.
	SpiritDrain = function(self, folder, flat, swing)
		self:_spiritDrain(folder, flat[1], swing[1], swing[2])
	end,
	-- A spirit's belly slide is its own body moving, so SpiritController draws it; it makes no sound for now (owner).
	SpiritSlide = function(self, _, flat, swing)
		self.SpiritController:Slide(flat[1], swing)
	end,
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
			self:_swing(flat[1], swing[1], swing[2], swing[3], "Katana")
		end
	end,
	MoonReaper = function(self, folder, flat, swing)
		if swing then
			self:_swing(flat[1], swing[1], swing[2], swing[3], "MoonReaper")
			local player = Players:GetPlayerByUserId(flat[1])
			local katana = player and self._katanas[player]
			if katana then
				katana.swing.quiet = #flat == 3 -- a cut through the air has no hit sound
			end
			self:_moonCut(folder, flat, swing)
		end
	end,
	-- A Fired with a swing is a throw ({ numbers a path, then the paths }); one without is only hits along the way.
	ShadowDance = function(self, folder, flat, swing)
		if swing then
			self:_playOwn(flat[1], "ShadowDance")
			self:_bounceKunai(folder, flat, swing)
		end
	end,
	-- The swing is how many enemies each bolt hit, in the order they are in `flat`.
	ChainStorm = function(self, folder, flat, swing)
		if swing then
			self:_playOwn(flat[1], "ChainStorm")
			self:_chain(folder, flat, swing)
		end
	end,
	Pistol = function(self, folder, flat, swing, area)
		self:_shoot(folder, flat, area or 0, if swing then swing[1] else 1)
	end,
	ArcaneMissiles = function(self, folder, flat, swing)
		self:_launchMissiles(folder, flat, if swing then swing[1] else 1)
		self:_playOwn(flat[1], "ArcaneMissiles")
	end,
	-- The nova's swing is { seconds, x1, z1, ... }: the frozen enemies. A swing with seconds 0 is the ice shattering there.
	FrostNova = function(self, folder, flat, swing, area)
		if swing and swing[1] == 0 then
			self:_shatter(folder, swing)
			return
		end
		self:_frost(folder, flat[2], flat[3], area or 0)
		if swing then
			self:_iceBlocks(folder, swing)
		end
		self:_playOwn(flat[1], "FrostNova")
	end,
	-- A Fired with a swing drops the orb ({ seconds it pulls }); one without is a hit of its pull, and one with `final` is
	-- the burst at the end.
	VoidOrb = function(self, folder, flat, swing, area, final)
		if swing then
			self:_voidOrb(folder, flat[2], flat[3], swing[1], area or 0)
			self:_playOwn(flat[1], "VoidOrb")
		elseif final then
			self:_voidBurst(folder, flat[2], flat[3], area or 0)
			self:_playOwn(flat[1], "VoidOrb", true)
		else
			local fx = Config.Weapons.VoidOrb.Fx
			self:_ring(folder, flat[2], flat[3], (area or 0) * 0.5, fx.Dark, fx.Ring, 0.25, 0.3)
		end
	end,
	-- Like Blast Tag: a Fired with a swing drops the meteor ({ seconds until it lands }); one without is the blast.
	MeteorStaff = function(self, folder, flat, swing, area)
		if swing then
			self:_meteor(folder, flat[2], flat[3], swing[1], area or 0)
			self:_playOwn(flat[1], "MeteorStaff")
		else
			self:_meteorBlast(folder, flat[2], flat[3], area or 0)
			self:_playOwn(flat[1], "MeteorStaff", true)
		end
	end,
	-- A Fired with a swing is a dive of the owls ({ targets, owls }); the owls themselves hover from the first one on.
	SpiritOwl = function(self, folder, flat, swing)
		if swing then
			self:_callOwls(folder, flat, swing[1], swing[2] or 1)
			self:_playOwn(flat[1], "SpiritOwl")
		end
	end,
	-- A Fired with a swing is the beam and its split ({ tx, tz, gap, split, ray dx, ray dz, ... }); the rays' hits come
	-- without one and draw nothing more.
	PrismBeam = function(self, folder, flat, swing)
		if swing then
			self:_prism(folder, flat, swing)
			self:_playOwn(flat[1], "PrismBeam")
		end
	end,
	-- The server sends one Fired a round; the first starts the pulse, and every round opens a ring to the edge.
	Blue = function(self, folder, flat, _, area, again)
		if not again then
			self:_pulse(folder, flat, area or 0)
		end
		self:_ring(folder, flat[2], flat[3], area or 0, PULSE_FX.RingColor, PULSE_FX.Ring, PULSE_FX.RingSeconds, 0.3)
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
	-- The circle itself is drawn all the time (_poseSanctuaries); a hit is one pulse of light out to its edge.
	Sanctuary = function(self, folder, flat, _, area)
		self:_holyPulse(folder, flat[2], flat[3], area or 0)
	end,
	FireSteps = function(self, folder, flat, swing, area)
		if swing then
			self:_burn(folder, flat, swing[1], area or 0)
			local gap = Config.Weapons.FireSteps.Sound.Gap
			if flat[1] == Players.LocalPlayer.UserId and os.clock() - self._fireSoundAt >= gap then
				self._fireSoundAt = os.clock()
				self:_play("FireSteps")
			end
		end
	end,
	WindRing = function(self, folder, flat, swing, area)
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
	-- A Fired with a swing puts the star down ({ delay, which }); one without is its blast, at the middle and every corner.
	ChainTalisman = function(self, folder, flat, swing, area)
		if swing then
			self:_formation(folder, flat[2], flat[3], swing[1], area or 0)
			return
		end
		local radius = area or 0
		self:_talismanBurst(folder, flat[2], flat[3], radius)
		for _, point in starPoints(flat[2], flat[3], radius) do
			self:_talismanBurst(folder, point.X, point.Z, radius * 0.4)
		end
		if flat[1] == Players.LocalPlayer.UserId then
			self:_play("ChainTalisman")
		end
	end,
	-- A Fired with a swing puts the talisman down ({ seconds until the blast }); one without is the blast itself.
	BlastTag = function(self, folder, flat, swing, area)
		if swing then
			self:_hang(folder, flat[2], flat[3], swing[1])
		else
			self:_talismanBurst(folder, flat[2], flat[3], area or 0)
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

-- The ray of light a companion spirit fires from its wand: a white core in a wider violet halo that both thin away, and
-- a flash at each end, the far one bigger. Its owner hears the Prism Beam's shot.
function WeaponFxController:_spiritRay(folder: Folder, userId: number, x: number, z: number)
	local spirits = workspace:FindFirstChild("Spirits")
	local model = spirits and spirits:FindFirstChild(`Spirit_{userId}`)
	if not model then
		return
	end
	local from = (model:GetPivot() * CFrame.new(1.2, 2.1, -0.6)).Position -- about the tip of its wand
	local to = Vector3.new(x, Config.Enemy.Y + 1, z)
	local along = CFrame.lookAt((from + to) / 2, to)
	local length = (to - from).Magnitude
	local fading = TweenInfo.new(RAY_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	for i, width in { 0.8, 2.4 } do
		local color = if i == 1 then RAY_CORE else RAY_HALO
		local beam = neonPart(folder, color, Vector3.new(width, width, length), along)
		beam.Transparency = if i == 1 then 0 else 0.55
		TweenService:Create(beam, fading, { Size = Vector3.new(0.05, 0.05, length), Transparency = 1 }):Play()
		Debris:AddItem(beam, RAY_SECONDS)
	end
	for spot, size in { [from] = 3, [to] = 9 } do
		local flash = neonPart(folder, if spot == to then RAY_HALO else RAY_CORE, Vector3.one, CFrame.new(spot))
		flash.Shape = Enum.PartType.Ball
		TweenService:Create(flash, fading, { Size = Vector3.one * size, Transparency = 1 }):Play()
		Debris:AddItem(flash, RAY_SECONDS)
	end
	self:_playOwn(userId, "PrismBeam")
end

-- The blood a companion spirit drinks: a thread to the one at (x, z), and drops running back along it into its mouth.
function WeaponFxController:_spiritDrain(folder: Folder, userId: number, x: number, z: number)
	local spirits = workspace:FindFirstChild("Spirits")
	local model = spirits and spirits:FindFirstChild(`Spirit_{userId}`)
	if not model then
		return
	end
	local to = model:GetPivot().Position + Vector3.new(0, 1.5, 0) -- about its mouth
	local from = Vector3.new(x, Config.Enemy.Y + 1, z)
	local length = (to - from).Magnitude
	local thread = neonPart(folder, BLOOD, Vector3.new(0.3, 0.3, length), CFrame.lookAt((from + to) / 2, to))
	thread.Transparency = 0.4
	TweenService:Create(thread, TweenInfo.new(DRAIN_SECONDS), {
		Size = Vector3.new(0.05, 0.05, length),
		Transparency = 1,
	}):Play()
	Debris:AddItem(thread, DRAIN_SECONDS)
	for i = 0, 2 do
		local drop = neonPart(folder, BLOOD, Vector3.one, CFrame.new(from))
		drop.Shape = Enum.PartType.Ball
		drop.Size = Vector3.one * (1 - i * 0.2)
		local flight = DRAIN_SECONDS - 0.1
		TweenService:Create(
			drop,
			TweenInfo.new(flight, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, i * 0.07),
			{ Position = to }
		):Play()
		Debris:AddItem(drop, flight + i * 0.07)
	end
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

-- One sky strike: a single particle playing a sheet of lightning frames, standing on the ground at (x, z).
local function skyStrike(folder: Folder, x: number, z: number, size: number, color: Color3)
	local fx = Config.Weapons.Lightning.Fx
	local seconds = fx.Frames / fx.Framerate
	-- The bolt fills its cell from top to bottom, so the middle of the particle is half its size above the ground.
	local holder = Instance.new("Part")
	holder.Anchored = true
	holder.Transparency = 1
	holder.CanCollide, holder.CanQuery, holder.CanTouch, holder.CastShadow = false, false, false, false
	holder.Size = Vector3.one
	holder.Position = Vector3.new(x, size / 2, z)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = fx.Texture
	emitter.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid8x8
	emitter.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
	emitter.FlipbookFramerate = NumberRange.new(fx.Framerate)
	emitter.Lifetime = NumberRange.new(seconds)
	emitter.Size = NumberSequence.new(size)
	emitter.Color = ColorSequence.new(color)
	emitter.LightEmission = fx.LightEmission
	emitter.Speed = NumberRange.new(0)
	emitter.Rate = 0
	emitter.Parent = holder
	holder.Parent = folder
	emitter:Emit(1)
	Debris:AddItem(holder, seconds + 0.1)
end

-- The bolts a companion spirit calls down: the Lightning weapon's strike in yellow on each spot, `spots` being a flat
-- { x1, z1, x2, z2, ... } list. Its owner hears them.
function WeaponFxController:_spiritBolts(folder: Folder, userId: number, spots: { number })
	if userId == Players.LocalPlayer.UserId then
		self:_play("Lightning")
	end
	for k = 1, #spots, 2 do
		skyStrike(folder, spots[k], spots[k + 1], Config.Weapons.Lightning.Fx.Size, SPIRIT_BOLT)
	end
end

-- A jump of a Chain Storm: two Beams of one jagged bolt from a to b, gold with a pale core, fading out.
local function jumpBolt(folder: Folder, a: Vector3, b: Vector3)
	local fx = Config.Weapons.ChainStorm.Fx
	local holder = Instance.new("Part")
	holder.Anchored = true
	holder.Transparency = 1
	holder.CanCollide, holder.CanQuery, holder.CanTouch, holder.CastShadow = false, false, false, false
	holder.Size = Vector3.one
	holder.CFrame = CFrame.new(a)
	local from, to = Instance.new("Attachment"), Instance.new("Attachment")
	to.Position = b - a
	from.Parent, to.Parent = holder, holder
	for _, layer in { { fx.Gold, fx.Width }, { fx.Core, fx.Width * 0.45 } } do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = from, to
		beam.Texture = fx.Bolt
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureSpeed = 4
		beam.Color = ColorSequence.new(layer[1])
		beam.Width0, beam.Width1 = layer[2], layer[2]
		beam.Transparency = NumberSequence.new(0)
		beam.LightEmission = 0.5
		beam.LightInfluence = 0
		beam.Brightness = 2
		beam.FaceCamera = true
		beam.Segments = 1
		beam.Parent = holder
	end
	holder.Parent = folder
	Debris:AddItem(holder, fx.Seconds)
end

-- Chain Storm: each bolt strikes its first enemy from the sky and then jumps along the rest, a jump at a time. A look
-- only; the server already hit them all.
-- shortcut: new instances each cast (up to 21 enemies), pool them if a party of three stutters.
function WeaponFxController:_chain(folder: Folder, flat: { number }, lengths: { number })
	local fx = Config.Weapons.ChainStorm.Fx
	local k = 4
	for _, length in lengths do
		local last: Vector3? = nil
		for n = 1, length do
			local at = Vector3.new(flat[k + 1], Config.Enemy.Y, flat[k + 2])
			local from = last
			task.delay((n - 1) * fx.JumpSeconds, function()
				if from then
					jumpBolt(folder, from, at)
				else
					skyStrike(folder, at.X, at.Z, fx.StrikeSize, fx.Gold)
				end
				self:_pop(folder, at, fx.NodeColor, fx.NodeSize, fx.Node, 0.6)
			end)
			last = at
			k += 4
		end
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
			-- A sweep with `loops` plays its flipbook that many times in its life (the Void Orb's whirl).
			local frame = math.floor(t * sweep.frames * (sweep.loops or 1)) % sweep.frames
			local size = sweep.picture.ImageRectSize.Y
			-- A mirrored picture (a negative width) starts at the right edge of its cell.
			local column = frame % sweep.grid + if sweep.picture.ImageRectSize.X < 0 then 1 else 0
			sweep.picture.ImageRectOffset = Vector2.new(column * size, frame // sweep.grid * size)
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
-- `ending` plays the weapon's second sound (`Sound.EndId`: the Void Orb's burst, the Meteor's blast).
function WeaponFxController:_play(weaponId: string, ending: boolean?)
	local sound, spread =
		self._sounds[if ending then weaponId .. "End" else weaponId], Config.Weapons[weaponId].Sound.PitchSpread
	if spread then
		sound.PlaybackSpeed = 1 + (math.random() * 2 - 1) * spread
	end
	sound:Play()
end

-- Only the player whose weapon it is hears it.
function WeaponFxController:_playOwn(userId: number, weaponId: string, ending: boolean?)
	if userId == Players.LocalPlayer.UserId then
		self:_play(weaponId, ending)
	end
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
			if def.Sound.EndId then
				local ending = sound:Clone()
				ending.SoundId = def.Sound.EndId
				ending.Volume = def.Sound.EndVolume or sound.Volume
				ending.Parent = SoundService
				self._sounds[id .. "End"] = ending
			end
		end
	end
	self._shotSoundAt = -math.huge -- when the pistol sound last played
	self._fireSoundAt = -math.huge -- and Fire Steps'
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
		self:_poseSanctuaries(folder, self._time)
		self:_flyKunai(self._time)
		self:_flyBouncers(self._time)
		self:_flyCannon(self._time)
		self:_flyMissiles(self._time)
		self:_poseOwls(self._time)
		self:_playSweeps(self._time)
	end, { Interval = 0 })
end

local function newKatana(id: string)
	local blade = BLADES[id]:Clone()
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
	return { id = id, blade = blade, inner = inner, tip = tip, trail = trail }
end

-- The blade keeps its size (its Fx.BladeLength), but the slash it leaves goes out to the hit range, so the
-- sweep still covers what the server damaged. A level-up or Reach changes the range, not the blade.
local function fit(katana, range: number)
	local length = Config.Weapons[katana.id].Fx.BladeLength
	katana.reach = HILT_GAP + length / 2 -- from the player to the middle of the blade
	katana.blade.Size = BLADES[katana.id].Size * (length / BLADES[katana.id].Size.Y)
	katana.inner.Position = Vector3.new(0, range * 0.4 - katana.reach, 0)
	katana.tip.Position = Vector3.new(0, range - katana.reach, 0)
end

-- Moon Reaper: the purple stroke on the ground and the moons hung along the cut ({ angle, range, arc } in `swing`), timed to
-- the blade and turning the way it goes. Both follow the player. A look only; the server already hit.
function WeaponFxController:_moonCut(folder: Folder, flat: { number }, swing: { number })
	local player = Players:GetPlayerByUserId(flat[1])
	local katana = player and self._katanas[player]
	if not katana then
		return
	end
	local def = Config.Weapons.MoonReaper
	local aim, range, half = swing[1], swing[2], math.rad(swing[3]) / 2
	local side = katana.swing.side -- 1 cuts toward greater angles (left to right), -1 the other way
	task.delay(def.Fx.WindUp, function()
		self:_lash(folder, flat, { aim, range }, def.SweepFx)
		local sweep = self._sweeps[#self._sweeps]
		if side > 0 then
			sweep.picture.ImageRectSize = Vector2.new(-256, 256) -- the picture sweeps right to left: mirrored
			self:_playSweeps(self._time)
		end
		-- shortcut: new instances each cut (one player: ~50 every 0.7 s), pool them if a party of three stutters.
		local fx = def.MoonFx
		local plane = sweep.plane
		for n = 1, fx.Count do
			local along = (n - 1) / (fx.Count - 1)
			local angle = aim + side * half * (2 * along - 1) + RANDOM:NextNumber(-0.08, 0.08)
			local out = range * RANDOM:NextNumber(0.55, 0.95)
			local at = Instance.new("Attachment")
			at.Position = plane.CFrame:PointToObjectSpace(
				Vector3.new(
					plane.Position.X + math.cos(angle) * out,
					RANDOM:NextNumber(1.5, 4.5),
					plane.Position.Z + math.sin(angle) * out
				)
			)
			at.Parent = plane
			local width = RANDOM:NextNumber(fx.Size.Min, fx.Size.Max)
			local moon = Instance.new("ParticleEmitter")
			moon.Texture = fx.Texture
			moon.Enabled = false
			moon.LockedToPart = true
			moon.Speed = NumberRange.new(0)
			moon.Lifetime = NumberRange.new(fx.Lifetime)
			moon.Rotation = NumberRange.new(0, 360)
			moon.RotSpeed = NumberRange.new(side * 60, side * 140)
			-- A ParticleEmitter's Size is half the drawn width.
			moon.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, width * 0.2),
				NumberSequenceKeypoint.new(0.2, width * 0.55),
				NumberSequenceKeypoint.new(1, width * 0.4),
			})
			moon.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(0.55, 0.1),
				NumberSequenceKeypoint.new(1, 1),
			})
			moon.LightEmission = 0.4
			moon.LightInfluence = 0
			moon.Brightness = 2
			moon.Parent = at
			local spark = Instance.new("ParticleEmitter")
			spark.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			spark.Enabled = false
			spark.Color = ColorSequence.new(fx.Spark)
			spark.Speed = NumberRange.new(3, 9)
			spark.SpreadAngle = Vector2.new(180, 180)
			spark.Lifetime = NumberRange.new(0.2, 0.45)
			spark.Size = NumberSequence.new(0.5, 0)
			spark.LightEmission = 0.8
			spark.LightInfluence = 0
			spark.Parent = at
			task.delay(along * def.Fx.Seconds, function()
				moon:Emit(1)
				spark:Emit(3)
			end)
		end
	end)
end

-- `id` is the Katana or the Moon Reaper: it picks the blade and the colour of the slash.
function WeaponFxController:_swing(userId: number, aim: number, range: number, arc: number, id: string)
	local player = Players:GetPlayerByUserId(userId)
	local body = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not body then
		return
	end
	local half = math.rad(arc) / 2
	local katana = self._katanas[player]
	local side = if katana then -katana.swing.side else 1
	if katana and katana.id ~= id then
		katana.blade:Destroy() -- evolved: the scythe takes the Katana's place
		katana = nil
	end
	if not katana then
		katana = newKatana(id)
		katana.angle, katana.roll = aim - side * half, SwingPose.rollFor(side)
		katana.lift, katana.bank, katana.lean = 0, 0, 0
		self._katanas[player] = katana
	end
	fit(katana, range)
	local colors = Config.Weapons[id].Fx
	katana.trail.Color = ColorSequence.new(colors.TrailColorStart, colors.TrailColorEnd)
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
		-- The sound is a hit's: a cut through nothing (`quiet`, the Moon Reaper) is silent.
		if player == Players.LocalPlayer and not katana.swing.quiet then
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
	self:_ring(folder, flat[2], flat[3], radius, fx.Color, fx.Ring, 0.7)
	self:_ring(folder, flat[2], flat[3], radius * 0.6, fx.Pale, fx.Ring, 0.45)
	self:_pop(folder, at, fx.Pale, fx.PopSize, fx.Pop, 0.6)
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
	local start = math.min(BOLT_FX.Start, shot[3])
	local orb =
		newOrb(RED_ORB, BOLT_FX, Vector3.new(flat[2] + shot[1] * start, Config.Enemy.Y, flat[3] + shot[2] * start))
	self:_boltLook(folder, orb)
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
		-- Starts Fx.Start studs out, in front of the player, as a kunai does.
		local travelled = math.min(BOLT_FX.Start + (now - bolt.born) * speed, bolt.length)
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

local RING_FILL = 0.73 -- share of the ring texture's width the ring itself spans (MageRing_glow.png)

-- A flat picture lying on the ground: an invisible part with the image on its top face, `side` studs across (as the Whip's
-- swing is). The canvas has a fixed size, so a big circle does not make a big texture.
local function groundPic(
	folder: Instance,
	x: number,
	y: number,
	z: number,
	side: number,
	image: string,
	color: Color3
): (Part, ImageLabel)
	local plane = Instance.new("Part")
	plane.Anchored = true
	plane.Transparency = 1
	plane.CanCollide, plane.CanQuery, plane.CanTouch, plane.CastShadow = false, false, false, false
	plane.Size = Vector3.new(side, 0.05, side)
	plane.CFrame = CFrame.new(x, y, z)
	local screen = Instance.new("SurfaceGui")
	screen.Face = Enum.NormalId.Top
	screen.LightInfluence = 0
	screen.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	screen.CanvasSize = Vector2.new(512, 512)
	screen.Parent = plane
	local picture = Instance.new("ImageLabel")
	picture.BackgroundTransparency = 1
	picture.Size = UDim2.fromScale(1, 1)
	picture.Image = image
	picture.ImageColor3 = color
	picture.Parent = screen
	plane.Parent = folder
	return plane, picture
end

-- One of the owner's weapon models as an anchored part `width` studs across its wide side, not yet parented. A model that
-- is missing is drawn as a glowing ball of that width instead, so its weapon still shows something.
local function modelPart(source: MeshPart?, width: number, color: Color3): BasePart
	local part: BasePart
	if source then
		part = source:Clone()
		part.Size = source.Size * (width / math.max(source.Size.X, source.Size.Y))
	else
		local ball = Instance.new("Part")
		ball.Shape = Enum.PartType.Ball
		ball.Material = Enum.Material.Neon
		ball.Color = color
		ball.Size = Vector3.one * width
		part = ball
	end
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	return part
end

-- Upright at `position` with its front to the camera, so a flat model is seen face on.
local function faceCamera(position: Vector3): CFrame
	local camera = workspace.CurrentCamera
	local away = if camera
		then Vector3.new(camera.CFrame.Position.X - position.X, 0, camera.CFrame.Position.Z - position.Z)
		else Vector3.zero
	if away.Magnitude < 1e-3 then
		return CFrame.new(position)
	end
	return CFrame.lookAt(position, position + away.Unit)
end

-- A Trail behind `part`, `width` studs across, textured with `image`.
local function trailOn(part: BasePart, image: string, color: Color3, width: number, seconds: number): Trail
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0, width / 2, 0), Vector3.new(0, -width / 2, 0)
	a0.Parent, a1.Parent = part, part
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Texture = image
	trail.TextureMode = Enum.TextureMode.Stretch
	trail.FaceCamera = true
	trail.LightEmission = 1
	trail.LightInfluence = 0
	trail.Color = ColorSequence.new(color)
	trail.Transparency = NumberSequence.new(0.1, 1)
	trail.Lifetime = seconds
	trail.Parent = part
	return trail
end

-- A Beam from `a0` to `a1`, `width` studs across, its texture scrolling at `speed` studs a second.
local function beamLine(
	parent: Instance,
	a0: Attachment,
	a1: Attachment,
	image: string,
	color: Color3,
	width: number,
	speed: number,
	transparency: number
)
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a0, a1
	beam.Texture = image
	beam.TextureMode = Enum.TextureMode.Wrap
	beam.TextureLength = width * 4 -- the texture is 4 times as long as it is wide
	beam.TextureSpeed = speed
	beam.Color = ColorSequence.new(color)
	beam.Transparency = NumberSequence.new(transparency)
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.FaceCamera = true
	beam.Segments = 1
	beam.Width0, beam.Width1 = width, width
	beam.Parent = parent
	return beam
end

-- A glow ring that opens on the ground from a small one to `radius` (where the ring itself ends) and fades.
function WeaponFxController:_ring(
	folder: Folder,
	x: number,
	z: number,
	radius: number,
	color: Color3,
	image: string,
	seconds: number,
	startAlpha: number?
)
	local plane, picture = groundPic(folder, x, 0.45, z, radius * 0.4 / RING_FILL, image, color)
	picture.ImageTransparency = startAlpha or 0.1
	local side = radius * 2 / RING_FILL
	TweenService:Create(plane, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(side, 0.05, side),
	}):Play()
	TweenService:Create(picture, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { ImageTransparency = 1 }):Play()
	Debris:AddItem(plane, seconds)
end

-- A flipbook burst at a point: one particle `size` studs across that plays the 4 x 4 sheet once.
function WeaponFxController:_pop(
	folder: Folder,
	position: Vector3,
	color: Color3,
	size: number,
	image: string,
	lightEmission: number?
)
	local holder = neonPart(folder, color, Vector3.one * 0.2, CFrame.new(position))
	holder.Transparency = 1
	emit(holder, {
		Texture = image,
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
		FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Color = ColorSequence.new(color),
		LightEmission = lightEmission or 1,
		LightInfluence = 0,
		Size = NumberSequence.new(size / 2), -- the emitter's Size is half the drawn width
		Lifetime = NumberRange.new(0.5),
		Speed = NumberRange.new(0),
		Rate = 0,
	}):Emit(1)
	Debris:AddItem(holder, 0.7)
end

-- Frost Nova: a ring opening to the edge of the circle that hits, the model lying flat under it, turning, growing and
-- fading, ice shards flying out and snow rising. A look only.
function WeaponFxController:_frost(folder: Folder, x: number, z: number, radius: number)
	local fx = Config.Weapons.FrostNova.Fx
	self:_ring(folder, x, z, radius, fx.Color, fx.Ring, fx.Seconds * 0.6)
	local flake = modelPart(FROST, radius * 1.6, fx.Color)
	local at = CFrame.new(x, 0.7, z)
	flake.CFrame = at * LAY_FLAT
	flake.Transparency = 0.15
	flake.Parent = folder
	TweenService:Create(flake, TweenInfo.new(fx.Seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = flake.Size * 1.3,
		Transparency = 1,
		CFrame = at * CFrame.Angles(0, math.pi / 2, 0) * LAY_FLAT,
	}):Play()
	Debris:AddItem(flake, fx.Seconds)
	local shards = field(folder, x, z, radius * 0.3)
	emit(shards, {
		Texture = SPARK,
		Color = ColorSequence.new(Color3.new(1, 1, 1), fx.Color),
		LightEmission = 0.4,
		Size = NumberSequence.new(1.2, 0),
		Lifetime = NumberRange.new(fx.Seconds * 0.5, fx.Seconds * 0.7),
		Speed = NumberRange.new(radius / (fx.Seconds * 0.6) * 0.7, radius / (fx.Seconds * 0.6)),
		Shape = Enum.ParticleEmitterShape.Disc,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		EmissionDirection = Enum.NormalId.Top,
		Rate = 0,
	}):Emit(40)
	local snow = field(folder, x, z, radius)
	emit(
		snow,
		rising({
			Texture = SPARK,
			Color = ColorSequence.new(Color3.new(1, 1, 1)),
			LightEmission = 0.5,
			Size = NumberSequence.new(0.5, 0),
			Lifetime = NumberRange.new(0.8, 1.4),
			Speed = NumberRange.new(2, 6),
			Rate = 0,
		})
	):Emit(30)
	Debris:AddItem(shards, 1.6)
	Debris:AddItem(snow, 1.6)
end

-- An ice block over each frozen enemy at the x, z pairs of swing (after its seconds), snapping shut and lying until the
-- freeze ends. At most Fx.MaxBlocks are drawn. A look only.
function WeaponFxController:_iceBlocks(folder: Folder, swing: { number })
	local fx = Config.Weapons.FrostNova.Fx
	local seconds = swing[1]
	local size = Vector3.one * fx.BlockSize
	for k = 2, math.min(#swing - 1, 2 * fx.MaxBlocks), 2 do
		local at = CFrame.new(swing[k], fx.BlockSize / 2, swing[k + 1])
			* CFrame.Angles(0, math.random() * math.pi, (math.random() - 0.5) * 0.3)
		local block = neonPart(folder, fx.BlockColor, size * 0.5, at)
		block.Material = Enum.Material.Ice
		block.Transparency = fx.BlockAlpha
		TweenService:Create(block, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = size,
		}):Play()
		Debris:AddItem(block, seconds)
	end
end

-- The ice shattering at the x, z pairs of swing (after its 0): shards fly from each, with a pale burst at the first
-- Fx.MaxBursts. At most Fx.MaxBlocks spots are drawn. A look only.
function WeaponFxController:_shatter(folder: Folder, swing: { number })
	local fx = Config.Weapons.FrostNova.Fx
	for k = 2, math.min(#swing - 1, 2 * fx.MaxBlocks), 2 do
		local x, z = swing[k], swing[k + 1]
		local holder = neonPart(folder, fx.Color, Vector3.one * fx.BlockSize * 0.6, CFrame.new(x, fx.BlockSize / 2, z))
		holder.Transparency = 1
		emit(holder, {
			Texture = SPARK,
			Color = ColorSequence.new(Color3.new(1, 1, 1), fx.Color),
			LightEmission = 0.4,
			Size = NumberSequence.new(0.9, 0),
			Lifetime = NumberRange.new(0.35, 0.6),
			Speed = NumberRange.new(10, 18),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -40, 0),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-360, 360),
			Rate = 0,
		}):Emit(10)
		if k <= 2 * fx.MaxBursts then
			self:_pop(folder, Vector3.new(x, fx.BlockSize / 2, z), fx.Color, fx.BlockSize * 2.2, fx.Pop, 0.4)
		end
		Debris:AddItem(holder, 0.7)
	end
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
	self:_ring(folder, x, z, radius, BOLT_FX.Blast, BOLT_FX.Ring, 0.4)
	self:_pop(folder, Vector3.new(x, 2, z), BOLT_FX.Blast, radius * 1.6, BOLT_FX.Pop, BOLT_FX.LightEmission)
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

-- Red's bolt: a red swirl spinning on the orb, and a burst where it leaves the player. A look only.
function WeaponFxController:_boltLook(folder: Folder, orb: BasePart)
	emit(orb, {
		Texture = BOLT_FX.Swirl,
		Color = ColorSequence.new(BOLT_FX.Blast),
		LightEmission = BOLT_FX.LightEmission,
		LightInfluence = 0,
		Size = NumberSequence.new(BOLT_FX.SwirlSize / 2, BOLT_FX.SwirlSize / 4), -- Size is half the drawn width
		Transparency = NumberSequence.new(0.1, 1),
		Lifetime = NumberRange.new(0.15),
		Speed = NumberRange.new(0),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(720),
		LockedToPart = true, -- the orb flies fast: the swirl stays on it
		Rate = 40,
	})
	self:_pop(folder, orb.Position, BOLT_FX.Blast, 6, BOLT_FX.Pop, BOLT_FX.LightEmission)
end

-- Dragon Slash: a purple wind vortex (a body flipbook and its bright core, turned the same random way) out to the edge
-- of the circle the server hit, with a ring and a burst of sparks flying out to it. A look only.
function WeaponFxController:_dragonSlash(folder: Folder, flat: { number }, radius: number)
	local fx = Config.Weapons.DragonSlash.Fx
	local facing = math.random() * 2 * math.pi
	self:_lash(folder, flat, { facing, radius }, fx.Vortex)
	self:_lash(folder, flat, { facing, radius }, fx.Core)
	self:_wave(folder, flat[2], flat[3], radius, fx.Ring)
	local holder = field(folder, flat[2], flat[3], radius * 0.3)
	local speed = radius / fx.SparkSeconds
	emit(holder, {
		Texture = SPARK,
		Color = ColorSequence.new(fx.Vortex.Color),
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

-- A part that only carries pictures and particles: invisible, and nothing collides with it.
local function ghost(folder: Instance, size: Vector3): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.Transparency = 1
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.Size = size
	part.Parent = folder
	return part
end

-- Puts `build`'s result on the front and the back of an upright part, unlit, so it is seen from both sides.
local function bothFaces(part: Part, canvas: Vector2, build: () -> GuiObject)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local screen = Instance.new("SurfaceGui")
		screen.Face = face
		screen.LightInfluence = 0
		screen.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		screen.CanvasSize = canvas
		build().Parent = screen
		screen.Parent = part
	end
end

-- An upright paper talisman, seen from both sides (Blast Tag, Chain Talisman). It starts small; the caller places it and
-- tweens it to the size returned.
local function newPaper(folder: Folder): (Part, Vector3)
	local fx = Config.Weapons.BlastTag.Fx
	local size = Vector3.new(fx.TalismanSize.X, fx.TalismanSize.Y, 0.05)
	local paper = ghost(folder, size * 0.1)
	bothFaces(paper, Vector2.new(128, 256), function()
		local picture = Instance.new("ImageLabel")
		picture.BackgroundTransparency = 1
		picture.Size = UDim2.fromScale(1, 1)
		picture.Image = fx.Talisman
		return picture
	end)
	return paper, size
end

-- Everything of one Sanctuary of `radius` studs, built at the origin of `folder`; _poseSanctuaries moves it every frame.
local function newSanctuary(folder: Folder, radius: number)
	local fx = Config.Weapons.Sanctuary.Fx
	local holder = Instance.new("Folder")
	holder.Parent = folder
	local ring = groundPic(holder, 0, 0.12, 0, radius / fx.RingFill, fx.Ring, Color3.new(1, 1, 1))
	local lotus = groundPic(holder, 0, 0.16, 0, radius * fx.LotusScale, fx.Lotus, Color3.new(1, 1, 1))
	-- The curtain: flat strips round the edge, each fading to nothing upward.
	local wall = {}
	local chord = 2 * radius * math.sin(math.pi / fx.WallParts)
	for i = 1, fx.WallParts do
		local strip = ghost(holder, Vector3.new(chord, fx.Wall, 0.05))
		bothFaces(strip, Vector2.new(16, 64), function()
			local light = Instance.new("Frame")
			light.Size = UDim2.fromScale(1, 1)
			light.BorderSizePixel = 0
			light.BackgroundColor3 = fx.Color
			local fade = Instance.new("UIGradient")
			fade.Rotation = 90 -- top to bottom
			fade.Transparency = NumberSequence.new(1, 0.45)
			fade.Parent = light
			return light
		end)
		local angle = i / fx.WallParts * 2 * math.pi
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local foot = out * radius + Vector3.new(0, fx.Wall / 2, 0)
		wall[i] = { part = strip, at = CFrame.lookAt(foot, foot + out) }
	end
	local talismans = {}
	for i = 1, fx.Talismans do
		local paper = ghost(holder, Vector3.new(fx.TalismanSize.X, fx.TalismanSize.Y, 0.05))
		bothFaces(paper, Vector2.new(128, 256), function()
			local picture = Instance.new("ImageLabel")
			picture.BackgroundTransparency = 1
			picture.Size = UDim2.fromScale(1, 1)
			picture.Image = fx.Talisman
			return picture
		end)
		talismans[i] = paper
	end
	local motes = ghost(holder, Vector3.new(radius * 2, 0.1, radius * 2))
	emit(
		motes,
		rising({
			Texture = SPARK,
			Color = ColorSequence.new(fx.Accent, fx.Color),
			LightEmission = 0.8,
			Size = NumberSequence.new(0.8, 0),
			Lifetime = NumberRange.new(0.6, 1.2),
			Speed = NumberRange.new(2, 6),
			Rate = fx.Motes,
		})
	)
	return {
		holder = holder,
		radius = radius,
		ring = ring,
		lotus = lotus,
		wall = wall,
		talismans = talismans,
		motes = motes,
	}
end

-- The holy circle lies under every player who has the attribute Sanctuary (its radius, set by the server) while the run
-- goes and they are standing. A look only; the server does the burning, the pushing and the guarding.
function WeaponFxController:_poseSanctuaries(folder: Folder, now: number)
	local fx = Config.Weapons.Sanctuary.Fx
	for player, aura in self._sanctuaries do
		if not player.Parent then
			aura.holder:Destroy()
			self._sanctuaries[player] = nil
		end
	end
	for _, player in Players:GetPlayers() do
		local radius = player:GetAttribute("Sanctuary")
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local aura = self._sanctuaries[player]
		if aura and not (radius == aura.radius and root and self._running and not player:GetAttribute("Down")) then
			aura.holder:Destroy() -- put away, or the Reach item grew it
			self._sanctuaries[player] = nil
			aura = nil
		end
		if not (radius and root and self._running) or player:GetAttribute("Down") then
			continue
		end
		if not aura then
			aura = newSanctuary(folder, radius)
			self._sanctuaries[player] = aura
		end
		local centre = CFrame.new(root.Position.X, 0, root.Position.Z) -- the top of the floor is at y = 0
		local turned = centre * CFrame.Angles(0, now * fx.Spin, 0)
		aura.ring.CFrame = turned + Vector3.new(0, 0.12, 0)
		aura.lotus.CFrame = centre * CFrame.Angles(0, -2 * now * fx.Spin, 0) + Vector3.new(0, 0.16, 0)
		aura.motes.CFrame = centre + Vector3.new(0, 0.3, 0)
		for _, strip in aura.wall do
			strip.part.CFrame = turned * strip.at
		end
		for i, paper in aura.talismans do
			local angle = now * fx.Orbit + i / fx.Talismans * 2 * math.pi
			local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
			local bob = fx.Wall + 0.4 * math.sin(now * 2.5 + i * 1.7)
			local at = centre.Position + out * radius + Vector3.new(0, bob, 0)
			paper.CFrame = CFrame.lookAt(at, at + out)
		end
	end
end

-- A ring of light running from the middle of a Sanctuary out to its edge, as it hits.
function WeaponFxController:_holyPulse(folder: Folder, x: number, z: number, radius: number)
	local fx = Config.Weapons.Sanctuary.Fx
	local side = radius * 2 / fx.PulseFill
	local plane, picture = groundPic(folder, x, 0.2, z, side * 0.35, fx.Pulse, fx.Accent)
	local info = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(plane, info, { Size = Vector3.new(side, 0.05, side) }):Play()
	TweenService:Create(picture, info, { ImageTransparency = 1 }):Play()
	Debris:AddItem(plane, 0.4)
end

-- Blast Tag: the paper that hangs where the blast will be, for `seconds`.
function WeaponFxController:_hang(folder: Folder, x: number, z: number, seconds: number)
	local paper, size = newPaper(folder)
	local at = CFrame.new(x, 2.6, z) * CFrame.Angles(0, RANDOM:NextNumber(0, math.pi * 2), 0)
	paper.CFrame = at
	local pop = TweenInfo.new(seconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	TweenService:Create(paper, pop, { Size = size, CFrame = at * CFrame.Angles(0, math.rad(160), 0) }):Play()
	Debris:AddItem(paper, seconds)
end

-- Chain Talisman's star, for `seconds`: a talisman drops on each corner, a chain shoots from each to the second one on,
-- and a ring on the ground shows what is held.
function WeaponFxController:_formation(folder: Folder, x: number, z: number, seconds: number, radius: number)
	local fx = Config.Weapons.ChainTalisman.Fx
	local center = Vector3.new(x, 2.6, z)
	local points = starPoints(x, z, radius)
	local holder = ghost(folder, Vector3.one)
	holder.Position = center
	for k, point in points do
		local paper, size = newPaper(folder)
		local landed = CFrame.lookAt(point, center)
		paper.CFrame = landed + Vector3.new(0, 10, 0)
		local drop = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, (k - 1) * fx.Drop)
		TweenService:Create(paper, drop, { Size = size, CFrame = landed }):Play()
		Debris:AddItem(paper, seconds)

		local first, last = Instance.new("Attachment"), Instance.new("Attachment")
		first.Position, last.Position = point - center, point - center
		first.Parent, last.Parent = holder, holder
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = first, last
		beam.Texture = fx.Chain
		beam.TextureMode = Enum.TextureMode.Wrap
		beam.TextureLength = 4
		beam.TextureSpeed = 3
		beam.Color = ColorSequence.new(fx.ChainColor)
		beam.Width0, beam.Width1 = 1.4, 1.4
		beam.Transparency = NumberSequence.new(0)
		beam.LightEmission = 0.4
		beam.LightInfluence = 0
		beam.Brightness = 2
		beam.FaceCamera = true
		beam.Parent = holder
		local shoot = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, fx.ShootAfter)
		TweenService:Create(last, shoot, { Position = points[(k + 1) % 5 + 1] - center }):Play()
	end
	Debris:AddItem(holder, seconds)
	local side = radius * 2 / RING_FILL
	local plane, picture = groundPic(folder, x, 0.18, z, side, Config.Weapons.BlastTag.Fx.Ring, fx.ChainColor)
	picture.ImageTransparency = 1
	TweenService:Create(picture, TweenInfo.new(seconds / 2), { ImageTransparency = 0 }):Play()
	Debris:AddItem(plane, seconds)
end

-- Their blast: a star burst, a ring run out to the edge of what it hit and scraps of paper flying. No light and few
-- particles, since thirty chained ones can follow one another.
function WeaponFxController:_talismanBurst(folder: Folder, x: number, z: number, radius: number)
	local fx = Config.Weapons.BlastTag.Fx
	self:_pop(folder, Vector3.new(x, 2, z), fx.Color, radius * 2, fx.Burst, 0.6)
	local side = radius * 2 / 0.73 -- the ring is 0.73 of its picture's width
	local plane, picture = groundPic(folder, x, 0.2 + RANDOM:NextNumber(0, 0.05), z, side * 0.3, fx.Ring, fx.Core)
	local info = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(plane, info, { Size = Vector3.new(side, 0.05, side) }):Play()
	TweenService:Create(picture, info, { ImageTransparency = 1 }):Play()
	Debris:AddItem(plane, 0.35)
	local holder = ghost(folder, Vector3.one)
	holder.Position = Vector3.new(x, 2, z)
	emit(holder, {
		Texture = fx.Talisman,
		LightEmission = 0.3,
		LightInfluence = 0,
		Size = NumberSequence.new(0.9, 0.3),
		Squash = NumberSequence.new(0.5), -- taller than wide, as the paper is
		Lifetime = NumberRange.new(0.35, 0.6),
		Speed = NumberRange.new(radius * 1.5, radius * 3),
		SpreadAngle = Vector2.new(180, 180),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-400, 400),
		Drag = 4,
		Rate = 0,
	}):Emit(6)
	emit(holder, {
		Texture = FIRE,
		Color = ColorSequence.new(fx.Core, fx.Color),
		LightEmission = 0.6,
		Size = NumberSequence.new(radius * 0.2, radius * 0.35),
		Transparency = NumberSequence.new(0.1, 1),
		Lifetime = NumberRange.new(0.25, 0.45),
		Speed = NumberRange.new(radius, radius * 2),
		SpreadAngle = Vector2.new(180, 180),
		Rate = 0,
	}):Emit(8)
	Debris:AddItem(holder, 0.7)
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

-- A patch of Fire Steps for `seconds`: small cel flames and embers drifting up, over the ground that burns. Nothing lies
-- on the ground (owner, 2026-12-25).
function WeaponFxController:_burn(folder: Folder, flat: { number }, seconds: number, radius: number)
	local player = Players:GetPlayerByUserId(flat[1])
	if not player then
		return
	end
	local fx = Config.Weapons.FireSteps.Fx
	local holder = field(folder, flat[2], flat[3], radius) -- unseen: the flames rise from it
	local flames = emit(
		holder,
		rising({
			Texture = fx.Fire,
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
			FlipbookMode = Enum.ParticleFlipbookMode.Loop,
			FlipbookFramerate = NumberRange.new(16, 24),
			FlipbookStartRandom = true,
			LightEmission = 0.15, -- coloured already; more turns it pale over the green ground (MISTAKE_INDEX 22)
			-- half the drawn width: grows to about 1.5 studs and shrinks away as it rises
			Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.25),
				NumberSequenceKeypoint.new(0.3, 0.75),
				NumberSequenceKeypoint.new(1, 0.15),
			}),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.2),
				NumberSequenceKeypoint.new(0.7, 0.3),
				NumberSequenceKeypoint.new(1, 1),
			}),
			Lifetime = NumberRange.new(0.5, 0.8),
			Speed = NumberRange.new(1.5, 3.5),
			Rotation = NumberRange.new(-15, 15),
			Rate = fx.Flames,
		})
	)
	local embers = emit(
		holder,
		rising({
			Texture = SPARK,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 230, 120)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 130, 30)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 40, 10)),
			}),
			LightEmission = 1,
			Size = NumberSequence.new(0.22, 0),
			Lifetime = NumberRange.new(1, 1.6),
			Speed = NumberRange.new(2, 4),
			Drag = 1,
			Acceleration = Vector3.new(0, 2, 0),
			SpreadAngle = Vector2.new(25, 25),
			Rate = fx.Embers,
		})
	)
	flames:Emit(5)
	embers:Emit(6)
	table.insert(self._marks, {
		root = holder,
		part = holder,
		emitters = { flames, embers },
		player = player,
		fade = 1, -- unseen already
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
			Debris:AddItem(mark.root, 1.6) -- the longest particle (Fire Steps' embers)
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
-- One kunai, KunaiFan's model with a streak as `fx` says, not yet parented.
local function newKunai(fx): BasePart
	local part = KUNAI:Clone()
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.Size = KUNAI.Size * (fx.Length / KUNAI.Size.Y)
	local half = (fx.TrailWidth or 1) / 2
	local left, right = Instance.new("Attachment"), Instance.new("Attachment")
	left.Position, right.Position = Vector3.new(-half, 0, 0), Vector3.new(half, 0, 0)
	left.Parent, right.Parent = part, part
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = left, right
	trail.Color = ColorSequence.new(fx.TrailColor, fx.TrailColorEnd or fx.TrailColor)
	trail.Transparency = NumberSequence.new(fx.TrailFrom or 0.3, 1)
	trail.LightEmission = fx.TrailEmission or 0.4
	trail.LightInfluence = 0
	trail.Lifetime = fx.TrailSeconds
	trail.Parent = part
	return part
end

function WeaponFxController:_throwKunai(folder: Folder, flat: { number }, shot: { number })
	local fx = Config.Weapons.KunaiFan.Fx
	local part = newKunai(fx)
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

-- Shadow Dance: every kunai of a throw, flying its own bouncing path. A look only; the server cuts along the same paths.
function WeaponFxController:_bounceKunai(folder: Folder, flat: { number }, shot: { number })
	local fx = Config.Weapons.ShadowDance.Fx
	local per = shot[1]
	for first = 2, #shot, per do
		local part = newKunai(fx)
		local bouncer = {
			part = part,
			path = { flat[2], flat[3], table.unpack(shot, first, first + per - 1) },
			born = self._time,
		}
		table.insert(self._bouncers, bouncer)
		part.Parent = folder
	end
	self:_flyBouncers(self._time)
end

function WeaponFxController:_flyBouncers(now: number)
	local def = Config.Weapons.ShadowDance
	for n = #self._bouncers, 1, -1 do
		local kunai = self._bouncers[n]
		local travelled = def.Fx.Start + (now - kunai.born) * def.Speed
		-- The piece of the path just before where it is now gives the spot and the way it points.
		local flying = Bounce.walk(kunai.path, travelled - 0.1, travelled, function(x, z, dx, dz, length)
			local at = Vector3.new(x + dx * length, Config.Enemy.Y, z + dz * length)
			kunai.part.CFrame = CFrame.lookAlong(at, Vector3.new(dx, 0, dz)) * LAY_FLAT
		end)
		if not flying then
			kunai.part.Transparency = 1
			Debris:AddItem(kunai.part, def.Fx.TrailSeconds) -- the end of the trail
			table.remove(self._bouncers, n)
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

-- Arcane Missiles: one violet model for each of the shot's own targets (the first `targets` groups of `flat`), flying from
-- the player along a curve that bulges up and to alternate sides, with a streak behind and a burst where it lands. A look
-- only. They age on self._time, so a pause holds them.
function WeaponFxController:_launchMissiles(folder: Folder, flat: { number }, targets: number)
	local player = Players:GetPlayerByUserId(flat[1])
	local body = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not body then
		return
	end
	local fx = Config.Weapons.ArcaneMissiles.Fx
	local from = body.Position + Vector3.new(0, 2, 0)
	local count = 0
	for k = 4, math.min(#flat, 3 + 4 * targets), 4 do
		count += 1
		local to = Vector3.new(flat[k + 1], Config.Enemy.Y + 1, flat[k + 2])
		local across = (to - from):Cross(Vector3.yAxis)
		local side = if across.Magnitude > 1e-3
			then across.Unit * fx.Bend * (if count % 2 == 0 then 1 else -1)
			else Vector3.zero
		local part = modelPart(MISSILE, fx.ModelSize, fx.Color)
		-- The model is a grey plastic mesh, which drew a dark tip on a bright streak (owner, 2026-12-24).
		part.Material, part.Color = Enum.Material.Neon, fx.Color
		part.CFrame = faceCamera(from)
		local streak = trailOn(part, fx.Trail, fx.Color, fx.TrailWidth, 0.3)
		streak.Brightness = fx.Brightness
		emit(part, {
			Texture = SPARK,
			Color = ColorSequence.new(fx.Color),
			Brightness = fx.Brightness,
			LightEmission = 0.6,
			Size = NumberSequence.new(0.5, 0),
			Lifetime = NumberRange.new(0.25, 0.4),
			Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(180, 180),
			Rate = 40,
		})
		part.Parent = folder
		table.insert(self._missiles, {
			part = part,
			folder = folder,
			from = from,
			mid = (from + to) / 2 + Vector3.new(0, fx.Bend, 0) + side,
			to = to,
			born = self._time,
			seconds = math.max(0.1, (to - from).Magnitude / fx.Speed),
		})
	end
end

function WeaponFxController:_flyMissiles(now: number)
	local fx = Config.Weapons.ArcaneMissiles.Fx
	for n = #self._missiles, 1, -1 do
		local m = self._missiles[n]
		local t = (now - m.born) / m.seconds
		if t >= 1 then
			self:_pop(m.folder, m.to, fx.Color, fx.PopSize, fx.Pop)
			m.part:Destroy()
			table.remove(self._missiles, n)
		else
			local u = 1 - t
			-- a quadratic curve through the bend
			m.part.CFrame = faceCamera(m.from * (u * u) + m.mid * (2 * u * t) + m.to * (t * t))
		end
	end
end

-- Void Orb, for `seconds`: a black whirl turning on the ground, black smoke and violet sparks sucked in from the edge,
-- and a black hole hanging over the middle: a dark haze, a violet rim turning round it and a black heart. Everything
-- dark has LightEmission 0, so it covers the ground instead of adding light; only the thin violet parts glow. A look
-- only; the burst at the end is a Fired of its own.
function WeaponFxController:_voidOrb(folder: Folder, x: number, z: number, seconds: number, radius: number)
	local fx = Config.Weapons.VoidOrb.Fx
	local whirl, picture = groundPic(folder, x, 0.45, z, radius * 2, fx.Hole, fx.Dark)
	picture.ImageTransparency = 0.15
	picture.ImageRectSize = Vector2.new(256, 256)
	table.insert(self._sweeps, {
		plane = whirl,
		picture = picture,
		born = self._time,
		seconds = seconds,
		grid = 4,
		frames = 16,
		loops = seconds, -- one turn of the sheet a second
	})
	self:_playSweeps(self._time)
	local orb = neonPart(folder, fx.Color, Vector3.one * fx.Core * 4, CFrame.new(x, Config.Enemy.Y + fx.Core, z))
	orb.Transparency = 1
	local middle = Instance.new("Attachment") -- an emitter under it spawns at one point, not all over the part
	middle.Parent = orb
	-- one particle held in place, a new one fading in over the old: `size` is half the drawn width
	local function hold(image: string, color: Color3, size: number, spin: number, light: number, front: number)
		emit(middle, {
			Texture = image,
			Color = ColorSequence.new(color),
			LightEmission = light,
			LightInfluence = 0,
			Size = NumberSequence.new(size),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.25, 0),
				NumberSequenceKeypoint.new(0.75, 0),
				NumberSequenceKeypoint.new(1, 1),
			}),
			Lifetime = NumberRange.new(0.6),
			Speed = NumberRange.new(0),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(spin),
			ZOffset = front,
			LockedToPart = true,
			Rate = 5,
		}):Emit(1)
	end
	hold(fx.Glow, fx.Dark, fx.Core * 2.6, 0, 0, 1) -- the dark haze round the hole
	hold(fx.Swirl, fx.Color, fx.Core * 1.7, -260, fx.LightEmission, 1.5) -- the violet rim
	hold(fx.Swirl, fx.Dark, fx.Core * 1.3, -480, 0, 2)
	hold(fx.Heart, Color3.new(0, 0, 0), fx.Core * 1.2, 70, 0, 2.5)
	emit(orb, {
		Texture = SPARK,
		Color = ColorSequence.new(PALE_VOID, fx.Color),
		LightEmission = fx.LightEmission,
		LightInfluence = 0,
		Size = NumberSequence.new(0.6, 0),
		Lifetime = NumberRange.new(0.4),
		Speed = NumberRange.new(fx.Core * 5), -- from the part's surface to its middle in one lifetime
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		ZOffset = 3,
		Rate = 25,
	})
	Debris:AddItem(orb, seconds)
	local holder = field(folder, x, z, radius)
	local smoke = emit(holder, {
		Texture = SMOKE,
		Color = ColorSequence.new(fx.Dark),
		LightEmission = 0,
		LightInfluence = 0,
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.2),
			NumberSequenceKeypoint.new(1, 0.2),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 0.35),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Lifetime = NumberRange.new(0.7, 0.9),
		Speed = NumberRange.new(radius / 0.8),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-120, 120),
		Shape = Enum.ParticleEmitterShape.Disc,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		EmissionDirection = Enum.NormalId.Top,
		Rate = 30,
	})
	local sparks = emit(holder, {
		Texture = SPARK,
		Color = ColorSequence.new(fx.Color),
		LightEmission = fx.LightEmission,
		LightInfluence = 0,
		Size = NumberSequence.new(0.7, 0),
		Lifetime = NumberRange.new(0.6, 0.8),
		Speed = NumberRange.new(radius / 0.7),
		Shape = Enum.ParticleEmitterShape.Disc,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		EmissionDirection = Enum.NormalId.Top,
		Rate = 20,
	})
	task.delay(seconds, function()
		smoke.Enabled = false
		sparks.Enabled = false
	end)
	Debris:AddItem(holder, seconds + 1)
end

-- The burst that ends a Void Orb: a black star and a black spiral thrown open, a dark ring out to the edge of the pull
-- and violet sparks, so the dark reads against any ground.
function WeaponFxController:_voidBurst(folder: Folder, x: number, z: number, radius: number)
	local fx = Config.Weapons.VoidOrb.Fx
	self:_ring(folder, x, z, radius, fx.Color, fx.Ring, 0.45)
	self:_pop(folder, Vector3.new(x, 2, z), fx.Dark, radius * 1.4, fx.Pop, 0)
	local holder = neonPart(folder, fx.Color, Vector3.one * 0.2, CFrame.new(x, Config.Enemy.Y + fx.Core, z))
	holder.Transparency = 1
	emit(holder, {
		Texture = fx.Swirl,
		Color = ColorSequence.new(fx.Dark),
		LightEmission = 0,
		LightInfluence = 0,
		Size = NumberSequence.new(fx.Core, radius),
		Transparency = NumberSequence.new(0.1, 1),
		Lifetime = NumberRange.new(0.45),
		Speed = NumberRange.new(0),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-360),
		Rate = 0,
	}):Emit(2)
	emit(holder, {
		Texture = SPARK,
		Color = ColorSequence.new(PALE_VOID, fx.Color),
		LightEmission = fx.LightEmission,
		LightInfluence = 0,
		Size = NumberSequence.new(1.2, 0),
		Lifetime = NumberRange.new(0.4, 0.7),
		Speed = NumberRange.new(radius * 1.5, radius * 3),
		SpreadAngle = Vector2.new(180, 180),
		Drag = 4,
		Rate = 0,
	}):Emit(40)
	Debris:AddItem(holder, 1)
end

-- Meteor Staff: a ring that closes on the spot for `seconds` while the meteor
-- falls onto it. A look only, on tweens, so a pause in the middle does not hold it (the server's blast waits for
-- the pause to end).
function WeaponFxController:_meteor(folder: Folder, x: number, z: number, seconds: number, radius: number)
	local fx = Config.Weapons.MeteorStaff.Fx
	local ring, ringPicture = groundPic(folder, x, 0.5, z, radius * 2 / RING_FILL, fx.Ring, fx.Color)
	ringPicture.ImageTransparency = 0.2
	TweenService:Create(ring, TweenInfo.new(seconds, Enum.EasingStyle.Linear), {
		Size = Vector3.new(radius * 0.5 / RING_FILL, 0.05, radius * 0.5 / RING_FILL),
	}):Play()
	local ball = METEOR_BALL:Clone()
	ball.Anchored = true
	ball.CanCollide, ball.CanQuery, ball.CanTouch, ball.CastShadow = false, false, false, false
	-- turned to face down; Acceleration is in world space, so it turns with it and the flames are swept up
	for _, emitter in ball:GetDescendants() do
		if emitter:IsA("ParticleEmitter") then
			local pull = emitter.Acceleration
			emitter.Acceleration = Vector3.new(pull.X, pull.Z, -pull.Y)
		end
	end
	local down = CFrame.Angles(-math.pi / 2, 0, 0)
	ball.CFrame = CFrame.new(x, fx.Height, z) * down
	ball.Parent = folder
	TweenService:Create(ball, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		CFrame = CFrame.new(x, ball.Size.Y / 2, z) * down,
	}):Play()
	Debris:AddItem(ring, seconds)
	Debris:AddItem(ball, seconds)
end

-- Where a meteor lands: the fire on the ground, grown with the blast's radius.
function WeaponFxController:_meteorBlast(folder: Folder, x: number, z: number, radius: number)
	local fx = Config.Weapons.MeteorStaff.Fx
	local crack = METEOR_CRACK:Clone()
	local holder = Instance.new("Model") -- only a Model can ScaleTo; the owner's sizes fit the radius at level 1
	crack.Parent = holder
	holder:ScaleTo(radius / Config.Weapons.MeteorStaff.Radius)
	crack.Parent = nil
	holder:Destroy()
	crack.Anchored = true
	crack.CanCollide, crack.CanQuery, crack.CanTouch, crack.CastShadow = false, false, false, false
	crack.Transparency = 1
	local at = crack:FindFirstChildWhichIsA("Attachment") :: Attachment
	crack.CFrame = CFrame.new(x, 0.45 - at.Position.Y, z) -- the emitters lie just over the ground
	crack.Parent = folder
	task.delay(fx.CrackSeconds, function()
		for _, emitter in crack:GetDescendants() do
			if emitter:IsA("ParticleEmitter") then
				emitter.Enabled = false
			end
		end
	end)
	Debris:AddItem(crack, fx.CrackSeconds + 0.6) -- the last particles live 0.5 seconds
end

-- Spirit Owl: an owl model for each owl the player holds, circling them with a trail of sparkles; each dive of the server's
-- hit sends the first `targets` owls out to their targets and back. A look only. They age on self._time, so a pause holds
-- them.
function WeaponFxController:_callOwls(folder: Folder, flat: { number }, targets: number, owls: number)
	local player = Players:GetPlayerByUserId(flat[1])
	if not player then
		return
	end
	local fx = Config.Weapons.SpiritOwl.Fx
	local set = self._owls[player]
	if not set then
		set = {}
		self._owls[player] = set
	end
	for i = #set + 1, owls do
		local part = modelPart(OWL, fx.ModelSize, fx.Color)
		part.CFrame = faceCamera(Vector3.zero)
		trailOn(part, fx.Trail, fx.Color, fx.ModelSize * 0.4, 0.4) -- _poseOwls puts it in the folder
		set[i] = { part = part, folder = folder }
	end
	for k = 1, math.min(targets, #set) do
		local at = 4 * (k - 1) + 4 -- the k-th target's id is at flat[at], its position follows
		set[k].dive = { to = Vector3.new(flat[at + 1], Config.Enemy.Y + 1, flat[at + 2]), born = self._time }
	end
end

function WeaponFxController:_poseOwls(now: number)
	local fx = Config.Weapons.SpiritOwl.Fx
	for player, set in self._owls do
		local body = player.Parent and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not player.Parent then
			for _, owl in set do
				owl.part:Destroy()
			end
			self._owls[player] = nil
		elseif not (self._running and body) or player:GetAttribute("Down") then
			for _, owl in set do
				owl.part.Parent = nil
			end
		else
			for i, owl in set do
				local angle = now * fx.TurnSpeed + (i - 1) * 2 * math.pi / #set
				local home = body.Position
					+ Vector3.new(
						math.cos(angle) * fx.Radius,
						fx.Hover + fx.Bob * math.sin(now * 3 + i),
						math.sin(angle) * fx.Radius
					)
				local at = home
				if owl.dive then
					local t = (now - owl.dive.born) / fx.DiveSeconds
					if t >= 1 then
						owl.dive = nil
					else
						at = home:Lerp(owl.dive.to, math.sin(t * math.pi))
						if t >= 0.5 and not owl.dive.landed then
							owl.dive.landed = true
							self:_pop(owl.folder, owl.dive.to, fx.Color, fx.ModelSize * 1.5, fx.Pop)
						end
					end
				end
				owl.part.CFrame = faceCamera(at)
				owl.part.Parent = owl.folder
			end
		end
	end
end

-- Prism Beam: the prism shows over the player and a white beam runs from it down to the target, where a flash goes off and
-- the rays leave in the colours of a rainbow ({ tx, tz, gap, split, ray dx, ray dz, ... } in the swing slot). Every beam
-- thins out to nothing over Fx.Seconds. A look only: the server already hit.
function WeaponFxController:_prism(folder: Folder, flat: { number }, swing: { number })
	local fx, def = Config.Weapons.PrismBeam.Fx, Config.Weapons.PrismBeam
	local player = Players:GetPlayerByUserId(flat[1])
	local root = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local top = if root
		then root.Position + Vector3.new(0, fx.Hover, 0)
		else Vector3.new(flat[2], Config.Enemy.Y + fx.Hover, flat[3])
	local prism = modelPart(PRISM, fx.ModelSize, fx.Color)
	prism.CFrame = faceCamera(top)
	prism.Parent = folder
	Debris:AddItem(prism, fx.PrismSeconds)
	local tx, tz, gap, split = swing[1], swing[2], swing[3], swing[4]
	local hit = Vector3.new(tx, fx.Height, tz)
	-- one invisible part at the origin holds every attachment, so an attachment's Position is where it is in the world
	local holder = neonPart(folder, fx.Color, Vector3.one * 0.2, CFrame.new())
	holder.Transparency = 1
	local beams = {}
	local function line(from: Vector3, to: Vector3, image: string, color: Color3, width: number, transparency: number)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = from, to
		a0.Parent, a1.Parent = holder, holder
		table.insert(beams, beamLine(holder, a0, a1, image, color, width, 3, transparency))
	end
	line(top, hit, fx.Plasma, fx.Color, def.Width * 1.6, 0.55)
	line(top, hit, fx.Laser, fx.Color, def.Width, 0.05)
	for k = 1, (#swing - 4) // 2 do
		local rx, rz = swing[3 + 2 * k], swing[4 + 2 * k]
		local from = hit + Vector3.new(rx, 0, rz) * gap
		line(
			from,
			from + Vector3.new(rx, 0, rz) * split,
			fx.Laser,
			fx.Rays[(k - 1) % #fx.Rays + 1],
			def.Width * 0.8,
			0.05
		)
	end
	for _, beam in beams do
		TweenService:Create(beam, TweenInfo.new(fx.Seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Width0 = 0,
			Width1 = 0,
		}):Play()
	end
	Debris:AddItem(holder, fx.Seconds)
	self:_pop(folder, hit, fx.Color, fx.PopSize, fx.Pop)
end

-- Wind Ring: its model, as wide as the circle that hits, flying as the server's does (Shared/Boomerang), spinning, with
-- a swirl off each spike, a wind spiral turning round it over a soft light, and a wake behind.
function WeaponFxController:_throw(folder: Folder, flat: { number }, shot: { number }, radius: number)
	local player = Players:GetPlayerByUserId(flat[1])
	if not player then
		return
	end
	local fx = Config.Weapons.WindRing.Fx
	local from = Vector3.new(flat[2], Config.Enemy.Y, flat[3])
	local part = WIND_RING:Clone()
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.Size = WIND_RING.Size * (radius * 2 / WIND_RING.Size.X)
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
	ribbon.Color = ColorSequence.new(Color3.new(1, 1, 1), fx.Color)
	ribbon.Transparency = NumberSequence.new(0.55, 1)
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
	-- held on the wake's middle, which does not turn, so the spiral turns at its own speed
	local middle = Instance.new("Attachment")
	middle.Parent = wake
	local gust = emit(middle, {
		Texture = fx.Gust,
		Color = ColorSequence.new(Color3.new(1, 1, 1), fx.Color),
		LightEmission = fx.LightEmission,
		LightInfluence = 0,
		Size = NumberSequence.new(radius * 0.95), -- half the drawn width: a little wider than the ring
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 0.3),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Lifetime = NumberRange.new(0.35),
		Speed = NumberRange.new(0),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(720),
		LockedToPart = true,
		ZOffset = 0.5,
		Rate = 12,
	})
	local glow = emit(middle, {
		Texture = fx.Glow,
		Color = ColorSequence.new(fx.Color),
		LightEmission = fx.LightEmission,
		LightInfluence = 0,
		Size = NumberSequence.new(radius * 0.8),
		Transparency = NumberSequence.new(0.55, 1),
		Lifetime = NumberRange.new(0.3),
		Speed = NumberRange.new(0),
		LockedToPart = true,
		ZOffset = -0.5,
		Rate = 8,
	})
	local ring = {
		part = part,
		wake = wake,
		ribbon = ribbon,
		dust = dust,
		gust = gust,
		glow = glow,
		facing = facing,
		hub = hub,
		player = player,
		flight = Boomerang.new(
			flat[2],
			flat[3],
			shot[1],
			shot[2],
			shot[3],
			Config.Weapons.WindRing.Back,
			Config.Weapons.WindRing.Speed,
			shot[4]
		),
	}
	self:_placeRing(ring)
	part.Parent, wake.Parent = folder, folder
	table.insert(self._rings, ring)
	if player == Players.LocalPlayer then
		self:_play("WindRing")
	end
end

-- Spinning about the middle of the ring, which is not the middle of the mesh.
function WeaponFxController:_placeRing(ring)
	local at = Vector3.new(ring.flight.x, Config.Enemy.Y, ring.flight.z)
	ring.part.CFrame = CFrame.new(at)
		* CFrame.Angles(0, self._time * Config.Weapons.WindRing.Fx.Spin, 0)
		* LAY_FLAT
		* CFrame.new(0, ring.hub, 0)
	ring.wake.CFrame = ring.facing + at
end

function WeaponFxController:_flyRings(dt: number)
	for n = #self._rings, 1, -1 do
		local ring = self._rings[n]
		local root = ring.player.Character and ring.player.Character:FindFirstChild("HumanoidRootPart")
		if not (self._running and root) or ring.player:GetAttribute("Down") or Boomerang.step(ring.flight, dt) then
			ring.part:Destroy()
			ring.dust.Enabled, ring.gust.Enabled, ring.glow.Enabled = false, false, false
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
