return {
	Name = "KunaiFan",
	Title = "Kunai Fan", -- shown to players
	Icon = "rbxassetid://99206600173394", -- ids: scripts/ASSETS.md
	Description = "Throws a fan of kunai at once the way you face; each one pierces everything in its lane.", -- what the weapon does, in a sentence
	Damage = 10, -- per kunai
	Cooldown = 1.6,
	Range = 90, -- studs each kunai flies; the Reach item lengthens it
	Width = 6, -- studs across one kunai's lane; the Reach item widens it
	Count = 3, -- kunai in one fan at level 1; PerLevel.Count adds to it, and so does CloneScroll
	Fan = math.rad(14), -- radians between neighbouring kunai of the fan, centred on the way the player faces (see WeaponService:_fan)
	NoCarry = true, -- a hit enemy is not carried along the shot
	PerLevel = { Damage = 5, Cooldown = -0.12, Range = 3, Count = 1 },
	Sound = {
		Id = "rbxassetid://93354279014727", -- once per fan, only for the owner
		PitchSpread = 0.1,
		Volume = 0.25,
		Gap = 0.3, -- seconds with no kunai before the next one counts as a new fan
	},
	-- Each kunai is the part in Assets/Weapons/KunaiFan, drawn Length studs long, flying at Speed studs a second.
	Fx = {
		Speed = 200, -- the server hits the whole lane at once, so a long lane needs a fast kunai to land near the hit
		Length = 3.5,
		Start = 4, -- studs ahead of the player's server position where a kunai is first drawn (body radius + walking lag)
		TrailColor = Color3.fromRGB(220, 230, 255),
		TrailSeconds = 0.18,
	},
}
