local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Charm = require(ReplicatedStorage.Shared.Charm)
local Config = require(ReplicatedStorage.Shared.Config)
local Evolution = require(ReplicatedStorage.Shared.Evolution)
local Loadout = require(ReplicatedStorage.Shared.Loadout)

-- Module level: player hooks run before OwlInit (MISTAKE.md 3). Per run, not per character, so a
-- respawn keeps the loadout (MISTAKE.md 4).
local loadouts: { [Player]: any } = {}

-- Weapons and items each player holds. Properties carry a flat array: id, level, id, level, ...
local LoadoutService = Owl.CreateService({
	Name = "LoadoutService",
	Client = {
		Weapons = Owl.CreateProperty({}),
		Items = Owl.CreateProperty({}),
	},
})

local function flat(entries): { any }
	local out = {}
	for _, e in entries do
		table.insert(out, e.id)
		table.insert(out, e.level)
	end
	return out
end

function LoadoutService:_send(plr: Player)
	local l = loadouts[plr]
	self.Client.Weapons:SetFor(plr, flat(l.weapons))
	self.Client.Items:SetFor(plr, flat(l.items))
end

-- A player has no loadout until the data has loaded (PlayerDataService), then the one the equipped charm gives. It
-- does not wait for the character, and a respawn keeps it.
function LoadoutService:OwlOnProfileLoaded(plr: Player, profile)
	if loadouts[plr] ~= nil or plr.Parent == nil then
		return
	end
	local id = Charm.resolveEquipped(profile:Get("Charms") or {}, profile:Get("Equipped"), Config.Charms)
	local charm = Config.Charms[id]
	loadouts[plr] = Loadout.new({ charm.Weapon }, charm.Items, charm.Bonus)
	print(`[LoadoutService] loadout user={plr.UserId} charm={id}`)
	self:_send(plr)
end

function LoadoutService:OwlOnPlayerRemoving(plr: Player)
	loadouts[plr] = nil
end

function LoadoutService:Get(plr: Player)
	return loadouts[plr]
end

-- kind is "weapon" or "item". False when the player holds the maximum or has no free slot.
function LoadoutService:Grant(plr: Player, kind: string, id: string): boolean
	local l = loadouts[plr]
	local slots = if kind == "weapon" then Config.Loadout.WeaponSlots else Config.Loadout.ItemSlots
	if l == nil or not Loadout.grant(l, kind, id, slots, Config.maxLevel) then
		return false
	end
	self:_send(plr)
	return true
end

-- Applies an evolution recipe (Evolution.apply) to the player's loadout. False changes nothing.
function LoadoutService:Evolve(plr: Player, recipe: Evolution.Recipe): boolean
	local l = loadouts[plr]
	if l == nil or not Evolution.apply(l, recipe) then
		return false
	end
	self:_send(plr)
	return true
end

-- A player whose data has not loaded yet has no loadout: neutral multipliers.
function LoadoutService:Mods(plr: Player)
	local l = loadouts[plr]
	if l == nil then
		return Loadout.neutral()
	end
	return Loadout.mods(l, Config.Items)
end

return LoadoutService
