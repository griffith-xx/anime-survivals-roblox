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
	Starter = { -- renamed from Broken before the game went live (owner, 2026-12-24); saved in player data from now on
		Name = "Starter",
		Free = true,
		Weapon = "Whip", -- owner, 2026-12-16 (it was the Katana)
		Icon = "rbxassetid://90066919471091", -- scripts/ASSETS.md; a crest without one shows its weapon's icon
		Bonus = { damage = 0.05 }, -- Might +5% (owner, 2026-12-18; it was +15%)
	},
	Gun = { -- owner, 2026-12-18: Pistol is unlocked from the start, so boxes roll this crest at once
		Name = "Gun",
		Weapon = "Pistol",
		Icon = "rbxassetid://124481823787136", -- scripts/ASSETS.md
		Bonus = { speed = 0.1 }, -- move speed +10% (owner, 2026-12-18: run faster; it was 15% shorter cooldown; 10% is a proposal)
	},
	Infinity = { -- owner, 2026-12-20: born with Blue and Red; 2026-12-22: in boxes once both are unlocked
		Name = "Infinity",
		Weapon = "Blue",
		Weapons = { "Blue", "Red" },
		Icon = "rbxassetid://87970964420399", -- scripts/ASSETS.md
		Bonus = { damage = 0.05 }, -- Might +5%, a proposal
	},
	-- One crest a weapon unlocked by a mission (owner, 2026-12-22), in the order of the unlock pacing. Named after who would
	-- fight that way, not after the element. Items held from the start are only ones
	-- every player has (Config.Unlocked.Items). The bonuses are proposals.
	Ronin = { -- Day 1: Whip at max level
		Name = "Ronin",
		Icon = "rbxassetid://108961199546205", -- scripts/ASSETS.md
		Weapon = "Katana",
		Bonus = { size = 0.1 }, -- longer, wider cuts
	},
	Storm = { -- Day 1: party level 8 (parked since 2026-12-15, back with +10% XP instead of 15%)
		Name = "Storm",
		Icon = "rbxassetid://125224359483163", -- scripts/ASSETS.md
		Weapon = "Lightning",
		Items = { Magnet = 1 },
		Bonus = { xp = 0.1 },
	},
	Onmyoji = { -- Day 1: 500 kills and 10:00; the two talisman weapons, a pair like Infinity
		Name = "Onmyoji",
		Icon = "rbxassetid://132082472541378", -- scripts/ASSETS.md
		Weapon = "BlastTag",
		Weapons = { "BlastTag", "Seal" },
		Bonus = { duration = 0.1 }, -- the Seal burns longer
	},
	Shinobi = { -- Day 1: Pistol at max level
		Name = "Shinobi",
		Icon = "rbxassetid://136639619917269", -- scripts/ASSETS.md
		Weapon = "KunaiFan",
		Bonus = { crit = 0.05 },
	},
	Archmage = { -- Day 2: 20:00 on Forest
		Name = "Archmage",
		Icon = "rbxassetid://74816461558105", -- scripts/ASSETS.md
		Weapon = "ArcaneMissiles",
		Bonus = { cooldown = -0.08 },
	},
	Wanderer = { -- Day 3: party level 20 (parked since 2026-12-15 as Gale; Clover dropped, it is not unlocked from the start)
		Name = "Wanderer",
		Icon = "rbxassetid://138586619638404", -- scripts/ASSETS.md
		Weapon = "WindRing",
		Bonus = { speed = 0.05, gold = 0.1 },
	},
	Cryomancer = { -- Day 3: 20:00 on Farm
		Name = "Cryomancer",
		Icon = "rbxassetid://128583376518724", -- scripts/ASSETS.md
		Weapon = "FrostNova",
		Bonus = { duration = 0.1 }, -- frozen longer
	},
	Firewalker = { -- Day 3: 3000 kills; walks through the horde, leaving fire behind
		Name = "Firewalker",
		Icon = "rbxassetid://96808217676689", -- scripts/ASSETS.md
		Weapon = "FireSteps",
		Bonus = { armor = -0.08 },
	},
	Warlock = { -- Day 4: 20:00 on Ninja
		Name = "Warlock",
		Icon = "rbxassetid://136111511785678", -- scripts/ASSETS.md
		Weapon = "VoidOrb",
		Bonus = { size = 0.1 }, -- a wider pull
	},
	Shaman = { -- Day 4: party level 25; spirit owls
		Name = "Shaman",
		Icon = "rbxassetid://91887830129802", -- scripts/ASSETS.md
		Weapon = "SpiritOwl",
		Bonus = { crit = 0.05 },
	},
}
