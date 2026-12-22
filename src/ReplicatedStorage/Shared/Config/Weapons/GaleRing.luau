return {
	Name = "GaleRing",
	Title = "Wind Ring", -- shown to players
	Icon = "rbxassetid://97832936884917", -- ids: scripts/ASSETS.md
	Description = "Throws a fan of wind rings at the nearest enemy; each cuts on the way out and again coming back.",
	Boomerang = true, -- flies Range studs and returns (Shared/Boomerang)
	Damage = 12, -- each way, per ring
	Count = 2, -- rings in one fan at level 1; one more at levels 3 and 5, and Clone Scroll adds one a level (owner, 2026-12-22)
	RingFan = 22, -- degrees between neighbouring rings, centred on the nearest enemy
	Cooldown = 2.5,
	Range = 28, -- studs out before it turns
	HitRadius = 3.5, -- the Reach item enlarges it
	Speed = 60, -- studs per second, faster than any player so it always gets home
	PerLevel = { Damage = 5, Cooldown = -0.2, Range = 2, Count = 0.5 },
	-- The model in Assets/Weapons/Gale_Ring, drawn as wide as the circle that hits, lying flat and spinning, with a swirl
	-- off each of its three spikes and a wake behind it.
	Fx = {
		Spin = 18, -- radians a second
		Hub = 0.05, -- the middle of the ring is this share of its width below the middle of the mesh
		Tip = 0.56, -- and its spikes end this share of its width from there
		Color = Color3.fromRGB(150, 240, 255),
		SwirlSeconds = 0.1,
		WakeSeconds = 0.25,
		Gust = "rbxassetid://122972918807675", -- the wind spiral turning round the ring, ui/vfx/VoidSwirl_glow.png
		Glow = "rbxassetid://122095575054638", -- the soft light under it, ui/vfx/GlowSoft.png
		LightEmission = 0.3, -- more and the cyan turns white on a pale ground
	},
	Sound = {
		Id = "rbxassetid://101679169804774", -- once per throw, only for the owner
		PitchSpread = 0.1,
	},
}
