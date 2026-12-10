-- A charm is what a player equips before a run (GAME_DESIGN.md, Meta progression). Keys are saved in the player's data, so
-- never rename one. Weapon is the weapon the run starts with, Items are held from the start (id -> level, in item slots,
-- they level up as usual) and Bonus adds to a stat of Loadout.neutral() in the unit of Items.PerLevel (0.15 = +15%).
-- Free charms belong to every player. Charm.validate checks the rows when the server starts.
return {
	Broken = {
		Name = "Broken Charm",
		Tier = "Basic",
		Free = true,
		Weapon = "Katana",
		Items = { Guard = 1 },
		Bonus = { damage = 0.15 }, -- Might +15% (owner, 2026-12-10)
	},
	-- A test row so that equipping can be tried: nobody owns it unless the Workspace attribute StudioGrant says "Pistol".
	-- It is also the first row a gacha box will roll.
	Pistol = {
		Name = "Pistol Charm",
		Tier = "Basic",
		Weapon = "Pistol",
	},
}
