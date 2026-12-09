local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local SwingPose = require(ReplicatedStorage.Shared.SwingPose)

-- Katana.rbxm is one MeshPart standing on its grip: the tip is on +Y, the flat faces Z and the edge is on +X.
local KATANA = ReplicatedStorage.Assets.Weapons.Katana.Katana:FindFirstChildWhichIsA("MeshPart")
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
	self._running = false
end

function WeaponFxController:OwlStart()
	local folder = Instance.new("Folder")
	folder.Name = "WeaponFx"
	folder.Parent = workspace

	local hitSound = Instance.new("Sound")
	hitSound.SoundId = Config.Sound.KatanaHit
	hitSound.Volume = Config.Sound.Volume
	hitSound.Parent = SoundService
	self._hitSound = hitSound

	self.WeaponService.Fired:Connect(function(flat: { number }, swing: { number }?)
		if swing then
			self:_swing(flat[1], swing[1], swing[2], swing[3])
			return
		end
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
	end)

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
	trail.Lifetime = Config.Swing.TrailSeconds
	trail.Color = ColorSequence.new(Color3.fromRGB(170, 220, 255))
	trail.Transparency = NumberSequence.new(0.35, 1)
	trail.LightEmission = 1
	trail.Enabled = false
	trail.Parent = blade
	return { blade = blade, inner = inner, tip = tip, trail = trail }
end

-- The blade is shorter than the reach, but the slash it leaves goes out to the hit range, so the sweep still
-- covers what the server damaged. A level-up changes the range.
local function fit(katana, range: number)
	local length = (range - HILT_GAP) * Config.Swing.BladeShare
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
	local cfg = Config.Swing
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
	local angle, roll, lift, bank, sweeping = SwingPose.at(Config.Swing, katana.swing, now)
	if sweeping and not katana.trail.Enabled then
		-- The slash starts where the trail is switched on, so the first frame of a cut is drawn at its very start,
		-- however late that frame is.
		katana.swing.born = now - Config.Swing.WindUp
		angle, roll, lift, bank = SwingPose.at(Config.Swing, katana.swing, now)
		-- The server only sends a swing that hit something, so every cut has the hit sound.
		if player == Players.LocalPlayer then
			self._hitSound.PlaybackSpeed = 1 + (math.random() * 2 - 1) * Config.Sound.KatanaPitchSpread
			self._hitSound:Play()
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

return WeaponFxController
