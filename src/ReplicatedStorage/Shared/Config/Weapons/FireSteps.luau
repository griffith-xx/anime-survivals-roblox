return {
	Name = "FireSteps",
	Title = "Fire Steps", -- shown to players
	Icon = "rbxassetid://103009889865229", -- ids: scripts/ASSETS.md
	Description = "Leaves patches of fire where you walk that burn whatever follows.",
	Steps = true, -- drops a patch every Spacing studs walked; all patches together burn once per Cooldown
	Damage = 3, -- per burn
	Cooldown = 0.5, -- seconds between burns; the Haste item shortens it
	Range = 0, -- not used
	Radius = 2, -- studs, of one patch; the Reach item enlarges it
	Spacing = 4, -- one patch's width, so patches touch edge to edge
	Duration = 4.5, -- seconds a patch lasts, in run time
	PerLevel = { Damage = 1.5, Cooldown = 0, Radius = 0.25, Duration = 0.25 },
	-- A patch is effects only, no model (owner, 2026-12-14): charred ground as wide as what burns, a glowing ember edge,
	-- small cel flames and embers drifting up.
	Fx = {
		Scorch = Color3.fromRGB(45, 15, 8),
		Transparency = 0.35, -- of the scorch
		Glow = "rbxassetid://122095575054638", -- the heat on the ground, ui/vfx/GlowSoft.png
		Heat = Color3.fromRGB(255, 100, 20),
		Ring = "rbxassetid://104081973168644", -- the ember edge, ui/vfx/MageRing_glow.png
		Edge = Color3.fromRGB(255, 150, 40),
		Fire = "rbxassetid://70805990279407", -- 4 x 4 cel fire, coloured already, ui/vfx/MeteorFire_4x4.png
		Flames = 10, -- a second, per patch
		Embers = 5,
	},
	Sound = {
		Id = "rbxassetid://110176357229970", -- a patch dropping, only for the owner
		PitchSpread = 0.1,
		Volume = 0.25, -- quieter than Config.Sound.Volume: patches drop all the time (proposal)
		Gap = 1, -- at most one every this many seconds, for the same reason (proposal)
	},
}
