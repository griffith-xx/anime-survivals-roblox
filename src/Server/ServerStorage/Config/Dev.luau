-- Server only: ServerStorage never reaches a client, so an exploiter cannot read it (Shared/Config does reach them).
-- Owner is the Roblox UserId allowed to use the dev chat command /give (DevService). The Roblox login proves who the
-- player is, there is no extra password.
return {
	Owner = 6064701912, -- the owner (2026-12-10)
}
