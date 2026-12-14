-- Server only: ServerStorage never reaches a client, so an exploiter cannot read it (Shared/Config does reach them).
-- Owner is the Roblox UserId allowed to use the dev chat commands /give and /chest (DevService). Testers are more
-- UserIds that may use them too (owner, 2026-12-12): add a number to the list. The Roblox login proves who the player
-- is, there is no extra password.
return {
	Owner = 6064701912, -- weiwei4315
	-- Weapons the Owner cannot unlock for now (owner, 2026-12-14): their missions show as ???? and are never saved, and
	-- what is already saved is ignored, not removed. Without Blue and Red there is no Purple either. /give still works.
	-- Empty the list to lift the lock.
	OwnerLocked = { "Blue", "Red" },
	Testers = {
		284731151, -- Deegans_Dead
		2051903707, -- acronhead1
		5022932128, -- GamakichiZ
	},
}
