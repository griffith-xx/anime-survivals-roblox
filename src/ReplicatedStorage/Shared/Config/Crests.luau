-- Crests (owner, 2026-12-16; they were called kits). The saved data key is "Crests" (the old "Kits" key is no longer read).
-- A crest is what a player equips before a run (GAME_DESIGN.md, Meta progression). Keys are saved in the player's data, so
-- never rename one. Weapon is the weapon the run starts with, Items are held from the start (id -> level, in item slots,
-- they level up as usual) and Bonus adds to a stat of Loadout.neutral() in the unit of Items.PerLevel (0.15 = +15%).
-- Free crests belong to every player; one with a Price is bought with Gold in the lobby, once its weapon is unlocked
-- (Crest.buy). Crest.validate checks the rows when the server starts. The prices and bonuses are proposals.
return {
	Broken = { -- the id is saved in player data: it keeps this name although the shown name is Starter Crest
		Name = "Starter Crest",
		Tier = "Basic",
		Free = true,
		Weapon = "Whip", -- owner, 2026-12-16 (it was the Katana)
		Icon = "rbxassetid://107820441298495", -- scripts/ASSETS.md; a crest without one shows its weapon's icon
		Items = { Guard = 1 },
		Bonus = { damage = 0.15 }, -- Might +15% (owner, 2026-12-10)
	},
	-- Parked (owner, 2026-12-15): only the Starter Crest for now, the crests come back with the unlock redesign. Bring a row
	-- back by moving it out of this comment.
	--[[
	Lancer = {
		Name = "Lancer Crest",
		Tier = "Basic",
		Price = 300,
		Weapon = "Lance",
		Items = { Reach = 1 },
		Bonus = { armor = -0.15 }, -- 15% less damage taken
	},
	Storm = {
		Name = "Storm Crest",
		Tier = "Basic",
		Price = 500,
		Weapon = "Lightning",
		Items = { Magnet = 1 },
		Bonus = { xp = 0.15 },
	},
	Pistol = {
		Name = "Pistol Crest",
		Tier = "Basic",
		Price = 500,
		Weapon = "Pistol",
		Icon = "rbxassetid://135494036134802",
		Bonus = { cooldown = -0.15 }, -- Haste +15%, the cooldown is shorter (owner: fast fire, 2026-12-10)
	},
	Gale = {
		Name = "Gale Crest",
		Tier = "Gold",
		Price = 1500,
		Weapon = "GaleRing",
		Items = { Clover = 1 },
		Bonus = { speed = 0.2, gold = 0.2 },
	},
	]]
}
