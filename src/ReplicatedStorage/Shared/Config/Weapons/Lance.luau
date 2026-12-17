return {
	Name = "Lance",
	Icon = "rbxassetid://118693617771347", -- ids: scripts/ASSETS.md
	Description = "Thrusts a spear at the nearest enemy ahead, hitting everything in its path.", -- what the weapon does, in a sentence
	Damage = 30,
	Cooldown = 1.8,
	Range = 16, -- studs: how far in front of the player the thrust reaches; the Reach item lengthens it
	Width = 3.5, -- studs across; the Reach item widens it
	Aim = 90, -- degrees: it turns to the nearest enemy within this of the way you face (90 is the whole front half); never to one behind
	HitOnly = true, -- thrusts only when it hits something, like the Katana (Red fires on every cooldown)
	Knockback = 5, -- studs a hit enemy is pushed along the thrust; bosses are not pushed
	NoCarry = true, -- unlike Red, a hit enemy is not carried to the end of the lane, only pushed by Knockback
	PerLevel = { Damage = 10, Cooldown = -0.06, Range = 1.5 },
	-- How Lance is drawn: the spear (Assets/Weapons/Lance) floats by its player, pointing the way they face, and each
	-- cooldown it jabs out to the end of the lane and back. A look only; the hit is already done on the server.
	-- It jabs only when it hits something (HitOnly), like the Katana. Numbers are proposals.
	Fx = {
		Length = 5, -- studs, the spear's long side
		Side = 2.2, -- studs to the player's right
		Hover = 1.5, -- studs above the middle of the player
		Bob = 0.4, -- studs up and down while it floats
		BobSeconds = 1.5, -- one full bob
		TurnSpeed = 10, -- per second: the share of the way to the facing it turns each second
		OutSeconds = 0.07, -- the jab out
		HoldSeconds = 0.05,
		BackSeconds = 0.18,
		TrailWidth = 1.2, -- studs across the ribbon the tip leaves while it jabs
		TrailSeconds = 0.25, -- how long a bit of the ribbon lasts
		TrailColorStart = Color3.fromRGB(255, 255, 255), -- at the tip, white
		TrailColorEnd = Color3.fromRGB(255, 200, 70), -- where it fades, gold
		TrailEmission = 0.3, -- 1 would add the colour to the green ground behind it (MISTAKE.md 22)
	},
	Sound = {
		Id = "rbxassetid://97812361823342", -- once per thrust, only for the owner
		PitchSpread = 0.1, -- each thrust plays at 1 plus or minus this PlaybackSpeed
		Volume = 0.5, -- each thrust plays at this volume
	},
}
