local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)

local TICK = 0.2
local AUTOSAVE_SECONDS = 60

-- Module level: player hooks run before OwlInit (MISTAKE.md 3).
local shown: { [Player]: number } = {} -- the Gold last sent to each client
local paid: { [number]: number } = {} -- UserId -> Gold of this run already saved
local paidKills: { [number]: number } = {} -- UserId -> kills of this run already added to their Stats
local earned: { [number]: { base: number, gold: number } } = {} -- UserId -> Gold of this run so far (Upgrades.accrue)
local bonus: { [number]: number } = {} -- UserId -> base Gold from level-up bonuses (LevelUpService), multiplied like the rest

-- The Gold of a run: what the party's time and kills are worth to each player, shown while the run goes on, saved
-- every AUTOSAVE_SECONDS and when it ends for them (docs/superpowers/specs/2026-12-13-gold-upgrades-design.md). A player
-- who disconnects keeps what was saved.
local RewardService = Owl.CreateService({
	Name = "RewardService",
	Dependencies = { "RunDirectorService", "EnemyService", "PlayerDataService", "LoadoutService" },
	Client = {
		Gold = Owl.CreateProperty(0), -- this player's Gold of the run
		Coins = Owl.CreateSignal(), -- flat array x, z: where the kills that paid a coin happened
		Kills = Owl.CreateProperty(0), -- the party's, sent when a run's payout runs, for the end screen
	},
})

function RewardService:OwlInit()
	self.RunDirector = Owl.GetService("RunDirectorService")
	self.EnemyService = Owl.GetService("EnemyService")
	self.PlayerDataService = Owl.GetService("PlayerDataService")
	self.LoadoutService = Owl.GetService("LoadoutService")
end

-- The multiplier is the permanent upgrade and the Fortune item together (Loadout.mods), times the map's GoldMultiplier,
-- times the number of players in the run (owner, 2026-12-24). Nothing builds up until the
-- player has a loadout, so their upgrade is not missed.
function RewardService:_total(plr: Player): number
	local mine = earned[plr.UserId]
	if mine == nil then
		mine = { base = 0, gold = 0 }
		earned[plr.UserId] = mine
	end
	local base = mine.base
	if self.LoadoutService:Get(plr) then
		base = Upgrades.earned(self.RunDirector:PlayedSeconds(), self.EnemyService:Kills(), 0, Config.Gold)
			+ (bonus[plr.UserId] or 0)
	end
	local multiplier = self.LoadoutService:Mods(plr).gold
		* Config.Maps[Config.Run.Map].GoldMultiplier
		* math.max(1, #Players:GetPlayers())
	return Upgrades.accrue(mine, base, multiplier)
end

-- Base Gold from a level-up bonus; the next tick multiplies it and shows it.
function RewardService:AddBonus(plr: Player, gold: number)
	bonus[plr.UserId] = (bonus[plr.UserId] or 0) + gold
end

-- Base Gold from a companion spirit, with a few coins that only its owner sees, thrown up round (x, z).
function RewardService:Shower(plr: Player, gold: number, x: number, z: number)
	self:AddBonus(plr, gold)
	local spots = {}
	for k = 1, 5 do
		local angle = k / 5 * math.pi * 2
		spots[2 * k - 1], spots[2 * k] = x + math.cos(angle) * 4, z + math.sin(angle) * 4
	end
	self.Client.Coins:Fire(plr, spots)
end

function RewardService:_show(plr: Player, total: number)
	if shown[plr] ~= total then
		shown[plr] = total
		self.Client.Gold:SetFor(plr, total)
	end
end

-- Adds what has not been saved yet, so being called again (Lobby pressed twice, a failed teleport and then the end of
-- the run) never pays the same Gold twice.
function RewardService:_save(plr: Player)
	local total = self:_total(plr)
	self:_show(plr, total)
	-- The party's kills count towards unlocking Reach (Shared/ItemUnlocks), for every player, alive or dead.
	local kills = self.EnemyService:Kills()
	local newKills = kills - (paidKills[plr.UserId] or 0)
	if newKills > 0 and self.PlayerDataService:AddStat(plr, "kills", newKills) then
		paidKills[plr.UserId] = kills
	end
	local due = total - (paid[plr.UserId] or 0)
	if due > 0 and self.PlayerDataService:AddGold(plr, due) then
		paid[plr.UserId] = total
		print(
			`[RewardService] saved user={plr.UserId} gold={due} total={total} kills={self.EnemyService:Kills()} seconds={math.floor(
				self.RunDirector:PlayedSeconds()
			)}`
		)
	end
end

function RewardService:OwlStart()
	self.RunDirector:OnPayout(function(plr: Player)
		self.Client.Kills:Set(self.EnemyService:Kills())
		self:_save(plr)
	end)
	Owl.Util.Scheduler:Every(AUTOSAVE_SECONDS, function()
		for _, plr in Players:GetPlayers() do
			self:_save(plr)
		end
	end)
	Owl.Util.Scheduler:Every(TICK, function()
		for _, plr in Players:GetPlayers() do
			self:_show(plr, self:_total(plr))
		end
		local spots = self.EnemyService:TakeCoinSpots()
		if #spots > 0 then
			self.Client.Coins:FireAll(spots)
		end
	end)
end

function RewardService:OwlOnPlayerRemoving(plr: Player)
	shown[plr] = nil
end

return RewardService
