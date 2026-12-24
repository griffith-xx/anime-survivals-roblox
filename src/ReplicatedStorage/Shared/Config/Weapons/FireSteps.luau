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
	-- A patch is effects only, no model (owner, 2026-12-14), and only fire rising: nothing round on the ground (owner,
	-- 2026-12-25).
	Fx = {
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
