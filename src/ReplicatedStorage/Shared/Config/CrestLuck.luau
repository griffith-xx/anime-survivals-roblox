-- Luck outside a run (owner, 2026-12-18): progress the player has made by playing raises the chance of a higher tier in a
-- crest box. It is never bought. One row for each source: Step is the luck one step of progress adds, Max the most
-- steps that count. The luck adds up and is at most Cap (1 = 100%). Steps and amounts are proposals.
--   Maps:    maps unlocked beyond the ones that are always open.
--   Items:   items unlocked beyond Config.Unlocked.Items.
--   Weapons: weapons unlocked beyond Config.Unlocked.Weapons (locked for everyone for now).
return {
	Cap = 1,
	Rows = {
		Maps = { Step = 0.15, Max = 3 },
		Items = { Step = 0.05, Max = 4 },
		Weapons = { Step = 0.07, Max = 5 },
	},
}
