local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Coffins = require(ReplicatedStorage.Shared.Coffins)
local Config = require(ReplicatedStorage.Shared.Config)
local PartyCamera = require(ReplicatedStorage.Shared.PartyCamera)
local Timeline = require(ReplicatedStorage.Shared.Timeline)

local MAX_DT = 0.25

-- Roster, HP and contact damage for every player in the run. A solo run is a party of 1.
local PartyService = Owl.CreateService({
	Name = "PartyService",
	Dependencies = { "EnemyService", "RunDirectorService", "LoadoutService" },
	Client = {
		Hp = Owl.CreateProperty(0),
		MaxHp = Owl.CreateProperty(Config.Player.MaxHp), -- with the permanent HP upgrade, for the HP bar
		Hurt = Owl.CreateSignal(), -- UserId of a player taking damage, at most once every Config.Hurt.Every
		CameraLock = Owl.CreateProperty({}), -- {} when free, { x, z } while anyone is down
	},
})

function PartyService:OwlInit()
	self.EnemyService = Owl.GetService("EnemyService")
	self.RunDirector = Owl.GetService("RunDirectorService")
	self.LoadoutService = Owl.GetService("LoadoutService")
	self._hp = {} -- Player -> exact HP
	self._max = {} -- Player -> max HP
	self._alive = {} -- Player -> boolean
	self._shown = {} -- Player -> last whole HP sent to the client
	self._hurtAt = {} -- Player -> os.clock() of the last Hurt sent
	self._order = {} -- Players in join order, for the level-up rotation
	self._coffins = Coffins.new()
	self._graves = {} -- Player -> enemy id of their grave
	self._graveOf = {} -- enemy id of a grave -> Player
	self._standing = {} -- Player -> last position above ground, where a coffin goes
	self._returnTo = {} -- Player -> corpse to go back to once the new character exists
	self._lock = nil -- { x, z } of the frozen frame
	self._lastTick = os.clock()
end

function PartyService:OwlStart()
	Owl.Util.Scheduler:Every(1 / Config.Net.TickRate, function()
		self:_tick()
	end, { BudgetCost = 0.5 })
end

function PartyService:OwlOnCharacterAdded(plr: Player, char: Model)
	local joinAt = nil
	-- HP is per run, not per character: a respawn (Reset, falling off the map) must not heal or revive.
	if self._hp[plr] == nil then
		-- A late joiner starts inside the party's frame, so the spawn point never drags the party to it.
		local x, z
		if self._lock then
			x, z = self._lock[1], self._lock[2]
		else
			x, z = self:_center()
		end
		if x then
			joinAt = Vector3.new(x, 3.5, z) -- shortcut: flat ground at y = 0, as for coffins
		end
		self._hp[plr] = Config.Player.MaxHp
		self._max[plr] = Config.Player.MaxHp -- raised by _syncMaxHp once the data has loaded
		self._alive[plr] = true
		self._shown[plr] = Config.Player.MaxHp
		table.insert(self._order, plr)
		self.Client.Hp:SetFor(plr, Config.Player.MaxHp)
	end
	local humanoid = char:WaitForChild("Humanoid")
	-- Space is reserved for Confirm; movement is the only run input.
	humanoid.UseJumpPower = true
	humanoid.JumpPower = 0
	if not self._alive[plr] then
		humanoid.WalkSpeed = 0
	end
	humanoid.Died:Connect(function()
		self:_kill(plr)
	end)
	-- Reset or a fall while down (or just revived) goes back to the corpse; a late joiner goes to the party.
	local coffin = Coffins.get(self._coffins, plr.UserId)
	local back = if coffin then Vector3.new(coffin.x, coffin.y, coffin.z) else self._returnTo[plr] or joinAt
	if back then
		self._returnTo[plr] = nil
		task.delay(0.1, function() -- after Roblox has placed the character at a spawn
			char:PivotTo(CFrame.new(back))
		end)
	end
end

