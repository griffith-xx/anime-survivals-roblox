return {
	Name = "KunaiFan",
	Title = "Kunai Fan", -- shown to players
	Icon = "rbxassetid://99206600173394", -- ids: scripts/ASSETS.md
	Description = "Throws a fan of kunai the way you face; each one pierces everything in its lane.", -- what the weapon does, in a sentence
	Damage = 6, -- per kunai
	Cooldown = 1.6,
	Range = 28, -- studs each kunai flies; the Reach item lengthens it
	Width = 2.5, -- studs across one kunai's lane; the Reach item widens it
	Count = 3, -- kunai in the fan at level 1; PerLevel.Count adds to it, and so does CloneScroll
	Spread = 12, -- degrees between neighbouring kunai
	Fan = true, -- every kunai is its own lane shot, drawn like Red's bolt (see WeaponService:_fan)
	NoCarry = true, -- a hit enemy is not carried along the shot
	PerLevel = { Damage = 3, Cooldown = -0.12, Range = 1.5, Count = 1 },
	-- Each kunai is the part in Assets/Weapons/KunaiFan, drawn Length studs long, flying at Speed studs a second.
	Fx = {
		Speed = 120,
		Length = 3.5,
		TrailColor = Color3.fromRGB(220, 230, 255),
		TrailSeconds = 0.18,
	},
}
