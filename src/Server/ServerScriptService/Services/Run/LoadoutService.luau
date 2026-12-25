local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Crest = require(ReplicatedStorage.Shared.Crest)
local Config = require(ReplicatedStorage.Shared.Config)
local Passes = require(ServerScriptService.Passes)
local Evolution = require(ReplicatedStorage.Shared.Evolution)
local Loadout = require(ReplicatedStorage.Shared.Loadout)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)

-- Module level: player hooks run before OwlInit (MISTAKE.md 3). Per run, not per character, so a
-- respawn keeps the loadout (MISTAKE.md 4).
local loadouts: { [Player]: any } = {}
local maxHp: { [Player]: number } = {} -- with the player's permanent HP upgrade
local charges: { [Player]: { [string]: number } } = {} -- reroll, skip, banish a run, from the permanent upgrades

-- Weapons and items each player holds. Properties carry a flat array: id, level, id, level, ...
-- Stats is what their crest, upgrades and items add up to: Loadout.mods plus `hp`, the max HP (the Stats panel).
-- Party is the same for everyone: { player, weapons, items } of each player with a loadout (the HUD's top right).
local LoadoutService = Owl.CreateService({
	Name = "LoadoutService",
	Client = {
		Weapons = Owl.CreateProperty({}),
		Items = Owl.CreateProperty({}),
		Stats = Owl.CreateProperty({}),
		Party = Owl.CreateProperty({}),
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
	local stats = Loadout.mods(l, Config.Items, Config.Weapons)
	stats.hp = self:MaxHp(plr)
	self.Client.Stats:SetFor(plr, stats)
	self:_sendParty()
end

function LoadoutService:_sendParty()
	local party = {}
	for _, plr in Players:GetPlayers() do
		local l = loadouts[plr]
		if l then
			table.insert(party, { player = plr, weapons = flat(l.weapons), items = flat(l.items) })
		end
	end
	self.Client.Party:Set(party)
end

-- A player has no loadout until the data has loaded (PlayerDataService), then the one the equipped crest gives. It
-- does not wait for the character, and a respawn keeps it.
function LoadoutService:OwlOnProfileLoaded(plr: Player, profile)
	Passes.load(plr) -- yields: the second crest and the VIP charges need to know the passes
	if loadouts[plr] ~= nil or plr.Parent == nil then
		return
	end
	local id, tier = Crest.resolveEquipped(
		profile:Get("Crests") or {},
		profile:Get("Equipped"),
		profile:Get("EquippedTier"),
		Config.Crests,
		Config.CrestTiers
	)
	local crest = Config.Crests[id]
	-- The permanent upgrades add to the same stats as the crest (its bonus is times the tier's); Loadout.mods ignores
	-- their hp.
	local bought = Upgrades.bonus(profile:Get("Upgrades") or {}, Config.Upgrades.Rows)
	-- The second crest (a pass) gives its bonus only, not its weapons or items.
	local bonus = Crest.bonusAt(crest.Bonus, tier, Config.CrestTiers)
	if Passes.has(plr, "SecondCrest") then
		local second, secondTier = Crest.resolveSecond(
			profile:Get("Crests") or {},
			profile:Get("Equipped2"),
			profile:Get("Equipped2Tier"),
			id,
			Config.Crests,
			Config.CrestTiers
		)
		if second then
			bonus = Upgrades.add(bonus, Crest.bonusAt(Config.Crests[second].Bonus, secondTier, Config.CrestTiers))
		end
	end
	loadouts[plr] = Loadout.new(crest.Weapons or { crest.Weapon }, crest.Items, Upgrades.add(bonus, bought))
	maxHp[plr] = Config.Player.MaxHp + (bought.hp or 0)
	charges[plr] = { reroll = bought.reroll or 0, skip = bought.skip or 0, banish = bought.banish or 0 }
	print(`[LoadoutService] loadout user={plr.UserId} crest={id} tier={tier}`)
	self:_send(plr)
	if RunService:IsStudio() and workspace:GetAttribute("StudioFullLoadout") then
		self:_fillAll(plr)
	end
end

-- Studio only (the Workspace attribute StudioFullLoadout): every weapon and item up to its top level, as far as the
-- slots go (weapons and items in name order).
function LoadoutService:_fillAll(plr: Player)
	for kind, defs in { weapon = Config.Weapons, item = Config.Items } do
		local ids = {}
		for id in defs do
			table.insert(ids, id)
		end
		table.sort(ids)
		for _, id in ids do
			local more = true
			while more do
				more = self:Grant(plr, kind, id) -- false at the top level or with no free slot
			end
		end
	end
end

function LoadoutService:OwlOnPlayerRemoving(plr: Player)
	loadouts[plr] = nil
	maxHp[plr] = nil
	charges[plr] = nil
	self:_sendParty()
end

-- The reroll, skip and banish charges of a whole run (LevelUpService counts what is used): the bought upgrades, and
-- one more of each with the VIP pass.
function LoadoutService:Charges(plr: Player): { [string]: number }
	local bought = charges[plr]
	if bought == nil or not Passes.has(plr, "VIP") then
		return bought or {}
	end
	local extra = Config.Products.Passes.VIP.Charges
	return { reroll = bought.reroll + extra, skip = bought.skip + extra, banish = bought.banish + extra }
end

-- The player's max HP in this run: the base one and the permanent HP upgrade, plus Vitality, once their data has loaded.
function LoadoutService:MaxHp(plr: Player): number
	return (maxHp[plr] or Config.Player.MaxHp) + math.floor(self:Mods(plr).maxhp)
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
	return Loadout.mods(l, Config.Items, Config.Weapons)
end

return LoadoutService
