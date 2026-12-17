return {
	Name = "KunaiFan",
	Title = "Kunai Fan", -- shown to players
	Icon = "rbxassetid://99206600173394", -- ids: scripts/ASSETS.md
	Description = "Throws a volley of kunai one after another the way you face; each one pierces everything in its lane.", -- what the weapon does, in a sentence
	Damage = 6, -- per kunai
	Cooldown = 1.6,
	Range = 28, -- studs each kunai flies; the Reach item lengthens it
	Width = 10, -- studs across one kunai's lane; the Reach item widens it
	Count = 3, -- kunai in one volley at level 1; PerLevel.Count adds to it, and so does CloneScroll
	Interval = 0.12, -- seconds between the kunai of a volley, which fly one after another the way the player faces
	Fan = true, -- a volley of lane shots, each drawn like Red's bolt (see WeaponService:_fan)
	NoCarry = true, -- a hit enemy is not carried along the shot
	PerLevel = { Damage = 3, Cooldown = -0.12, Range = 1.5, Count = 1 },
	Sound = {
		Id = "rbxassetid://93354279014727", -- once per volley, only for the owner
		PitchSpread = 0.1,
		Gap = 0.3, -- seconds with no kunai before the next one counts as a new volley (more than Interval)
	},
	-- Each kunai is the part in Assets/Weapons/KunaiFan, drawn Length studs long, flying at Speed studs a second.
	Fx = {
		Speed = 120,
		Length = 3.5,
		Start = 4, -- studs ahead of the player's server position where a kunai is first drawn (body radius + walking lag)
		TrailColor = Color3.fromRGB(220, 230, 255),
		TrailSeconds = 0.18,
	},
}
