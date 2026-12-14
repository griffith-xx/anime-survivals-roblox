return {
	Name = "EmberSteps",
	Title = "Ember Steps", -- shown to players
	Icon = "rbxassetid://103009889865229", -- ids: scripts/ASSETS.md
	Description = "Leaves patches of fire where you walk that burn whatever follows.",
	Steps = true, -- drops a patch every Spacing studs walked; all patches together burn once per Cooldown
	Damage = 4, -- per burn
	Cooldown = 0.5, -- seconds between burns; the Haste item shortens it
	Range = 0, -- not used
	Radius = 3, -- studs, of one patch; the Reach item enlarges it
	Spacing = 4,
	Duration = 2.5, -- seconds a patch lasts, in run time
	PerLevel = { Damage = 2, Cooldown = 0, Radius = 0.4, Duration = 0.25 },
	-- A patch is effects only, no model (owner, 2026-12-14): scorched ground as wide as what burns, flames and sparks.
	Fx = {
		Scorch = Color3.fromRGB(70, 25, 10),
		Transparency = 0.45, -- of the scorch
		Flames = 16, -- a second, per patch
		Sparks = 4,
	},
	Sound = {
		Id = "rbxassetid://110176357229970", -- a patch dropping, only for the owner
		PitchSpread = 0.1,
		Volume = 0.25, -- quieter than Config.Sound.Volume: patches drop all the time (proposal)
		Gap = 1, -- at most one every this many seconds, for the same reason (proposal)
	},
}