-- Players in the order they joined. The list is shared: do not change it.
function PartyService:Roster(): { Player }
	return self._order
end

function PartyService:IsAlive(plr: Player): boolean
	return self._alive[plr] == true
end

local function rootOf(plr: Player)
	return plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
end

-- Mean position of the standing players, or nil when there is none.
function PartyService:_center(): (number?, number?)
	local xs, zs, n = {}, {}, 0
	for plr, alive in self._alive do
		local root = rootOf(plr)
		local pos = if root then root.Position else self._standing[plr]
		if alive and pos then
			n += 1
			xs[n], zs[n] = pos.X, pos.Z
		end
	end
	return PartyCamera.center(xs, zs, n)
end

function PartyService:_coffinsChanged()
	self.EnemyService:SetCorpses(Coffins.flat(self._coffins))
	if Coffins.count(self._coffins) == 0 and self._lock then
		self._lock = nil
		self.Client.CameraLock:Set({})
	end
end

function PartyService:_kill(plr: Player)
	-- A Reset or a fall while the run waits for the party is not a death: a coffin there cannot count down,
	-- and the run would be wiped as soon as it started.
	if not self._alive[plr] or not self.RunDirector:HasStarted() then
		return
	end
	local root = rootOf(plr)
	local pos = self._standing[plr] or (root and root.Position) or Vector3.new(0, 3, 0)
	-- The frame freezes as it was at the first death, with the dying player still in it.
	if self._lock == nil then
		local x, z = self:_center()
		self._lock = { x or pos.X, z or pos.Z }
		self.Client.CameraLock:Set(self._lock)
	end
	self._hp[plr] = 0
	self._alive[plr] = false
	self._shown[plr] = 0
	self.Client.Hp:SetFor(plr, 0)
	plr:SetAttribute("Down", true)
	local humanoid = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = 0
	end

	-- No countdown: the grave is an enemy that weapons hit, and the player comes back when it has taken GraveHp damage.
	Coffins.add(self._coffins, plr.UserId, pos.X, pos.Y, pos.Z, math.huge)
	local _, hpMul = Timeline.at(Config.Timeline, self.RunDirector:Elapsed())
	local grave = self.EnemyService:SpawnGrave(pos.X, pos.Z, Config.Party.GraveHp * hpMul)
	if grave then
		self._graves[plr], self._graveOf[grave] = grave, plr
	end
	self:_coffinsChanged()
	self:_checkWipe()
end

function PartyService:_removeCoffin(plr: Player)
	Coffins.remove(self._coffins, plr.UserId)
	local grave = self._graves[plr]
	if grave then
		self.EnemyService:RemoveGrave(grave)
		self._graves[plr], self._graveOf[grave] = nil, nil
	end
end

function PartyService:_revive(plr: Player, corpse: Vector3)
	self:_removeCoffin(plr)
	local hp = self._max[plr] * Config.Party.ReviveHp
	self._hp[plr] = hp
	self._alive[plr] = true
	self._shown[plr] = math.ceil(hp)
	self.Client.Hp:SetFor(plr, math.ceil(hp))
	plr:SetAttribute("Down", false)
	local char = plr.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		humanoid.WalkSpeed = StarterPlayer.CharacterWalkSpeed
		char:PivotTo(CFrame.new(corpse))
	else
		self._returnTo[plr] = corpse -- respawning right now
	end
end

-- ArenaController stops the local character at the arena limit; this pulls back whoever ignores that. It allows
-- Config.Party.EdgeMargin more, so a client that is only lagging is never pulled back.
function PartyService:_keepInArena()
	local map = Config.Maps[Config.Run.Map]
	local limitX = map.HalfX - map.Margin + Config.Party.EdgeMargin
	local limitZ = map.HalfZ - map.Margin + Config.Party.EdgeMargin
	for plr, alive in self._alive do
		local root = rootOf(plr)
		if alive and root then
			local pos = root.Position
			local x, z = math.clamp(pos.X, -limitX, limitX), math.clamp(pos.Z, -limitZ, limitZ)
			if x ~= pos.X or z ~= pos.Z then
				plr.Character:PivotTo(root.CFrame + Vector3.new(x - pos.X, 0, z - pos.Z))
				pos = Vector3.new(x, pos.Y, z)
			end
			if pos.Y >= 2 then
				self._standing[plr] = pos
			end
		end
	end
