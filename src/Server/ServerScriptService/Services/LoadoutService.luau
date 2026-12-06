local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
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

function LoadoutService:OwlOnCharacterAdded(plr: Player)
	if loadouts[plr] == nil then
		loadouts[plr] = Loadout.new(Config.Loadout.Start)
		self:_send(plr)
	end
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
	if l == nil or not Loadout.grant(l, kind, id, slots, Config.Loadout.MaxLevel) then
		return false
	end
	self:_send(plr)
	return true
end

-- A player whose character has not been added yet has no loadout: neutral multipliers.
function LoadoutService:Mods(plr: Player)
	local l = loadouts[plr]
	if l == nil then
		return { damage = 1, cooldown = 1, pickup = 1 }
	end
	return Loadout.mods(l, Config.Items)
end

return LoadoutService
