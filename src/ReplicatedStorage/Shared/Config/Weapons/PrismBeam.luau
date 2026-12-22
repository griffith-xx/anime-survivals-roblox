return {
	Name = "PrismBeam",
	Title = "Prism Beam", -- shown to players
	Icon = "rbxassetid://97363847620160", -- ids: scripts/ASSETS.md
	Description = "A beam of light follows the way you walk for a few seconds and cuts everything in its line.", -- what the weapon does, in a sentence
	Beam = true, -- a beam aimed by walking for Duration; see WeaponService:_stepBeams and Shared/Beam
	Damage = 5, -- every Tick the beam is on an enemy (owner, 2026-12-22: was 8, the Balance sheet showed it far above the rest)
	Cooldown = 8,
	Range = 35, -- studs: the length of the beam, and how near an enemy must be for it to start
	Width = 2.5, -- studs; the Reach item enlarges it
	Duration = 4, -- seconds it turns; Arcane Focus lengthens it
	Tick = 0.2, -- seconds between two hits (owner, 2026-12-22: was 0.1)
	Turn = 1.5, -- radians a second the beam turns toward the way the player faces (a half turn in about 2 s); a player who stands still holds it
	Count = 1, -- beams; Clone Scroll adds one for each projectile it gives
	Spread = 25, -- degrees between two beams, centred on the aim
	PerLevel = { Damage = 1.5, Cooldown = -0.4, Range = 2, Duration = 0.3 }, -- owner, 2026-12-22: Damage was 2
	Fx = {
		Color = Color3.fromRGB(255, 220, 255),
		Height = 1.5, -- studs above the ground the beam runs at
		ModelSize = 5, -- studs across the prism model (Assets/Weapons/PrismBeam) floating over the player
		Hover = 6, -- studs above the player's middle
		Laser = "rbxassetid://81253024087001", -- the beam, ui/vfx/PrismLaser_beam.png
		Plasma = "rbxassetid://112541085941505", -- a wider crackle round it, ui/vfx/PrismPlasma_beam.png
	},
	Sound = {
		Id = "rbxassetid://136911871317250", -- when the beam starts, 4 s long (prism_beam)
		Volume = 0.3, -- proposal
		PitchSpread = 0,
	},
}
