-- An evolved weapon (Config.Evolutions: Kunai Fan at its top level plus a Swift, from a chest; owner, 2026-12-23): never
-- offered or rolled, so it is not in Config.Unlocked.Weapons, and it has no levels. Kunai fly out in random directions
-- and bounce about a wide circle round the spot they were thrown from, cutting whatever they cross, and they are thrown
-- twice as often while the player walks. Numbers are proposals.
local KunaiFan = require(script.Parent.KunaiFan)

return {
	Name = "ShadowDance",
	Title = "Shadow Dance", -- shown to players
	MaxLevel = 1,
	Icon = "rbxassetid://137661921188696", -- ids: scripts/ASSETS.md
	Description = "Kunai bounce all about you, twice as often on the move. Evolved from Kunai Fan and Swift.",
	Damage = 150, -- per kunai each time it crosses an enemy
	Cooldown = 6, -- standing still; Haste shortens it (was 1.2; owner, 2026-12-23: only once in a while)
	Range = 60, -- studs from the throw to the rim the kunai bounce off; the Reach item widens the circle
	Width = 4, -- studs across the lane one kunai cuts; the Reach item widens it
	Count = 8, -- kunai a throw; Clone Scroll adds to it
	PerLevel = { Damage = 0, Cooldown = 0, Range = 0, Count = 0 },
	Whirl = true, -- thrown at random and bounced (WeaponService:_whirl)
	Bounces = 3, -- times each kunai turns off the rim before it is gone
	Speed = 150, -- studs a second, the server's hits and the drawn kunai alike
	WalkCooldown = 0.5, -- share of the cooldown for a player who has walked
	WalkStuds = 3, -- studs from the spot of the last throw that count as walking
	-- A look only. The kunai is Kunai Fan's, with a bright streak.
	Fx = {
		Length = 4,
		Start = 4, -- studs along its path where a kunai is first drawn (body radius + walking lag)
		TrailColor = Color3.fromRGB(255, 245, 255),
		TrailColorEnd = Color3.fromRGB(215, 110, 255),
		TrailSeconds = 0.25,
		TrailFrom = 0, -- the streak's transparency at the kunai
		TrailEmission = 1,
		TrailWidth = 1.6,
	},
	Sound = table.clone(KunaiFan.Sound), -- Kunai Fan's, until it gets its own
}
