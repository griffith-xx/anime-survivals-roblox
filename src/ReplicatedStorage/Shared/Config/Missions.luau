-- A mission is finished in a single run and gives a reward (owner, 2026-12-14). Keys are saved in the player's data, so
-- never rename one. Goal is a stat of the run: "survive" (seconds played; with Map, only on that map), "level" (the
-- party's), "kills" (the party's) or "weaponMax" (Weapon at its own top level in this player's loadout, no Value); rules in
-- Shared/Missions. Reward is one weapon or one item. The rows follow the unlock pacing, about one unlock a run over 3 to
-- 4 days (docs/superpowers/specs/2026-12-22-unlock-pacing-design.md); the values are proposals.
return {
	-- Day 1
	UnlockLightning = { Goal = "level", Value = 8, Reward = { Weapon = "Lightning" } },
	UnlockNoodleBowl = { Goal = "survive", Value = 300, Reward = { Item = "NoodleBowl" } },
	UnlockKatana = { Goal = "weaponMax", Weapon = "Whip", Reward = { Weapon = "Katana" } },
	UnlockKunaiFan = { Goal = "weaponMax", Weapon = "Pistol", Reward = { Weapon = "KunaiFan" } },
	UnlockBlastTag = { Goal = "kills", Value = 500, Reward = { Weapon = "BlastTag" } },
	UnlockSeal = { Goal = "survive", Value = 600, Reward = { Weapon = "Seal" } },
	-- Day 2
	UnlockBlue = { Goal = "level", Value = 15, Reward = { Weapon = "Blue" } },
	UnlockRed = { Goal = "kills", Value = 1500, Reward = { Weapon = "Red" } },
	UnlockArcaneMissiles = { Goal = "survive", Value = 1200, Map = "Forest", Reward = { Weapon = "ArcaneMissiles" } },
	-- Day 3
	UnlockWindRing = { Goal = "level", Value = 20, Reward = { Weapon = "WindRing" } },
	UnlockBlinkCloak = { Goal = "survive", Value = 900, Reward = { Item = "BlinkCloak" } },
	UnlockFireSteps = { Goal = "kills", Value = 3000, Reward = { Weapon = "FireSteps" } },
	UnlockFrostNova = { Goal = "survive", Value = 1200, Map = "Farm", Reward = { Weapon = "FrostNova" } },
	UnlockFrostAmulet = { Goal = "weaponMax", Weapon = "FrostNova", Reward = { Item = "FrostAmulet" } },
	-- Day 4
	UnlockSpiritOwl = { Goal = "level", Value = 25, Reward = { Weapon = "SpiritOwl" } },
	UnlockVoidOrb = { Goal = "survive", Value = 1200, Map = "Ninja", Reward = { Weapon = "VoidOrb" } },
	UnlockArcaneFocus = { Goal = "weaponMax", Weapon = "VoidOrb", Reward = { Item = "ArcaneFocus" } },
	-- Long goals, week 1 or later (owner, 2026-12-22)
	UnlockMeteorStaff = { Goal = "survive", Value = 600, Map = "Mage", Reward = { Weapon = "MeteorStaff" } },
	UnlockPrismBeam = { Goal = "survive", Value = 1200, Map = "Mage", Reward = { Weapon = "PrismBeam" } },
}
