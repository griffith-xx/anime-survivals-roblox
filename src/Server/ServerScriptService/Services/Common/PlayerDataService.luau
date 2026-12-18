local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local ItemUnlocks = require(ReplicatedStorage.Shared.ItemUnlocks)
local Crest = require(ReplicatedStorage.Shared.Crest)
local Config = require(ReplicatedStorage.Shared.Config)
local MapUnlock = require(ReplicatedStorage.Shared.MapUnlock)
local Missions = require(ReplicatedStorage.Shared.Missions)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)
local DevConfig = require(ServerStorage.Config.Dev)

local Data = Owl.Util.Data
local RateLimiter = Owl.Util.RateLimiter
local TypeChecker = Owl.Util.TypeChecker

-- A player's saved data (ProfileStore through OwlData), loaded in the lobby and in a run: the lobby edits it, a run
-- reads it (docs/superpowers/specs/2026-12-10-kit-system-design.md). Nothing loads or releases a profile by itself,
-- so this Service does both. The profile holds Crests (id -> tier -> copies, an old save has true) and Equipped (id) with
-- EquippedTier, see Shared/Crest and Crest.newProfile, and Maps
-- (id -> true, the maps unlocked beyond those that are always open, see Shared/MapUnlock), Gold (number), Upgrades
-- (id -> level, see Shared/Upgrades), Missions (id -> true, the finished ones, see Shared/Missions) and Stats (lifetime
-- counters that unlock items, see Shared/ItemUnlocks).
local PlayerDataService = Owl.CreateService({
	Name = "PlayerDataService",
	Middleware = {
		Inbound = {
			-- A client reads each Property with one request (9 here) before it asks for anything (MISTAKE.md 26).
			RateLimiter.perPlayer(12, 1, "PlayerDataService"),
			-- Optional: this also guards the empty request a client sends to read a Property (MISTAKE.md 9).
			-- Two arguments: Equip and MergeCrest take a crest id and a tier.
			TypeChecker.args("string?", "string?"),
		},
	},
	Client = {
		Copies = Owl.CreateProperty({}), -- crest id -> tier -> copies, of the crests the player owns (Crest.view)
		Equipped = Owl.CreateProperty(""), -- the crest id a run will use, "" until the data has loaded
		EquippedTier = Owl.CreateProperty(""), -- the tier of that crest, "" until the data has loaded
		Unlocked = Owl.CreateProperty({}), -- ids of the maps the player may play, sorted
		Gold = Owl.CreateProperty(0), -- saved Gold, to spend in the lobby
		Upgrades = Owl.CreateProperty({}), -- upgrade id -> bought level
		Missions = Owl.CreateProperty({}), -- ids of the finished missions, sorted
		LockedMissions = Owl.CreateProperty({}), -- ids of the missions this player cannot finish for now, sorted
		Stats = Owl.CreateProperty({}), -- lifetime counters (Shared/ItemUnlocks): chests, gems, goldSpent
		ItemUnlocked = Owl.CreateSignal(), -- (itemId: string), to the player whose stats just unlocked an item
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
			for id in Config.Upgrades.Rows do
				levels[id] = Upgrades.level({ [id] = level }, id, Config.Upgrades.Prices)
			end
			profile:Set("Upgrades", levels)
		end
	end)
end

-- The crest and tier a run uses (Crest.resolveEquipped): the saved pair, or the nearest one the player still has.
local function equippedOf(profile): (string, string)
	return Crest.resolveEquipped(
		profile:Get("Crests") or {},
		profile:Get("Equipped"),
		profile:Get("EquippedTier"),
		Config.Crests,
		Config.CrestTiers
	)
end

local function unlockedIds(profile): { string }
	local saved = profile:Get("Maps") or {}
	local ids = {}
	for id in Config.Maps do
		if MapUnlock.isUnlocked(saved, id, Config.Maps) then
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

-- Sends the copies and the equipped pair; returns the pair.
function PlayerDataService:_publishCrests(plr: Player, profile): (string, string)
	local equipped, tier = equippedOf(profile)
	self.Client.Copies:SetFor(plr, Crest.view(profile:Get("Crests") or {}, Config.Crests, Config.CrestTiers))
	self.Client.Equipped:SetFor(plr, equipped)
	self.Client.EquippedTier:SetFor(plr, tier)
	return equipped, tier
end

function PlayerDataService:_publish(plr: Player, profile)
	local equipped, tier = self:_publishCrests(plr, profile)
	self.Client.Unlocked:SetFor(plr, unlockedIds(profile))
	self.Client.Gold:SetFor(plr, profile:Get("Gold") or 0)
	self.Client.Upgrades:SetFor(plr, table.clone(profile:Get("Upgrades") or {}))
	self.Client.Missions:SetFor(plr, missionIds(plr, profile))
	self.Client.LockedMissions:SetFor(plr, Missions.locked(Config.Missions, lockedWeapons(plr)))
	self.Client.Stats:SetFor(plr, table.clone(profile:Get("Stats") or {}))
	print(`[PlayerDataService] loaded user={plr.UserId} equipped={equipped} tier={tier}`)
end

function PlayerDataService:OwlOnPlayerAdded(plr: Player)
	local schema = Crest.newProfile(Config.Crests, Config.CrestTiers)
	schema.Maps = {}
	schema.Gold = 0
	schema.Upgrades = {}
	schema.Missions = {}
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
			end
			-- Studio only: a map the player has not unlocked yet, so the Maps window and a run on it can be tried.
			local unlock = if RunService:IsStudio() then workspace:GetAttribute("StudioUnlock") else nil
			if type(unlock) == "string" and Config.Maps[unlock] then
				profile:Set("Maps." .. unlock, true)
			end
			-- Studio only: Gold to add, so the shop can be tried.
			local gold = if RunService:IsStudio() then workspace:GetAttribute("StudioGold") else nil
			if type(gold) == "number" then
				profile:Set("Gold", (profile:Get("Gold") or 0) + gold)
			end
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
	print(`[PlayerDataService] unlocked user={plr.UserId} map={id}`)
	return true
end

-- The weapons a player may be offered on a level-up: only the starting ones until their data has loaded.
function PlayerDataService:UnlockedWeapons(plr: Player): { string }
	local profile = Data.Get(plr)
	local done = if profile then profile:Get("Missions") or {} else {}
	return Missions.weapons(Config.Unlocked.Weapons, done, Config.Missions, lockedWeapons(plr))
end

-- The items a player may be offered on a level-up: only the starting ones until their data has loaded.
function PlayerDataService:UnlockedItems(plr: Player): { string }
	local profile = Data.Get(plr)
	return ItemUnlocks.items(
		Config.Unlocked.Items,
		if profile then profile:Get("Stats") or {} else {},
		Config.ItemUnlocks
	)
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
	self.Client.Missions:SetFor(plr, missionIds(plr, profile))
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

-- Buys the next level of an upgrade. Lobby only. False changes nothing. Nothing yields between reading the Gold and
-- writing both values, so two purchases cannot spend the same Gold.
function PlayerDataService.Client:Buy(plr: Player, upgradeId: string?): boolean
	if ReplicatedStorage:GetAttribute("Mode") ~= "Lobby" then
		return false
	end
	local profile = Data.Get(plr)
	if profile == nil then
		return false
	end
	local levels = table.clone(profile:Get("Upgrades") or {})
	local gold, level =
		Upgrades.buy(profile:Get("Gold") or 0, levels, upgradeId, Config.Upgrades.Rows, Config.Upgrades.Prices)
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

-- Buys a copy of a crest with Gold (Crest.buy), as often as the player likes. Lobby only. False changes nothing.
-- Nothing yields between reading the Gold and writing both values, so two purchases cannot spend the same Gold.
function PlayerDataService.Client:BuyCrest(plr: Player, crestId: string?): boolean
	if ReplicatedStorage:GetAttribute("Mode") ~= "Lobby" then
		return false
	end
	local profile = Data.Get(plr)
	if profile == nil then
		return false
	end
	local owned = profile:Get("Crests") or {}
	local gold = Crest.buy(owned, crestId, profile:Get("Gold") or 0, Config.Crests, self:UnlockedWeapons(plr))
	if gold == nil then
		return false
	end
	local spent = (profile:Get("Gold") or 0) - gold
	local tiers = Config.CrestTiers
	profile:Set("Gold", gold)
	profile:Set("Crests." .. crestId :: string, Crest.give(owned, crestId :: string, tiers.Order[1], 1, tiers))
	self.Client.Gold:SetFor(plr, gold)
	self:_publishCrests(plr, profile)
	self:AddStat(plr, "goldSpent", spent)
	return true
end

-- Equips a crest at a tier the player has a copy of. Lobby only: a run never changes it. False changes nothing.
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
	profile:Set("Equipped", crestId)
	profile:Set("EquippedTier", tier)
	self:_publishCrests(plr, profile)
	return true
end

-- Merges MergeCost copies of a crest's tier into 1 copy of the next tier (Crest.merge). Lobby only. False changes
-- nothing. Nothing yields, so the copies leave and the new one arrives together. When the merge uses up the copies of
-- the equipped pair, the new copy is the one equipped.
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
	local equipped, equippedTier = equippedOf(profile)
	profile:Set("Crests." .. crestId, merged)
	if
		equipped == crestId
		and equippedTier == tier
		and Crest.copies({ [crestId] = merged }, crestId, tier, Config.Crests, Config.CrestTiers) < 1
	then
		profile:Set("Equipped", crestId)
		profile:Set("EquippedTier", nextTier)
	end
	self:_publishCrests(plr, profile)
	return true
end

return PlayerDataService
