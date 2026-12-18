-- Server only: ServerStorage never reaches a client, so an exploiter cannot read it (Shared/Config does reach them).
-- Owner is the Roblox UserId allowed to use the dev chat commands /give and /chest (DevService). Testers are more
-- UserIds that may use them too (owner, 2026-12-12): add a number to the list. The Roblox login proves who the player
-- is, there is no extra password.
return {
	-- Weapons nobody can unlock for now (owner, 2026-12-15; Blue and Red for the Owner only from 2026-12-14): their
	-- missions show as ???? and are never saved, and what is already saved is ignored, not removed. They stay in the
	-- code for tests, and /give still works. Without Blue and Red there is no Purple either. Empty the list to lift it.
	Locked = { "Blue", "Red", "Seal", "GaleRing", "EmberSteps" },
	-- Every map is open to every player, for playtests (owner, 2026-12-18). Set to false to use the real unlocks.
	UnlockAllMaps = true,
	Owner = 6064701912, -- weiwei4315
	Testers = {
		284731151, -- Deegans_Dead
		1678330957, -- robbothedog
		2051903707, -- acronhead1
		5022932128, -- GamakichiZ
		1500079917, -- ghost_leviathan13
		4935359695, -- StrawGold_Zoro
	},
}
