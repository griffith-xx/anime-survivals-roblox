-- How an item is unlocked (owner, 2026-12-15): a goal counted across all of the player's runs. Keys are items of
-- Config.Items; Stat is chests (opened), gems (collected), kills (the party's) or goldSpent, see Shared/ItemUnlocks. An
-- item that is neither in Config.Unlocked.Items nor here cannot be unlocked yet (none now). The values are proposals.
return {
	Clover = { Stat = "chests", Value = 10 },
	Insight = { Stat = "gems", Value = 2000 },
	Reach = { Stat = "kills", Value = 3000 },
	Fortune = { Stat = "goldSpent", Value = 500 },
}
