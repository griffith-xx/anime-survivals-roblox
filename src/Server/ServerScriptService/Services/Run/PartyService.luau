local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Coffins = require(ReplicatedStorage.Shared.Coffins)
local Config = require(ReplicatedStorage.Shared.Config)
local Defense = require(ReplicatedStorage.Shared.Defense)
local PartyCamera = require(ReplicatedStorage.Shared.PartyCamera)
local Timeline = require(ReplicatedStorage.Shared.Timeline)

local RateLimiter = Owl.Util.RateLimiter
local TypeChecker = Owl.Util.TypeChecker

local MAX_DT = 0.25
local PIN_RADIUS = 3 -- studs a downed player may drift from the grave before being put back

-- Roster, HP and contact damage for every player in the run. A solo run is a party of 1.
local PartyService = Owl.CreateService({
	Name = "PartyService",
	Dependencies = {
		"EnemyService",
		"RunDirectorService",
		"LoadoutService",
		"PlayerDataService",
		"PurchaseService",
		"TrackingService",
	},
	Middleware = {
		Inbound = {
			RateLimiter.perPlayer(12, 1, "PartyService"), -- 4 Property reads and the revive buttons (MISTAKE.md 26)
			TypeChecker.args("boolean?"), -- Buying takes a flag; optional, for the empty calls (MISTAKE.md 9)
		},
	},
	Client = {
		Hp = Owl.CreateProperty(0),
		MaxHp = Owl.CreateProperty(Config.Player.MaxHp), -- with the permanent HP upgrade, for the HP bar
		Hurt = Owl.CreateSignal(), -- UserId of a player taking damage, at most once every Config.Hurt.Every
		-- (UserId, kind) when a defensive item acts on a player: "ward", "dodge" or "phoenix", for the flash over them
		Guarded = Owl.CreateSignal(),
		Held = Owl.CreateProperty({}), -- flat array: UserId, label, ... of the players held (Hold), for the tag over their head
		-- To a player who is down: { can = may pay to stand up, ends = server time the run ends at, only when all are down }
		Offer = Owl.CreateProperty({}),
	},
})

-- State is made here, not in OwlInit: OwlOnCharacterAdded can run before OwlInit (MISTAKE 3).
PartyService._hp = {} -- Player -> exact HP
PartyService._max = {} -- Player -> max HP
PartyService._alive = {} -- Player -> boolean
PartyService._shown = {} -- Player -> last whole HP sent to the client
PartyService._hurtAt = {} -- Player -> os.clock() of the last Hurt sent
PartyService._shield = {} -- Player -> os.clock() until which contact and arrow damage do nothing (Hold, Release)
PartyService._defense = {} -- Player -> Defense.State for the whole run (never on the character: a respawn must not reset it)
PartyService._held = {} -- Player -> the label shown over their head while a screen of theirs is open (Hold)
PartyService._order = {} -- Players in join order, for the level-up rotation
PartyService._coffins = Coffins.new()
PartyService._graves = {} -- Player -> enemy id of their grave
PartyService._graveOf = {} -- enemy id of a grave -> Player
PartyService._standing = {} -- Player -> last position above ground, where a coffin goes
PartyService._returnTo = {} -- Player -> corpse to go back to once the new character exists
PartyService._good = {} -- Player -> { pos: Vector3, at: number }, last position the speed check accepted
PartyService._lastTick = os.clock()
PartyService._paid = {} -- Player -> true once their one paid revive of the run is used
PartyService._reviving = {} -- Player -> true while their token is being written
PartyService._declined = {} -- Player -> true: gave up on this revive
PartyService._wipe = nil -- { ends, cap } in server time: everyone is down and the run waits for a revive

function PartyService:OwlInit()
	self.EnemyService = Owl.GetService("EnemyService")
	self.RunDirector = Owl.GetService("RunDirectorService")
	self.LoadoutService = Owl.GetService("LoadoutService")
	self.PlayerDataService = Owl.GetService("PlayerDataService")
	self.PurchaseService = Owl.GetService("PurchaseService")
	self.TrackingService = Owl.GetService("TrackingService")
end

function PartyService:OwlStart()
	Owl.Util.Scheduler:Every(1 / Config.Net.TickRate, function()
		self:_tick()
	end, { BudgetCost = 0.5 })
	-- A revive bought while down is used at once; otherwise the token is kept.
	self.PurchaseService:OnReviveBought(function(plr)
		self:_paidRevive(plr)
	end)
end