end

function PartyService:OwlOnPlayerRemoving(plr: Player)
	self:_removeCoffin(plr)
	self._hp[plr], self._alive[plr], self._shown[plr] = nil, nil, nil
	self._max[plr] = nil
	self._hurtAt[plr] = nil
	self._standing[plr], self._returnTo[plr] = nil, nil
	local at = table.find(self._order, plr)
	if at then
		table.remove(self._order, at)
	end
	self:_coffinsChanged()
	self:_checkWipe()
end

-- The run ends when at least one player is tracked and none is alive.
function PartyService:_checkWipe()
	local tracked = false
	for _, alive in self._alive do
		tracked = true
		if alive then
			return
		end
	end
	if tracked then
		self.RunDirector:EndRun("wiped")
	end
end

-- The character can spawn before the data has loaded, so the upgraded max HP arrives later: the difference is added to
-- a living player, which keeps a full bar full.
function PartyService:_syncMaxHp()
	for plr, alive in self._alive do
		local max = self.LoadoutService:MaxHp(plr)
		local old = self._max[plr]
		if max ~= old then
			self._max[plr] = max
			self.Client.MaxHp:SetFor(plr, max)
			if alive then
				self._hp[plr] += max - old
				self._shown[plr] = math.ceil(self._hp[plr])
				self.Client.Hp:SetFor(plr, self._shown[plr])
			end
		end
	end
end

function PartyService:_tick()
	local now = os.clock()
	local dt = math.min(now - self._lastTick, MAX_DT)
	self._lastTick = now -- updated while paused too, so a pause never becomes one huge dt
	self:_syncMaxHp()
	if not self.RunDirector:IsActive() then
		-- Players other than the chooser still walk in a level-up pause: keep checking the arena edge.
		if self.RunDirector:IsRunning() and self.RunDirector:HasStarted() then
			self:_keepInArena()
		end
		return
	end

	-- A destroyed grave brings its player back where they fell.
	local destroyed = self.EnemyService:TakeGraveDeaths()
	for _, id in destroyed do
		local plr = self._graveOf[id]
		local coffin = plr and Coffins.get(self._coffins, plr.UserId)
		if plr and coffin then
			self:_revive(plr, Vector3.new(coffin.x, coffin.y, coffin.z))
		end
	end
	if #destroyed > 0 then
		self:_coffinsChanged()
	end

	for plr in self._alive do
		local char = plr.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if self._alive[plr] and root then
			local pos = root.Position
			local mods = self.LoadoutService:Mods(plr)
			local humanoid = char:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid.WalkSpeed = StarterPlayer.CharacterWalkSpeed * mods.speed
			end
			local dps = self.EnemyService:ContactDamage(pos.X, pos.Z, Config.Player.ContactRadius)
			local hits = self.EnemyService:TakeBulletHits(pos.X, pos.Z)
			local hp = math.max(0, self._hp[plr] - (dps * dt + hits) * mods.armor)
			self._hp[plr] = hp
			-- contact damage lands every tick, so the effect is spaced out here
			if (dps > 0 or hits > 0) and now - (self._hurtAt[plr] or 0) >= Config.Hurt.Every then
				self._hurtAt[plr] = now
				self.Client.Hurt:FireAll(plr.UserId)
			end
			local shown = math.ceil(hp)
			if shown ~= self._shown[plr] then
				self._shown[plr] = shown
				self.Client.Hp:SetFor(plr, shown)
			end
			if hp <= 0 then
				self:_kill(plr)
			end
		end
	end
	self:_keepInArena()
	self:_checkWipe()
end

return PartyService
