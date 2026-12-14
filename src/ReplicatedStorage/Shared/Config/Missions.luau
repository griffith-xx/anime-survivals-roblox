-- A mission is finished in a single run and gives a reward (owner, 2026-12-14). Keys are saved in the player's data, so
-- never rename one. Goal is a stat of the run: "survive" (seconds played), "level" (the party's) or "kills" (the
-- party's); rules in Shared/Missions. The values are proposals.
return {
	UnlockPistol = { Goal = "survive", Value = 300, Reward = { Weapon = "Pistol" } },
	UnlockBlue = { Goal = "level", Value = 10, Reward = { Weapon = "Blue" } },
	UnlockRed = { Goal = "kills", Value = 1000, Reward = { Weapon = "Red" } },
}
