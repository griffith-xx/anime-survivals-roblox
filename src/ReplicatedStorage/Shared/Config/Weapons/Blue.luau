return {
	Name = "Blue",
	Icon = "rbxassetid://134144631887709", -- ids: scripts/ASSETS.md
	Description = "Blue orbs turn around you and hit everything close, again and again, pushing it back.", -- what the weapon does, in a sentence
	Damage = 4, -- per round
	Cooldown = 3,
	Range = 0, -- not used: Blue hits everything within Radius of the player
	Radius = 8, -- studs; the Reach item enlarges it
	Knockback = 2, -- studs a hit enemy slides away per round, in Config.Knockback.Seconds
	Rounds = 4, -- hits and pushes in one pulse, RoundGap seconds apart, while the orbs turn
	RoundGap = 0.25,
	PerLevel = { Damage = 2, Cooldown = -0.25, Radius = 1 },
	-- How Blue's pulse is drawn: Count orbs (the part in BlueVFX.rbxm) turn Turns times around the player at the edge of
	-- the radius for Seconds. Rounds of damage are set on the weapon, so Seconds should cover them. Each round a ring of
	-- light opens to the edge (owner, 2026-12-22: prettier).
	Fx = {
		Ring = "rbxassetid://104081973168644", -- opens each round, ui/vfx/MageRing_glow.png
		RingColor = Color3.fromRGB(150, 210, 255),
		RingSeconds = 0.3,
		Seconds = 1,
		Count = 3,
		Turns = 1,
		Scale = 1, -- size of each orb against the part as saved in BlueVFX.rbxm; 2 doubles it, emitters and light too
		Trail = {
			Color = Color3.fromRGB(40, 110, 255),
			LightEmission = 1, -- 1 adds the trail's light to what is behind it, 0 is plain colour
			Width = 1, -- studs across at Scale 1; it grows and shrinks with Scale
			Seconds = 0.4, -- how long a bit of the trail lasts
		},
	},
	Sound = {
		Id = "rbxassetid://114282486144860", -- once per pulse, only for Blue's owner
		PitchSpread = 0.1, -- each pulse plays at 1 plus or minus this PlaybackSpeed
	},
}
