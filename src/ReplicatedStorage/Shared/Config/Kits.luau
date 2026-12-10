-- A kit is what a player equips before a run (GAME_DESIGN.md, Meta progression). Keys are saved in the player's data, so
-- never rename one. Weapon is the weapon the run starts with, Items are held from the start (id -> level, in item slots,
-- they level up as usual) and Bonus adds to a stat of Loadout.neutral() in the unit of Items.PerLevel (0.15 = +15%).
-- Free kits belong to every player. Kit.validate checks the rows when the server starts.
return {
	Broken = { -- the id is saved in player data: it keeps this name although the shown name is Starter Kit
		Name = "Starter Kit",
		Tier = "Basic",
		Free = true,
		Weapon = "Katana",
		Icon = "rbxassetid://107820441298495", -- scripts/ASSETS.md; a kit without one shows its weapon's icon
		Items = { Guard = 1 },
		Bonus = { damage = 0.15 }, -- Might +15% (owner, 2026-12-10)
	},
	-- Not free: nobody owns it until a gacha box gives it (not built); in Studio the Workspace attribute StudioGrant
	-- says "Pistol" to grant it.
	Pistol = {
		Name = "Pistol Kit",
		Tier = "Basic",
		Weapon = "Pistol",
		Icon = "rbxassetid://135494036134802",
		Bonus = { cooldown = -0.15 }, -- Haste +15%, the cooldown is shorter (owner: fast fire, 2026-12-10)
	},
}
