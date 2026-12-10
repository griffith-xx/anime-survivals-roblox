local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Config = require(ReplicatedStorage.Shared.Config)

local Data = Owl.Util.Data
local RateLimiter = Owl.Util.RateLimiter
local TypeChecker = Owl.Util.TypeChecker

-- A player's saved data (ProfileStore through OwlData), loaded in the lobby and in a run: the lobby edits it, a run
-- reads it (docs/superpowers/specs/2026-12-10-kit-system-design.md). Nothing loads or releases a profile by itself,
-- so this Service does both. The profile holds Kits (id -> true) and Equipped (id), see Kit.newProfile.
local PlayerDataService = Owl.CreateService({
	Name = "PlayerDataService",
	Middleware = {
		Inbound = {
			RateLimiter.perPlayer(4, 1, "PlayerDataService"),
			-- Optional: this also guards the empty request a client sends to read a Property (MISTAKE.md 9).
			TypeChecker.args("string?"),
		},
	},
	Client = {
		Owned = Owl.CreateProperty({}), -- ids of the kits the player owns, sorted
		Equipped = Owl.CreateProperty(""), -- the kit id a run will use, "" until the data has loaded
	},
})

local function ownedIds(profile): { string }
	local owned = profile:Get("Kits") or {}
	local ids = {}
	for id in Config.Kits do
		if Kit.owns(owned, id, Config.Kits) then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	return ids
end

function PlayerDataService:_publish(plr: Player, profile)
	self.Client.Owned:SetFor(plr, ownedIds(profile))
	local equipped = Kit.resolveEquipped(profile:Get("Kits") or {}, profile:Get("Equipped"), Config.Kits)
	self.Client.Equipped:SetFor(plr, equipped)
	print(`[PlayerDataService] loaded user={plr.UserId} equipped={equipped}`)
end

function PlayerDataService:OwlOnPlayerAdded(plr: Player)
	Data.Load(plr, { storeName = Config.Data.StoreName, schema = Kit.newProfile(Config.Kits) })
		:andThen(function(profile)
			-- Studio only: a kit the player does not own yet, so equipping can be tried.
			local grant = if RunService:IsStudio() then workspace:GetAttribute("StudioGrant") else nil
			if type(grant) == "string" and Config.Kits[grant] then
				profile:Set("Kits." .. grant, true)
			end
			self:_publish(plr, profile)
		end)
		:catch(function(err)
			warn(`[PlayerDataService] data of {plr.Name} did not load: {tostring(err)}`)
			plr:Kick("Could not load your data. Please rejoin.") -- never play on default data that would overwrite the save
		end)
end

function PlayerDataService:OwlOnPlayerRemoving(plr: Player)
	Data._ReleasePlayer(plr)
end

-- Equips an owned kit. Lobby only: a run never changes it. False changes nothing.
function PlayerDataService.Client:Equip(plr: Player, kitId: string?): boolean
	if ReplicatedStorage:GetAttribute("Mode") ~= "Lobby" or type(kitId) ~= "string" then
		return false
	end
	local profile = Data.Get(plr)
	if profile == nil or not Kit.owns(profile:Get("Kits") or {}, kitId, Config.Kits) then
		return false
	end
	profile:Set("Equipped", kitId)
	self.Client.Equipped:SetFor(plr, kitId)
	return true
end

return PlayerDataService
