-- Prism Beam (reworked, owner, 2026-12-22: the beam aimed by walking was dull and weak): a beam from the prism over the player
-- to the nearest enemy in reach, which breaks there like light in a prism into Count rays at the enemies nearest to it.
-- Every lane hurts everything in it. One hit a use, nothing lasts. Numbers are proposals.
return {
	Name = "PrismBeam",
	Title = "Prism Beam", -- shown to players
	Icon = "rbxassetid://97363847620160", -- ids: scripts/ASSETS.md
	Description = "A beam of light hits the nearest enemy and breaks into rays that cut the enemies around it.", -- what the weapon does, in a sentence
	Prism = true, -- WeaponService:_prism and Shared/Prism
	Damage = 25, -- the main beam; each ray does SplitShare of it
	Cooldown = 1.8,
	Range = 35, -- studs: how near an enemy must be for the beam to fire; the Reach item lengthens it
	Width = 2.5, -- studs across every lane; the Reach item enlarges it
	Count = 3, -- rays the beam breaks into; one more at levels 3 and 5, and Clone Scroll adds one for each projectile it gives
	Split = 18, -- studs each ray runs from the target
	SplitShare = 0.6, -- of Damage, for each ray
	Gap = 1, -- studs past the target where a ray starts, so the rays do not hit the target again
	RayFan = 30, -- degrees between the rays left over when fewer enemies are near the target than there are rays
	PerLevel = { Damage = 6, Cooldown = -0.1, Range = 2, Count = 0.5 },
	Fx = {
		Color = Color3.fromRGB(255, 245, 255), -- the main beam, nearly white
		-- the rays, one colour each in this order, like light out of a prism
		Rays = {
			Color3.fromRGB(255, 60, 60),
			Color3.fromRGB(255, 160, 40),
			Color3.fromRGB(255, 235, 60),
			Color3.fromRGB(80, 230, 90),
			Color3.fromRGB(60, 170, 255),
			Color3.fromRGB(170, 90, 255),
		},
		Seconds = 0.35, -- the beam and the rays thin out to nothing over this long
		Height = 1.5, -- studs above the ground the rays run at; the main beam comes down to it from the prism
		ModelSize = 5, -- studs across the prism model (Assets/Weapons/PrismBeam) floating over the player
		Hover = 6, -- studs above the player's middle
		PrismSeconds = 0.6, -- how long the prism shows
		Laser = "rbxassetid://81253024087001", -- the beam, ui/vfx/PrismLaser_beam.png
		Plasma = "rbxassetid://112541085941505", -- a wider crackle round the main beam, ui/vfx/PrismPlasma_beam.png
		Pop = "rbxassetid://93573882547695", -- the flash where the beam breaks, ui/vfx/MageImpact_4x4.png
		PopSize = 8, -- studs across
	},
	Sound = {
		Id = "rbxassetid://83240320229701", -- when the beam fires (prism_shot, owner, 2026-12-22; scripts/ASSETS.md)
		Volume = 0.1, -- proposal
		PitchSpread = 0,
	},
}
