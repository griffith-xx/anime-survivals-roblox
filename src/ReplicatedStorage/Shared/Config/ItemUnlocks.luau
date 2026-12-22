-- How an item is unlocked (owner, 2026-12-15): a goal counted across all of the player's runs. Keys are items of
-- Config.Items; Stat is chests (opened), gems (collected), kills (the party's), goldSpent or deaths (in a run), see
-- Shared/ItemUnlocks. An item that is in none of Config.Unlocked.Items, this table or a mission reward cannot be unlocked.
-- The values are first guesses for the unlock pacing (docs/superpowers/specs/2026-12-22-unlock-pacing-design.md), to be
-- set from a measured run.
return {
	Vitality = { Stat = "kills", Value = 500 },
	CloneScroll = { Stat = "kills", Value = 2000 },
	Clover = { Stat = "chests", Value = 15 },
	WardCharm = { Stat = "deaths", Value = 5 },
	Insight = { Stat = "gems", Value = 8000 },
	Fortune = { Stat = "goldSpent", Value = 1500 },
	SpiritMask = { Stat = "chests", Value = 50 },
	Reach = { Stat = "kills", Value = 15000 },
	PhoenixFeather = { Stat = "deaths", Value = 15 },
	SoulVial = { Stat = "kills", Value = 40000 },
}
