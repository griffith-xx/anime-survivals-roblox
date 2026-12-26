local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local ItemUnlocks = require(ReplicatedStorage.Shared.ItemUnlocks)
local Crest = require(ReplicatedStorage.Shared.Crest)
local CrestBox = require(ReplicatedStorage.Shared.CrestBox)
local Daily = require(ReplicatedStorage.Shared.Daily)
local LobbyVoxel = require(ReplicatedStorage.Shared.LobbyVoxel)
local Config = require(ReplicatedStorage.Shared.Config)
local MapUnlock = require(ReplicatedStorage.Shared.MapUnlock)
local Missions = require(ReplicatedStorage.Shared.Missions)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)
local DevConfig = require(ServerStorage.Config.Dev)
local Passes = require(ServerScriptService.Passes)

local Data = Owl.Util.Data
local RateLimiter = Owl.Util.RateLimiter
local TypeChecker = Owl.Util.TypeChecker

-- A player's saved data (ProfileStore through OwlData), loaded in the lobby and in a run: the lobby edits it, a run
-- reads it (docs/superpowers/specs/2026-12-10-kit-system-design.md). Nothing loads or releases a profile by itself,
-- so this Service does both. The profile holds Crests (id -> tier -> copies, an old save has true) and Equipped (id) with
-- EquippedTier (and Equipped2, Equipped2Tier for the Double Crest pass), see Shared/Crest and Crest.newProfile, CrestSeq and CrestAdded (the order copies were added in, see
-- Shared/CrestBox.stamp: a counter and "id:tier" -> the counter when a copy of it was last added), Chests (chest id ->
-- how many are owned, bought in the lobby's shop and opened in the Backpack, see Config.CrestBox), and Maps
-- (id -> true, the maps unlocked beyond those that are always open, see Shared/MapUnlock), Gold (number), Upgrades
-- (id -> level, see Shared/Upgrades), Daily ({ Day, Claims }, see Shared/Daily), Missions (id -> true, the finished ones, see Shared/Missions) and Stats (lifetime
-- counters that unlock items, see Shared/ItemUnlocks).
local PlayerDataService = Owl.CreateService({
	Name = "PlayerDataService",
	Middleware = {
		Inbound = {
			-- A client reads each Property with one request (14 here) before it asks for anything (MISTAKE.md 26).
			RateLimiter.perPlayer(20, 1, "PlayerDataService"),
			-- Optional: this also guards the empty request a client sends to read a Property (MISTAKE.md 9).
			-- Two arguments: Equip (Unequip has one) and MergeCrest take a crest id and a tier, BuyChest and OpenBox a chest id and a number
			-- of chests (so both may be either: every method checks its own arguments).
			TypeChecker.args("string|number?", "string|number?"),
		},
	},
	Client = {
		Copies = Owl.CreateProperty({}), -- crest id -> tier -> copies, of the crests the player owns (Crest.view)
		Equipped = Owl.CreateProperty(""), -- the crest id a run will use, "" until the data has loaded
		EquippedTier = Owl.CreateProperty(""), -- the tier of that crest, "" until the data has loaded
		Equipped2 = Owl.CreateProperty(""), -- the other held crest (Double Crest pass), "" for none
		Equipped2Tier = Owl.CreateProperty(""),
		Unlocked = Owl.CreateProperty({}), -- ids of the maps the player may play, sorted
		Gold = Owl.CreateProperty(0), -- saved Gold, to spend in the lobby
		Chests = Owl.CreateProperty({}), -- chest id -> how many the player owns (Config.CrestBox.Chests)
		Luck = Owl.CreateProperty(0), -- luck outside a run, 0 to 1, from unlock progress (Shared/CrestBox.luck)
		Upgrades = Owl.CreateProperty({}), -- upgrade id -> bought level
		Missions = Owl.CreateProperty({}), -- ids of the finished missions, sorted
		LockedMissions = Owl.CreateProperty({}), -- ids of the missions this player cannot finish for now, sorted
		Stats = Owl.CreateProperty({}), -- lifetime counters (Shared/ItemUnlocks): chests, gems, goldSpent
		ItemUnlocked = Owl.CreateSignal(), -- (itemId: string), to the player whose stats just unlocked an item
		CrestUnlocked = Owl.CreateSignal(), -- (crestId: string), to the player just given a crest by an unlock
		Daily = Owl.CreateProperty({}), -- { Day, Claims } of the daily reward, {} until the data has loaded
	},
})

-- Studio only: the level to set every upgrade to, so a run with upgrades can be tried. It listens to the signal OwlData
-- fires before the OwlOnProfileLoaded hooks: LoadoutService reads the levels in its hook, so later is too late.
-- Module level: the profile can load before OwlInit (MISTAKE.md 3).
if RunService:IsStudio() then
	Data.ProfileLoaded:Connect(function(_, profile)
		local level = workspace:GetAttribute("StudioUpgradeLevel")
		if type(level) == "number" then
			local levels = {}
			for id, row in Config.Upgrades.Rows do
				levels[id] = Upgrades.level({ [id] = level }, id, row.Prices)
			end
			profile:Set("Upgrades", levels)
		end
	end)
end

-- Gives the copy of a crest at a tier the next order number (CrestBox.stamp). Nothing yields, so the two keys go together.
local function stamp(profile, id: string, tier: string)
	local added = table.clone(profile:Get("CrestAdded") or {})
	local seq = CrestBox.stamp(added, profile:Get("CrestSeq") or 0, id, tier)
	profile:Set("CrestSeq", seq)
	profile:Set("CrestAdded", added)
end

local function unlockedIds(profile): { string }
	local saved = profile:Get("Maps") or {}
	local ids = {}
	for id in Config.Maps do
		if DevConfig.UnlockAllMaps or MapUnlock.isUnlocked(saved, id, Config.Maps) then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	return ids
end

-- The weapons nobody can unlock for now (ServerStorage/Config/Dev).
local function lockedWeapons(_plr: Player): { string }
	return DevConfig.Locked
end

local function missionIds(plr: Player, profile): { string }
	local locked = Missions.locked(Config.Missions, lockedWeapons(plr))
	local ids = {}
	for id in profile:Get("Missions") or {} do
		if not table.find(locked, id) then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	return ids
end

-- Gives 1 copy of the first tier of every crest whose weapons the player has just finished unlocking (Crest.toGrant).
-- Called when the data loads (a player who unlocked them before this rule) and when a mission is finished.
function PlayerDataService:_grantCrests(plr: Player, profile)
	local tiers = Config.CrestTiers
	local owned = profile:Get("Crests") or {}
	for _, id in Crest.toGrant(owned, Config.Crests, self:UnlockedWeapons(plr), Config.Unlocked.Weapons) do
		profile:Set("Crests." .. id, Crest.give(owned, id, tiers.Order[1], 1, tiers))
		stamp(profile, id, tiers.Order[1])
		print(`[PlayerDataService] unlocked user={plr.UserId} crest={id}`)
		self.Client.CrestUnlocked:Fire(plr, id)
	end
end

-- One crest, two with the Double Crest pass.
local function slotsOf(plr: Player): number
	return if Passes.has(plr, "SecondCrest") then 2 else 1
end

local function heldOf(plr: Player, profile): { Crest.Held }
	return Crest.held(
		profile:Get("Crests") or {},
		profile:Get("Equipped"),
		profile:Get("EquippedTier"),
		profile:Get("Equipped2"),
		profile:Get("Equipped2Tier"),
		slotsOf(plr),
		Config.Crests,
		Config.CrestTiers
	)
end

-- Saves what is held. Without the pass the second slot is left as saved, for when the pass is there again.
local function saveHeld(plr: Player, profile, held: { Crest.Held })
	profile:Set("Equipped", held[1].id)
	profile:Set("EquippedTier", held[1].tier)
	if slotsOf(plr) > 1 then
		profile:Set("Equipped2", if held[2] then held[2].id else "")
		profile:Set("Equipped2Tier", if held[2] then held[2].tier else "")
	end
end

-- Sends the copies and the held crests; returns the first one and its tier.
function PlayerDataService:_publishCrests(plr: Player, profile): (string, string)
	local held = heldOf(plr, profile)
	local one, two = held[1], held[2]
	self.Client.Copies:SetFor(plr, Crest.view(profile:Get("Crests") or {}, Config.Crests, Config.CrestTiers))
	self.Client.Equipped:SetFor(plr, one.id)
	self.Client.EquippedTier:SetFor(plr, one.tier)
	self.Client.Equipped2:SetFor(plr, if two then two.id else "")
	self.Client.Equipped2Tier:SetFor(plr, if two then two.tier else "")
	-- Every client draws the spirits of these crests beside the player (SpiritController), and a run times their moves.
	plr:SetAttribute("Spirit", one.id)
	plr:SetAttribute("SpiritTier", one.tier)
	plr:SetAttribute("Spirit2", if two then two.id else nil)
	plr:SetAttribute("SpiritTier2", if two then two.tier else nil)
	return one.id, one.tier
end

-- Publishes the crests again, after a pass that changes them was bought.
function PlayerDataService:RefreshCrests(plr: Player)
	local profile = Data.Get(plr)
	if profile then
		self:_publishCrests(plr, profile)
	end
end

-- The luck outside a run: what the player has unlocked beyond the start, as Config.CrestLuck counts it.
function PlayerDataService:_luck(plr: Player, profile): number
	local saved = profile:Get("Maps") or {}
	local maps = 0
	for id, row in Config.Maps do
		if row.Unlock and MapUnlock.isUnlocked(saved, id, Config.Maps) then
			maps += 1
		end
	end
	return CrestBox.luck(Config.CrestLuck, {
		Maps = maps,
		Items = #self:UnlockedItems(plr) - #Config.Unlocked.Items,
		Weapons = #self:UnlockedWeapons(plr) - #Config.Unlocked.Weapons,
	})
end

function PlayerDataService:_publish(plr: Player, profile)
	local equipped, tier = self:_publishCrests(plr, profile)
	self.Client.Luck:SetFor(plr, self:_luck(plr, profile))
	self.Client.Unlocked:SetFor(plr, unlockedIds(profile))
	self.Client.Gold:SetFor(plr, profile:Get("Gold") or 0)
	self.Client.Chests:SetFor(plr, table.clone(profile:Get("Chests") or {}))
	self.Client.Upgrades:SetFor(plr, table.clone(profile:Get("Upgrades") or {}))
	self.Client.Missions:SetFor(plr, missionIds(plr, profile))
	self.Client.LockedMissions:SetFor(plr, Missions.locked(Config.Missions, lockedWeapons(plr)))
	self.Client.Stats:SetFor(plr, table.clone(profile:Get("Stats") or {}))
	self.Client.Daily:SetFor(plr, table.clone(profile:Get("Daily") or { Day = 0, Claims = 0 }))
	print(`[PlayerDataService] loaded user={plr.UserId} equipped={equipped} tier={tier}`)
end

function PlayerDataService:OwlOnPlayerAdded(plr: Player)
	local schema = Crest.newProfile(Config.Crests, Config.CrestTiers)
	schema.CrestSeq = 0
	schema.CrestAdded = {}
	schema.Chests = {}
	schema.Maps = {}
	schema.Gold = 0
	schema.Upgrades = {}
	schema.Missions = {}
	schema.Daily = { Day = 0, Claims = 0 }
	schema.Stats = { chests = 0, gems = 0, kills = 0, goldSpent = 0 }
	Data.Load(plr, { storeName = Config.Data.StoreName, schema = schema })
		:andThen(function(profile)
			-- Studio only: copies of a crest (StudioGrantCopies, default 1) the player may not own yet, so equipping and
			-- merging can be tried.
			local grant = if RunService:IsStudio() then workspace:GetAttribute("StudioGrant") else nil
			if type(grant) == "string" and Config.Crests[grant] then
				local copies = workspace:GetAttribute("StudioGrantCopies")
				if type(copies) ~= "number" or copies < 1 or copies % 1 ~= 0 then
					copies = 1
				end
				local tiers = Config.CrestTiers
				profile:Set(
					"Crests." .. grant,
					Crest.give(profile:Get("Crests") or {}, grant, tiers.Order[1], copies, tiers)
				)
				stamp(profile, grant, tiers.Order[1])
			end
			-- Studio only: a map the player has not unlocked yet, so the Maps window and a run on it can be tried.
			local unlock = if RunService:IsStudio() then workspace:GetAttribute("StudioUnlock") else nil
			if type(unlock) == "string" and Config.Maps[unlock] then
				profile:Set("Maps." .. unlock, true)
			end
			-- Studio only: that many chests of every kind (there is no way to buy them yet), so the Backpack can be tried.
			local chests = if RunService:IsStudio() then workspace:GetAttribute("StudioChests") else nil
			if type(chests) == "number" and chests >= 1 and chests % 1 == 0 then
				for id in Config.CrestBox.Chests do
					profile:Set("Chests." .. id, (profile:Get("Chests." .. id) or 0) + chests)
				end
			end
			-- Studio only: Gold to add, so the shop can be tried.
			local gold = if RunService:IsStudio() then workspace:GetAttribute("StudioGold") else nil
			if type(gold) == "number" then
				profile:Set("Gold", (profile:Get("Gold") or 0) + gold)
			end
			Passes.load(plr) -- yields: the second crest needs to know the pass
			if plr.Parent == nil then
				return
			end
			self:_grantCrests(plr, profile)
			self:_publish(plr, profile)
		end)
		:catch(function(err)
			warn(`[PlayerDataService] data of {plr.Name} did not load: {tostring(err)}`)
			plr:Kick("Could not load your data. Please rejoin.") -- never play on default data that would overwrite the save
		end)
end

function PlayerDataService:OwlOnPlayerRemoving(plr: Player)
	-- Deferred: other services flush their counts through AddStat when the player leaves, and that needs the profile.
	task.defer(Data._ReleasePlayer, plr)
end

-- The saved set of unlocked maps (id -> true) of a player, empty until their data has loaded. A map with no Unlock
-- is not in it: ask MapUnlock.isUnlocked or MapUnlock.resolve.
function PlayerDataService:UnlockedSet(plr: Player): { [string]: boolean }
	local profile = Data.Get(plr)
	if profile and DevConfig.UnlockAllMaps then
		local all = {}
		for id in Config.Maps do
			all[id] = true
		end
		return all
	end
	return if profile then profile:Get("Maps") or {} else {}
end

-- Saves that the player has unlocked a map. False when their data is not loaded, the map does not exist, or it is
-- already saved.
function PlayerDataService:Unlock(plr: Player, id: string): boolean
	local profile = Data.Get(plr)
	if profile == nil or Config.Maps[id] == nil or (profile:Get("Maps") or {})[id] == true then
		return false
	end
	profile:Set("Maps." .. id, true)
	self.Client.Unlocked:SetFor(plr, unlockedIds(profile))
	self.Client.Luck:SetFor(plr, self:_luck(plr, profile))
	print(`[PlayerDataService] unlocked user={plr.UserId} map={id}`)
	return true
end

-- The weapons a player may be offered on a level-up: only the starting ones until their data has loaded.
function PlayerDataService:UnlockedWeapons(plr: Player): { string }
	local profile = Data.Get(plr)
	local done = if profile then profile:Get("Missions") or {} else {}
	return Missions.weapons(Config.Unlocked.Weapons, done, Config.Missions, lockedWeapons(plr))
end

-- The items a player may be offered on a level-up: the starting ones, those of a lifetime goal, then those of a finished
-- mission; only the starting ones until their data has loaded.
function PlayerDataService:UnlockedItems(plr: Player): { string }
	local profile = Data.Get(plr)
	local ids =
		ItemUnlocks.items(Config.Unlocked.Items, if profile then profile:Get("Stats") or {} else {}, Config.ItemUnlocks)
	for _, id in Missions.items(if profile then profile:Get("Missions") or {} else {}, Config.Missions) do
		if table.find(ids, id) == nil then
			table.insert(ids, id)
		end
	end
	return ids
end

-- Adds to a lifetime counter (ItemUnlocks.isStat) and tells the player of an item it unlocks. False when the stat is
-- unknown, the amount is not a whole number above 0, or the player's data is not loaded.
function PlayerDataService:AddStat(plr: Player, stat: string, amount: number): boolean
	local profile = Data.Get(plr)
	if profile == nil or not ItemUnlocks.isStat(stat) or amount < 1 or amount % 1 ~= 0 then
		return false
	end
	local before = ItemUnlocks.items(Config.Unlocked.Items, profile:Get("Stats") or {}, Config.ItemUnlocks)
	profile:Set("Stats." .. stat, (profile:Get("Stats." .. stat) or 0) + amount)
	local stats = profile:Get("Stats") or {}
	self.Client.Stats:SetFor(plr, table.clone(stats))
	self.Client.Luck:SetFor(plr, self:_luck(plr, profile))
	for _, id in ItemUnlocks.items(Config.Unlocked.Items, stats, Config.ItemUnlocks) do
		if table.find(before, id) == nil then
			print(`[PlayerDataService] unlocked user={plr.UserId} item={id}`)
			self.Client.ItemUnlocked:Fire(plr, id)
		end
	end
	return true
end

-- Saves that the player has finished a mission. False when their data is not loaded, the mission does not exist or is
-- locked for them, or it is already saved.
function PlayerDataService:CompleteMission(plr: Player, id: string): boolean
	local profile = Data.Get(plr)
	if profile == nil or Config.Missions[id] == nil or (profile:Get("Missions") or {})[id] == true then
		return false
	end
	if table.find(Missions.locked(Config.Missions, lockedWeapons(plr)), id) then
		return false
	end
	profile:Set("Missions." .. id, true)
	self:_grantCrests(plr, profile)
	self:_publishCrests(plr, profile)
	self.Client.Missions:SetFor(plr, missionIds(plr, profile))
	self.Client.Luck:SetFor(plr, self:_luck(plr, profile))
	return true
end

-- Saves everything as unlocked, for the dev command /unlockall: every mission, every item goal (by raising the lifetime
-- counters to it), every map and 1 Basic copy of each crest not owned. There is no undo. False when the player's data is
-- not loaded.
function PlayerDataService:UnlockAll(plr: Player): boolean
	local profile = Data.Get(plr)
	if profile == nil then
		return false
	end
	for id in Config.Missions do
		profile:Set("Missions." .. id, true)
	end
	for _, row in Config.ItemUnlocks do
		profile:Set("Stats." .. row.Stat, math.max(profile:Get("Stats." .. row.Stat) or 0, row.Value))
	end
	for id in Config.Maps do
		profile:Set("Maps." .. id, true)
	end
	local tiers = Config.CrestTiers
	for id in Config.Crests do
		local owned = profile:Get("Crests") or {}
		if not Crest.owns(owned, id, Config.Crests) then
			profile:Set("Crests." .. id, Crest.give(owned, id, tiers.Order[1], 1, tiers))
			stamp(profile, id, tiers.Order[1])
		end
	end
	self:_publish(plr, profile)
	return true
end

-- The bought upgrade levels of a player, empty until their data has loaded.
function PlayerDataService:UpgradeLevels(plr: Player): { [string]: number }
	local profile = Data.Get(plr)
	return if profile then profile:Get("Upgrades") or {} else {}
end

-- Adds Gold a run paid. False when the player's data is not loaded.
function PlayerDataService:AddGold(plr: Player, amount: number): boolean
	local profile = Data.Get(plr)
	if profile == nil then
		return false
	end
	local gold = (profile:Get("Gold") or 0) + amount
	profile:Set("Gold", gold)
	self.Client.Gold:SetFor(plr, gold)
	return true
end

-- Sets every upgrade back to level 0, for the dev command /resetupgrades. No Gold is given back. A run in progress keeps
-- the stats LoadoutService read at load. False when the player's data is not loaded.
function PlayerDataService:ResetUpgrades(plr: Player): boolean
	local profile = Data.Get(plr)
	if profile == nil then
		return false
	end
	profile:Set("Upgrades", {})
	self.Client.Upgrades:SetFor(plr, {})
	return true
end

-- Buys the next level of an upgrade. Lobby only. False changes nothing. Nothing yields between reading the Gold and
-- writing both values, so two purchases cannot spend the same Gold.
function PlayerDataService.Client:Buy(plr: Player, upgradeId: any): boolean
	if ReplicatedStorage:GetAttribute("Mode") ~= "Lobby" or type(upgradeId) ~= "string" then
		return false
	end
	local profile = Data.Get(plr)
	if profile == nil then
		return false
	end
	local levels = table.clone(profile:Get("Upgrades") or {})
	local gold, level = Upgrades.buy(profile:Get("Gold") or 0, levels, upgradeId, Config.Upgrades.Rows)
	if gold == nil then
		return false
	end
	levels[upgradeId :: string] = level
	local spent = (profile:Get("Gold") or 0) - gold
	profile:Set("Gold", gold)
	profile:Set("Upgrades", levels)
	self.Client.Gold:SetFor(plr, gold)
	self.Client.Upgrades:SetFor(plr, table.clone(levels))
	self:AddStat(plr, "goldSpent", spent)
	return true
end

-- Equips a crest at a tier the player has a copy of; with the Double Crest pass it takes the free slot, else the place
-- of the one held longest (Crest.hold). Lobby only: a run never changes it. False changes nothing.
function PlayerDataService.Client:Equip(plr: Player, crestId: string?, tier: string?): boolean
	if ReplicatedStorage:GetAttribute("Mode") ~= "Lobby" or type(crestId) ~= "string" or type(tier) ~= "string" then
		return false
	end
	local profile = Data.Get(plr)
	if
		profile == nil
		or Crest.copies(profile:Get("Crests") or {}, crestId, tier, Config.Crests, Config.CrestTiers) < 1
	then
		return false
	end
	saveHeld(plr, profile, Crest.hold(heldOf(plr, profile), crestId, tier, slotsOf(plr)))
	self:_publishCrests(plr, profile)
	return true
end

-- Takes one of two held crests off; the last one stays. Lobby only.
function PlayerDataService.Client:Unequip(plr: Player, crestId: string?): boolean
	if ReplicatedStorage:GetAttribute("Mode") ~= "Lobby" or type(crestId) ~= "string" then
		return false
	end
	local profile = Data.Get(plr)
	if profile == nil then
		return false
	end
	local held = heldOf(plr, profile)
	local left = Crest.drop(held, crestId)
	if #left == #held then
		return false
	end
	saveHeld(plr, profile, left)
	self:_publishCrests(plr, profile)
	return true
end

-- Merges MergeCost copies of a crest's tier into 1 copy of the next tier (Crest.merge). Lobby only. False changes
-- nothing. Nothing yields, so the copies leave and the new one arrives together. When the merge uses up the copies of
-- a held crest, the new copy is the one held.
function PlayerDataService.Client:MergeCrest(plr: Player, crestId: string?, tier: string?): boolean
	if ReplicatedStorage:GetAttribute("Mode") ~= "Lobby" or type(crestId) ~= "string" or type(tier) ~= "string" then
		return false
	end
	local profile = Data.Get(plr)
	if profile == nil then
		return false
	end
	local merged, nextTier = Crest.merge(profile:Get("Crests") or {}, crestId, tier, Config.Crests, Config.CrestTiers)
	if merged == nil or nextTier == nil then
		return false
	end
	local held = heldOf(plr, profile)
	profile:Set("Crests." .. crestId, merged)
	stamp(profile, crestId, nextTier)
	if Crest.copies({ [crestId] = merged }, crestId, tier, Config.Crests, Config.CrestTiers) < 1 then
		for _, h in held do
			if h.id == crestId and h.tier == tier then
				h.tier = nextTier
				saveHeld(plr, profile, held)
			end
		end
	end
	self:_publishCrests(plr, profile)
	return true
end

-- Buys `count` chests of a kind with Gold (Config.CrestBox), at the shop stall. Lobby only. False and nothing changes
-- when the kind is not in Config.CrestBox.Chests, `count` is not one of Config.CrestBox.Counts, the Gold is short, the
-- player is not near the stall (LobbyVoxel.stallPoint, a little more than the window opens at) or the data is not loaded.
function PlayerDataService.Client:BuyChest(plr: Player, chestId: any, count: any): boolean
	local chest = if type(chestId) == "string" then Config.CrestBox.Chests[chestId] else nil
	if
		ReplicatedStorage:GetAttribute("Mode") ~= "Lobby"
		or chest == nil
		or type(count) ~= "number"
		or table.find(Config.CrestBox.Counts, count) == nil
	then
		return false
	end
	local profile = Data.Get(plr)
	local root = if plr.Character then plr.Character:FindFirstChild("HumanoidRootPart") else nil
	if profile == nil or root == nil then
		return false
	end
	local shopX, shopZ = LobbyVoxel.stallPoint("Shop", 0, LobbyVoxel.Config.OpenAt)
	if (Vector3.new(shopX, root.Position.Y, shopZ) - root.Position).Magnitude > LobbyVoxel.Config.OpenRadius * 1.5 then
		return false
	end
	local cost = chest.Price * count
	if (profile:Get("Gold") or 0) < cost then
		return false
	end
	local gold = (profile:Get("Gold") or 0) - cost
	profile:Set("Gold", gold)
	profile:Set("Chests." .. chestId, (profile:Get("Chests." .. chestId) or 0) + count)
	self.Client.Gold:SetFor(plr, gold)
	self.Client.Chests:SetFor(plr, table.clone(profile:Get("Chests") or {}))
	self:AddStat(plr, "goldSpent", cost)
	return true
end

-- Gives today's daily reward (Shared/Daily). Lobby only, the day is the server's. False changes nothing. Nothing yields
-- between the check and the writes, so two calls cannot both be paid.
function PlayerDataService.Client:ClaimDaily(plr: Player): boolean
	local profile = Data.Get(plr)
	if ReplicatedStorage:GetAttribute("Mode") ~= "Lobby" or profile == nil then
		return false
	end
	local reward, saved = Daily.claim(profile:Get("Daily"), Daily.day(os.time()), Config.Daily)
	if reward == nil then
		return false
	end
	profile:Set("Daily", saved)
	if reward.Chest then
		profile:Set("Chests." .. reward.Chest, (profile:Get("Chests." .. reward.Chest) or 0) + 1)
		self.Client.Chests:SetFor(plr, table.clone(profile:Get("Chests") or {}))
	else
		self:AddGold(plr, reward.Gold)
	end
	self.Client.Daily:SetFor(plr, table.clone(saved))
	print(`[PlayerDataService] daily user={plr.UserId} claim={saved.Claims}`)
	return true
end

-- Opens `count` chests of a kind the player owns (Config.CrestBox, Shared/CrestBox): rolls a crest and a tier for each
-- from the odds of that kind, gives the copies and returns what came up as groups, sorted for the result screen. Lobby
-- only. Returns nil and changes nothing when the kind is unknown, `count` is not one of Config.CrestBox.UseCounts or
-- all the chests of that kind the player owns, the player owns fewer chests or the data is not loaded. Nothing yields between the roll and the writes, so the chests
-- and the copies move together.
function PlayerDataService.Client:OpenBox(plr: Player, chestId: any, count: any): { CrestBox.Group }?
	local chest = if type(chestId) == "string" then Config.CrestBox.Chests[chestId] else nil
	if ReplicatedStorage:GetAttribute("Mode") ~= "Lobby" or chest == nil or type(count) ~= "number" then
		return nil
	end
	local profile = Data.Get(plr)
	if profile == nil then
		return nil
	end
	local pool = CrestBox.pool(Config.Crests, self:UnlockedWeapons(plr))
	local ownedChests = profile:Get("Chests." .. chestId) or 0
	-- A count of UseCounts, or every chest owned (the Backpack's last button).
	local allowed = table.find(Config.CrestBox.UseCounts, count) ~= nil or (count == ownedChests and count >= 1)
	if #pool == 0 or not allowed or ownedChests < count then
		return nil
	end
	local tiers = Config.CrestTiers
	local odds = CrestBox.odds(chest.Odds, tiers.Order, self:_luck(plr, profile))
	local results = CrestBox.rollMany(count, odds, tiers.Order, pool, math.random)

	local owned = table.clone(profile:Get("Crests") or {})
	local added = table.clone(profile:Get("CrestAdded") or {})
	local seq = profile:Get("CrestSeq") or 0
	for _, result in results do
		owned[result.Id] = Crest.give(owned, result.Id, result.Tier, 1, tiers)
		seq = CrestBox.stamp(added, seq, result.Id, result.Tier)
	end
	profile:Set("Chests." .. chestId, ownedChests - count)
	profile:Set("Crests", owned)
	profile:Set("CrestSeq", seq)
	profile:Set("CrestAdded", added)
	self.Client.Chests:SetFor(plr, table.clone(profile:Get("Chests") or {}))
	self:_publishCrests(plr, profile)
	return CrestBox.group(results, added, tiers.Order)
end

return PlayerDataService