function PartyService:OwlOnCharacterAdded(plr: Player, char: Model)
	local joinAt = nil
	-- HP is per run, not per character: a respawn (Reset, falling off the map) must not heal or revive.
	if self._hp[plr] == nil then
		-- A late joiner starts where the party stands.
		local x, z = self:_center()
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
			self._good[plr] = nil -- a move by the server, not a jump by the client
		end)
	end
	self._good[plr] = nil -- a new character starts at a spawn
	-- A Reset while held makes a new character: it must stand still too.
	if self._held[plr] then
		local root = char:WaitForChild("HumanoidRootPart", 5)
		if root and self._held[plr] then
			root.Anchored = true
		end
	end
end

-- The player's Defense.State, made when first needed.
function PartyService:_defenseOf(plr: Player): Defense.State
	local state = self._defense[plr]
	if state == nil then
		state = Defense.new()
		self._defense[plr] = state
	end
	return state
end

-- Soul Vial: heals the player for `kills` kills of their weapons, at most a share of max HP in any one second.
function PartyService:Leech(plr: Player, kills: number)
	local mods = self.LoadoutService:Mods(plr)
	local max = self._max[plr] or Config.Player.MaxHp
	local amount = Defense.leech(self:_defenseOf(plr), os.clock(), mods.leech, kills, max, Config.Defense.Leech)
	if amount > 0 then
		self:Heal(plr, amount)
	end
end

-- Players in the order they joined. The list is shared: do not change it.
function PartyService:Roster(): { Player }
	return self._order
end

function PartyService:IsAlive(plr: Player): boolean
	return self._alive[plr] == true
end

