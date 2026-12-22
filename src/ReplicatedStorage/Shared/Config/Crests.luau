-- Crests (owner, 2026-12-16; they were called kits). The saved data key is "Crests" (the old "Kits" key is no longer read).
-- A crest is what a player equips before a run (GAME_DESIGN.md, Meta progression). Keys are saved in the player's data, so
-- never rename one. Weapon is the weapon the run starts with, Items are held from the start (id -> level, in item slots,
-- they level up as usual) and Bonus adds to a stat of Loadout.neutral() in the unit of Items.PerLevel (0.15 = +15%).
-- A row is the Basic version of a crest; its Gold, Rainbow and Secret versions are copies of the same row with the bonus
-- times Config.CrestTiers.Mult (owner, 2026-12-18), so a row has no Tier.
-- Free crests belong to every player; the others are never sold (owner, 2026-12-22): a copy comes only from a crest box,
-- and a box rolls a crest only once all its starting weapons are unlocked (CrestBox.pool). Crest.validate checks the
-- rows when the server starts. The bonuses are proposals.
return {
	Broken = { -- the id is saved in player data: it keeps this name although the shown name is Starter
		Name = "Starter",
		Free = true,
		Weapon = "Whip", -- owner, 2026-12-16 (it was the Katana)
		Icon = "rbxassetid://90066919471091", -- scripts/ASSETS.md; a crest without one shows its weapon's icon
		Bonus = { damage = 0.05 }, -- Might +5% (owner, 2026-12-18; it was +15%)
	},
	Gun = { -- owner, 2026-12-18: Pistol is unlocked from the start, so boxes roll this crest at once
		Name = "Gun Crest",
		Weapon = "Pistol",
		Icon = "rbxassetid://124481823787136", -- scripts/ASSETS.md
		Bonus = { speed = 0.1 }, -- move speed +10% (owner, 2026-12-18: run faster; it was 15% shorter cooldown; 10% is a proposal)
	},
	Infinity = { -- owner, 2026-12-20: born with Blue and Red; 2026-12-22: in boxes once both are unlocked
		Name = "Infinity Crest",
		Weapon = "Blue",
		Weapons = { "Blue", "Red" },
		Icon = "rbxassetid://116640028275774", -- scripts/ASSETS.md
		Bonus = { damage = 0.05 }, -- Might +5%, a proposal
	},
	-- Parked (owner, 2026-12-15): only the Starter and Gun crests for now, the others come back with the unlock redesign. Bring a row
	-- back by moving it out of this comment.
	--[[
	Storm = {
		Name = "Storm Crest",
		Weapon = "Lightning",
		Items = { Magnet = 1 },
		Bonus = { xp = 0.15 },
	},
	Gale = { -- was a Gold row; the Gold look is now the Gold tier of any crest
		Name = "Gale Crest",
		Weapon = "GaleRing",
		Items = { Clover = 1 },
		Bonus = { speed = 0.2, gold = 0.2 },
	},
	]]
}
