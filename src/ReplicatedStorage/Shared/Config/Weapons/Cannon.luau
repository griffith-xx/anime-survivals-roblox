-- An evolved weapon (Config.Evolutions: Pistol at its top level plus a Clone Scroll, from a chest; owner, 2026-12-18): never
-- offered or rolled, so it is not in Config.Unlocked.Weapons, and it has no levels. At every Cooldown (0.6 s, nine weapon
-- ticks) it shoots the nearest enemy within Range: a volley of Count big bullets side by side, each
-- hitting everything in its lane at once. Clone Scroll adds a bullet a level. Numbers are proposals.
return {
	Name = "Cannon",
	MaxLevel = 1,
	Icon = "rbxassetid://138009988759774", -- ids: scripts/ASSETS.md
	Description = "Fires a stream of big bullets that pierce everything in their way. Evolved from Pistol and Clone Scroll.", -- what the weapon does, in a sentence
	Damage = 30, -- per bullet and per enemy in its lane (owner, 2026-12-18: was 12 at a cooldown of 0.1, too strong)
	Cooldown = 0.6, -- seconds between volleys; Haste shortens it
	Range = 40, -- studs a bullet flies; the Reach item lengthens it
	Width = 5, -- studs across one bullet's lane; the Reach item widens it
	Count = 1, -- bullets in a volley; Clone Scroll adds one a level
	Gap = 5, -- studs between the lanes of a volley, side by side
	Volley = true, -- WeaponService._fire aims at the nearest enemy and sends Count lane shots (_cannon)
	NoCarry = true,
	PerLevel = { Damage = 0, Cooldown = 0 },
	Sound = {
		Id = "rbxassetid://134433784971088", -- the Pistol's shot, once per volley and only for the owner
		PitchSpread = 0.1,
		Volume = 0.25,
		Gap = 0.3, -- seconds at least between two shot sounds
	},
	-- The gun (Assets/Weapons/Cannon) floats at the player's side like the Pistol, turned the way it fires: Side studs to the
	-- right, Hover above the middle, its longest side Length studs, bobbing Bob studs over BobSeconds, turning at TurnSpeed.
	-- Each bullet is a neon block BulletSize studs across and BulletLength long, flying along its lane at Speed studs a second.
	Fx = {
		Side = 2.5,
		Hover = 2,
		Length = 4.5,
		Bob = 0.5,
		BobSeconds = 1.6,
		TurnSpeed = 8,
		Speed = 200,
		BulletSize = 2.5,
		BulletLength = 5,
		Color = Color3.fromRGB(255, 150, 40),
		Start = 4, -- studs ahead of the player's server position where a bullet is first drawn
	},
}
