return {
	Name = "GaleRing",
	Title = "Gale Ring", -- shown to players
	Icon = "rbxassetid://97832936884917", -- ids: scripts/ASSETS.md
	Description = "Throws a wind ring at the nearest enemy that cuts on the way out and again coming back.",
	Boomerang = true, -- flies Range studs and returns (Shared/Boomerang)
	Damage = 12, -- each way
	Cooldown = 2.5,
	Range = 28, -- studs out before it turns
	HitRadius = 3.5, -- the Reach item enlarges it
	Speed = 60, -- studs per second, faster than any player so it always gets home
	PerLevel = { Damage = 5, Cooldown = -0.2, Range = 2 },
	-- The model in Assets/Weapons/Gale_Ring, drawn as wide as the circle that hits, lying flat and spinning, with a swirl
	-- off each of its three spikes and a wake behind it.
	Fx = {
		Spin = 18, -- radians a second
		Hub = 0.05, -- the middle of the ring is this share of its width below the middle of the mesh
		Tip = 0.56, -- and its spikes end this share of its width from there
		Color = Color3.fromRGB(150, 240, 255),
		SwirlSeconds = 0.1,
		WakeSeconds = 0.25,
	},
	Sound = {
		Id = "rbxassetid://101679169804774", -- once per throw, only for the owner
		PitchSpread = 0.1,
	},
}