-- Contact and arrow damage do nothing to any living player for `seconds` (the Shaman's spirit).
function PartyService:Shield(seconds: number)
	local untilAt = os.clock() + seconds
	for plr, alive in self._alive do
		if alive then
			self._shield[plr] = math.max(self._shield[plr] or 0, untilAt)
		end
	end
end

-- Adds HP to a living player, up to their max (a Chicken pickup). False when they are not alive. The HUD shows the rise
-- as a green number from the Hp value, as for NoodleBowl.
function PartyService:Heal(plr: Player, amount: number): boolean
	if self._alive[plr] ~= true then
		return false
	end
	local hp = math.min(self._max[plr], self._hp[plr] + amount)
	self._hp[plr] = hp
	self._shown[plr] = math.ceil(hp)
	self.Client.Hp:SetFor(plr, self._shown[plr])
	return true
end

local function rootOf(plr: Player)
	return plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
end

-- How many players are alive.
function PartyService:Living(): number
	local n = 0
	for _, alive in self._alive do
		if alive then
			n += 1
		end
	end
	return n
end

-- Holds a player while a screen of theirs is open (a level-up choice or a chest) without pausing the run (owner,
-- 2026-12-20): they stand still and take no contact or arrow damage. `label` is shown over their head to the others.
function PartyService:Hold(plr: Player, label: string)
	self._held[plr] = label
	local root = rootOf(plr)
	if root then
		root.Anchored = true
	end
	self._shield[plr] = math.huge
	self:_publishHeld()
	print(`[PartyService] {plr.Name} held: {label}`)
end

-- Lets the player go. The horde that piled round them while they stood is pushed out (a boss is not, Config.Enemy.Heavy)
-- and they stay unhurtable for GraceSeconds more, to walk out.
function PartyService:Release(plr: Player)
	if self._held[plr] == nil then
		return
	end
	self._held[plr] = nil
	local root = rootOf(plr)
	if root then
		root.Anchored = false
		local pos = root.Position
		self.EnemyService:PushAway(pos.X, pos.Z, Config.LevelUp.PushRadius, Config.LevelUp.PushRadius)
	end
	self._shield[plr] = os.clock() + Config.LevelUp.GraceSeconds
	self:_publishHeld()
	print(`[PartyService] {plr.Name} released`)
end

-- True while any player is held: a level-up choice and a chest screen never overlap, the second waits.
function PartyService:AnyHeld(): boolean
	return next(self._held) ~= nil
end

function PartyService:_publishHeld()
	local flat = {}
	for plr, label in self._held do
		table.insert(flat, plr.UserId)
		table.insert(flat, label)
	end
	self.Client.Held:Set(flat)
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
end

function PartyService:_kill(plr: Player)
	-- A Reset or a fall while the run waits for the party is not a death: a coffin there cannot count down,
	-- and the run would be wiped as soon as it started.
	if not self._alive[plr] or not self.RunDirector:HasStarted() then
		return
	end
	local root = rootOf(plr)
	local pos = self._standing[plr] or (root and root.Position) or Vector3.new(0, 3, 0)
	self._hp[plr] = 0
	self._alive[plr] = false
	self._shown[plr] = 0
	self.PlayerDataService:AddStat(plr, "deaths", 1) -- counts towards unlocking Ward Charm and Phoenix Feather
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
	if self:_canRevive(plr) then
		self.TrackingService:ReviveOffered(plr, self.RunDirector:PlayedSeconds())
	end
	self:_publishOffer(plr)
end

-- Whether this player may pay to stand up now: down, once a run, before Death, and with something to pay with.
function PartyService:_canRevive(plr: Player): boolean
	return self.RunDirector:IsRunning()
		and self._alive[plr] == false
		and not self._paid[plr]
		and self.RunDirector:Elapsed() < Config.Timeline.EndAt
		and (Config.Products.Revive.ProductId ~= 0 or self.PurchaseService:Tokens(plr) > 0)
end

function PartyService:_publishOffer(plr: Player)
	self.Client.Offer:SetFor(plr, {
		can = self:_canRevive(plr) and not self._declined[plr],
		ends = self._wipe and self._wipe.ends or nil,
	})
end

function PartyService:_publishOffers()
	for plr in self._alive do
		self:_publishOffer(plr)
	end
end

-- Spends a token and stands the player up where they fell, with the horde pushed back and a moment unhurtable.
function PartyService:_paidRevive(plr: Player): boolean
	if not self:_canRevive(plr) or self.PurchaseService:Tokens(plr) < 1 then
		return false
	end
	self._paid[plr], self._reviving[plr] = true, true
	local spent = self.PurchaseService:Spend(plr) -- yields
	self._reviving[plr] = nil
	if not spent then
		self._paid[plr] = nil
		self:_checkWipe()
		return false
	end
	local coffin = Coffins.get(self._coffins, plr.UserId)
	if
		self._alive[plr] ~= false
		or coffin == nil
		or not self.RunDirector:IsRunning()
		or self.RunDirector:Elapsed() >= Config.Timeline.EndAt
	then
		self._paid[plr] = nil
		self.PurchaseService:Refund(plr) -- a teammate got there first, or it is too late: the token stays theirs
		return false
	end
	local corpse = Vector3.new(coffin.x, coffin.y, coffin.z)
	local revive = Config.Defense.Revive
	self:_revive(plr, corpse)
	self._shield[plr] = os.clock() + revive.Grace
	self.EnemyService:PushAway(corpse.X, corpse.Z, revive.Push, revive.Push)
	self.Client.Guarded:FireAll(plr.UserId, "phoenix")
	self:_coffinsChanged()
	self:_checkWipe()
	return true
end

function PartyService.Client:Revive(plr: Player): boolean
	return self:_paidRevive(plr)
end

-- Roblox's purchase window opened (true) or was closed without buying (false): a waiting run waits longer, up to a cap.
function PartyService.Client:Buying(plr: Player, buying: boolean?)
	local wipe = self._wipe
	if wipe == nil or type(buying) ~= "boolean" or not self:_canRevive(plr) then
		return
	end
	wipe.ends = if buying then wipe.cap else math.min(wipe.cap, workspace:GetServerTimeNow() + 5)
	self:_publishOffers()
end

function PartyService.Client:GiveUp(plr: Player)
	if self._alive[plr] == false then
		self._declined[plr] = true
		self:_publishOffer(plr)
		self:_checkWipe()
	end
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
		self._good[plr] = nil
	else
		self._returnTo[plr] = corpse -- respawning right now
	end
	self._declined[plr] = nil
	self:_publishOffer(plr)
end

-- ArenaController stops the local character at the arena limit; this pulls back whoever ignores that. It allows
-- Config.Party.EdgeMargin more, so a client that is only lagging is never pulled back.
--
-- It also checks speed (a client sets its own character's position) and pins a downed player to the grave: a living
-- player may walk Config.Party.SpeedBudget studs more than WalkSpeed allows (lag), and is put back past that.
function PartyService:_keepInArena(dt: number)
	local map = Config.Maps[Config.Run.Map]
	local limitX = map.HalfX - map.Margin + Config.Party.EdgeMargin
	local limitZ = map.HalfZ - map.Margin + Config.Party.EdgeMargin
	for plr, alive in self._alive do
		local root = rootOf(plr)
		if root and not alive then
			local coffin = Coffins.get(self._coffins, plr.UserId)
			if coffin and (root.Position.X - coffin.x) ^ 2 + (root.Position.Z - coffin.z) ^ 2 > PIN_RADIUS ^ 2 then
				plr.Character:PivotTo(CFrame.new(coffin.x, coffin.y, coffin.z))
			end
		elseif alive and root then
			local pos = root.Position
			local good = self._good[plr]
			if good == nil then
				good = { pos = pos, budget = Config.Party.SpeedBudget }
				self._good[plr] = good
			end
			local max = StarterPlayer.CharacterWalkSpeed * self.LoadoutService:Mods(plr).speed
			good.budget = math.min(good.budget + max * dt, Config.Party.SpeedBudget)
			local moved = math.sqrt((pos.X - good.pos.X) ^ 2 + (pos.Z - good.pos.Z) ^ 2)
			if moved > good.budget then
				plr.Character:PivotTo(root.CFrame + Vector3.new(good.pos.X - pos.X, 0, good.pos.Z - pos.Z))
				pos = Vector3.new(good.pos.X, pos.Y, good.pos.Z)
			else
				good.budget -= moved
				good.pos = pos
			end
			local x, z = math.clamp(pos.X, -limitX, limitX), math.clamp(pos.Z, -limitZ, limitZ)
			if x ~= pos.X or z ~= pos.Z then
				plr.Character:PivotTo(root.CFrame + Vector3.new(x - pos.X, 0, z - pos.Z))
				pos = Vector3.new(x, pos.Y, z)
				good.pos = pos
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
	self._shield[plr] = nil
	self._defense[plr] = nil
	if self._held[plr] then
		self._held[plr] = nil
		self:_publishHeld()
	end
	self._standing[plr], self._returnTo[plr], self._good[plr] = nil, nil, nil
	self._paid[plr], self._reviving[plr], self._declined[plr] = nil, nil, nil
	local at = table.find(self._order, plr)
	if at then
		table.remove(self._order, at)
	end
	self:_coffinsChanged()
	self:_checkWipe()
end

-- The run ends when at least one player is tracked and none is alive, unless one of them can still pay to revive: then
-- the run pauses and waits for them (Config.Products.Revive).
function PartyService:_checkWipe()
	local tracked, eligible, writing = false, false, false
	for plr, alive in self._alive do
		tracked = true
		if alive then
			self:_closeWipe()
			return
		end
		eligible = eligible or (self:_canRevive(plr) and not self._declined[plr])
		writing = writing or self._reviving[plr] == true
	end
	if not tracked or writing then
		return
	end
	local now = workspace:GetServerTimeNow()
	if eligible and self._wipe == nil then
		local revive = Config.Products.Revive
		self._wipe = { ends = now + revive.Seconds, cap = now + revive.BuyingSeconds }
		self.RunDirector:Pause()
		self:_publishOffers()
		return
	end
	if not eligible or now >= self._wipe.ends then
		self.RunDirector:EndRun("wiped")
	end
end

function PartyService:_closeWipe()
	if self._wipe == nil then
		return
	end
	self._wipe = nil
	table.clear(self._declined)
	self.RunDirector:Resume()
	self:_publishOffers()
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
		-- A global pause (a chest, or a level-up with one player alive) anchors every character, but one made during it
		-- (Reset, a revive) can still be moved: keep checking the arena edge.
		if self.RunDirector:IsRunning() and self.RunDirector:HasStarted() then
			self:_keepInArena(dt)
		end
		if self._wipe then
			self:_checkWipe() -- the wait runs while the run is paused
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
			-- Taken even when shielded, so an arrow that reaches a shielded player is gone and does not hit later.
			local hits = self.EnemyService:TakeBulletHits(pos.X, pos.Z)
			-- Ward Charm: the first hit once it is recharged pops it and makes the player unhurtable for a moment.
			if (dps > 0 or hits > 0) and now >= (self._shield[plr] or 0) then
				local defense = self:_defenseOf(plr)
				if Defense.ward(defense, now, mods.ward, Config.Defense.Ward) then
					self._shield[plr] = now + Config.Defense.Ward.Window
					self.Client.Guarded:FireAll(plr.UserId, "ward")
				elseif Defense.dodge(defense, now, mods.dodge, math.random(), Config.Defense.Dodge) then
					-- Blink Cloak: this hit misses, and so does everything for the rest of the window.
					self._shield[plr] = now + Config.Defense.Dodge.Window
					self.Client.Guarded:FireAll(plr.UserId, "dodge")
				end
			end
			if now < (self._shield[plr] or 0) then
				dps, hits = 0, 0
			end
			local hp = math.max(0, self._hp[plr] - (dps * dt + hits) * mods.armor)
			if hp > 0 and mods.regen > 0 then
				hp = math.min(self._max[plr], hp + self._max[plr] * mods.regen * dt) -- NoodleBowl
			end
			-- Phoenix Feather: once a run, a lethal hit stands the player back up instead of making a grave.
			if hp <= 0 then
				local share = Defense.revive(self:_defenseOf(plr), mods.revive, Config.Defense.Revive)
				if share then
					hp = self._max[plr] * share
					self._shield[plr] = now + Config.Defense.Revive.Grace
					self.EnemyService:PushAway(pos.X, pos.Z, Config.Defense.Revive.Push, Config.Defense.Revive.Push)
					self.Client.Guarded:FireAll(plr.UserId, "phoenix")
				end
			end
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
	self:_keepInArena(dt)
	self:_checkWipe()
end

return PartyService
