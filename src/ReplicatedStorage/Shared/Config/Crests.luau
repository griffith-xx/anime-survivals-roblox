-- Crests (owner, 2026-12-16; they were called kits). The saved data key is "Crests" (the old "Kits" key is no longer read).
-- A crest is what a player equips before a run (GAME_DESIGN.md, Meta progression). Keys are saved in the player's data, so
-- never rename one. Weapon is the weapon the run starts with, Items are held from the start (id -> level, in item slots,
-- they level up as usual) and Bonus adds to a stat of Loadout.neutral() in the unit of Items.PerLevel (0.15 = +15%).
-- A row is the Basic version of a crest; its Gold, Rainbow and Secret versions are copies of the same row with the bonus
-- times Config.CrestTiers.Mult (owner, 2026-12-18), so a row has no Tier.
-- Free crests belong to every player; one with a Price is bought with Gold in the lobby, any number of times (every
-- purchase is a copy), once its weapon is unlocked (Crest.buy). Crest.validate checks the rows when the server starts.
-- The prices and bonuses are proposals.
return {
	Broken = { -- the id is saved in player data: it keeps this name although the shown name is Starter
		Name = "Starter",
		Free = true,
		Weapon = "Whip", -- owner, 2026-12-16 (it was the Katana)
		Icon = "rbxassetid://90066919471091", -- scripts/ASSETS.md; a crest without one shows its weapon's icon
		Bonus = { damage = 0.05 }, -- Might +5% (owner, 2026-12-18; it was +15%)
	},
	Gun = { -- owner, 2026-12-18: Pistol is unlocked from the start, so this crest is for sale at once
		Name = "Gun Crest",
		Price = 500,
		Weapon = "Pistol",
		Icon = "rbxassetid://124481823787136", -- scripts/ASSETS.md
		Bonus = { speed = 0.1 }, -- move speed +10% (owner, 2026-12-18: run faster; it was 15% shorter cooldown; 10% is a proposal)
	},
	Infinity = { -- owner, 2026-12-20: born with Blue and Red; NoUnlock because both weapons are locked for everyone for now
		Name = "Infinity Crest",
		Price = 2000, -- a proposal
		Weapon = "Blue",
		Weapons = { "Blue", "Red" },
		NoUnlock = true,
		Icon = "rbxassetid://116640028275774", -- scripts/ASSETS.md
		Bonus = { damage = 0.05 }, -- Might +5%, a proposal
	},
	-- Parked (owner, 2026-12-15): only the Starter and Gun crests for now, the others come back with the unlock redesign. Bring a row
	-- back by moving it out of this comment.
	--[[
	Storm = {
		Name = "Storm Crest",
		Price = 500,
		Weapon = "Lightning",
		Items = { Magnet = 1 },
		Bonus = { xp = 0.15 },
	},
	Gale = { -- was a Gold row; the Gold look is now the Gold tier of any crest
		Name = "Gale Crest",
		Price = 1500,
		Weapon = "GaleRing",
		Items = { Clover = 1 },
		Bonus = { speed = 0.2, gold = 0.2 },
	},
	]]
}
